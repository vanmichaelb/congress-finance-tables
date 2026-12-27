# 02_get_fec.ps1 - T3.1-T3.3: FEC totals per candidate ID, cached (design section 4)
# -Only 'P000197,K000367' limits the run to those bioguide IDs. -Refresh ignores the cache.
param([string]$Only = '', [switch]$Refresh)
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$root  = Split-Path -Parent $PSScriptRoot
$raw   = Join-Path $root 'data\raw'
$cache = Join-Path $raw 'fec'
New-Item -ItemType Directory -Force -Path $cache | Out-Null

$line = Get-Content (Join-Path $root '.env') | Where-Object { $_ -match '^\s*FEC_API_KEY\s*=' } | Select-Object -First 1
if (-not $line) { throw 'FEC_API_KEY not found in .env' }
$headers = @{ 'X-Api-Key' = ($line -replace '^\s*FEC_API_KEY\s*=\s*', '').Trim().Trim('"').Trim("'") }

$roster = [IO.File]::ReadAllText((Join-Path $root 'data/snapshots/roster_118.json')) | ConvertFrom-Json
# FEC IDs missing from the roster source (CG-27). The frozen roster is not changed.
foreach ($x in (Import-Csv (Join-Path $PSScriptRoot 'fec_id_fixes.csv'))) {
  $p = $roster | Where-Object { $_.bioguide_id -eq $x.bioguide_id }
  if (-not $p) { throw "Not in roster: $($x.name)" }
  if ($p.fec_ids -notcontains $x.fec_id) { $p.fec_ids = @($p.fec_ids) + $x.fec_id }
}
if ($Only) {
  $want = $Only -split ',' | ForEach-Object { $_.Trim() }
  $roster = @($roster | Where-Object { $want -contains $_.bioguide_id })
}

$fetched = 0; $cached = 0; $failed = @(); $noId = @()
foreach ($m in $roster) {
  if (@($m.fec_ids).Count -eq 0) { $noId += $m.name; continue }
  foreach ($id in $m.fec_ids) {
    $out = Join-Path $cache "$id.json"
    if ((Test-Path $out) -and -not $Refresh) { $cached++; continue }
    $url = "https://api.open.fec.gov/v1/candidate/$id/totals/?per_page=100&full_election=false"
    $body = $null
    for ($try = 1; $try -le 5; $try++) {
      Start-Sleep -Milliseconds 1100
      try { $body = (Invoke-WebRequest -Uri $url -Headers $headers -UseBasicParsing).Content; break }
      catch {
        $status = 0
        if ($_.Exception.Response) { $status = [int]$_.Exception.Response.StatusCode }
        if ($status -eq 401 -or $status -eq 403) { throw "Key rejected (HTTP $status). Stopping." }
        if ($status -eq 429) { "  HTTP 429 on ${id}: waiting 65s"; Start-Sleep -Seconds 65; continue }
        "  $($m.name) ${id}: HTTP $status, try $try of 5"
        if ($status -eq 404) { break }
      }
    }
    if (-not $body) { $failed += $id; continue }
    $data = $body | ConvertFrom-Json
    if ($data.pagination.pages -gt 1) { "  WARNING ${id}: $($data.pagination.pages) pages, only page 1 saved" }
    # Write to a temp file first, so a stopped run never leaves half a file in the cache
    [IO.File]::WriteAllText("$out.tmp", $body)
    Move-Item -Force "$out.tmp" $out
    $fetched++
    "$($m.name) | $id | $(@($data.results).Count) rows"
  }
}
"members: $(@($roster).Count) | fetched: $fetched | cached: $cached | failed: $($failed.Count) $($failed -join ', ')"
"no FEC ID: $($noId -join ', ')"

# T3.4: members whose totals are missing from their candidate record (design section 4)
foreach ($fix in (Import-Csv (Join-Path $PSScriptRoot 'fec_committee_fixes.csv'))) {
  $out = Join-Path $cache "$($fix.committee_id).json"
  if ((Test-Path $out) -and -not $Refresh) { "fix: $($fix.name) | $($fix.committee_id) | cached"; continue }
  Start-Sleep -Milliseconds 1100
  $body = (Invoke-WebRequest -Uri "https://api.open.fec.gov/v1/committee/$($fix.committee_id)/totals/?per_page=100" -Headers $headers -UseBasicParsing).Content
  [IO.File]::WriteAllText($out, $body)
  "fix: $($fix.name) | $($fix.committee_id) | fetched"
}
