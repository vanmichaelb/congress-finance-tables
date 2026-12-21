# 01_get_roster.ps1 - T2.1: download legislator files (design section 3)
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'   # progress bar makes downloads very slow in PS 5.1
$root = Split-Path -Parent $PSScriptRoot
$raw  = Join-Path $root 'data\raw'
$base = 'https://unitedstates.github.io/congress-legislators'
foreach ($f in @('legislators-current.json', 'legislators-historical.json')) {
  $out = Join-Path $raw $f
  Invoke-WebRequest -Uri "$base/$f" -OutFile $out -UseBasicParsing
  $text  = [IO.File]::ReadAllText($out)
  $count = [regex]::Matches($text, '"bioguide"\s*:').Count
  '{0}: {1:N0} bytes, {2} bioguide IDs' -f $f, (Get-Item $out).Length, $count
}

# T2.2: filter to the 118th, one record per person (design section 3)
$S = '2023-01-03'; $E = '2025-01-03'
$territories = 'AS','DC','GU','MP','PR','VI'

# Party on a given date. Mid-term switches live in party_affiliations, not in extra terms.
function Get-PartyOn($term, $date) {
  foreach ($a in $term.party_affiliations) {
    if ($a.start -le $date -and $a.end -gt $date) { return $a.party }
  }
  return $term.party
}

$cur  = [IO.File]::ReadAllText((Join-Path $raw 'legislators-current.json'))    | ConvertFrom-Json
$hist = [IO.File]::ReadAllText((Join-Path $raw 'legislators-historical.json')) | ConvertFrom-Json

$roster = @(foreach ($p in (@($cur) + @($hist))) {
  $t = @($p.terms | Where-Object { $_.start -lt $E -and $_.end -gt $S } | Sort-Object start)
  if ($t.Count -eq 0) { continue }
  $first = $t[0]; $last = $t[-1]

  $startDate  = if ($first.start -gt $S) { $first.start } else { $S }
  $startParty = Get-PartyOn $first $startDate
  $endParty   = $last.party
  foreach ($a in $last.party_affiliations) { if ($a.start -lt $E) { $endParty = $a.party } }

  $notes = @()
  if ($first.type -ne $last.type) {
    $to = if ($last.type -eq 'sen') { 'Senate' } else { 'House' }
    $notes += "Moved to the $to during the 118th"
  }
  if ($startParty -ne $endParty) {
    $notes += "Changed party from $startParty to $endParty during the 118th"
  }
  $name = $p.name.official_full
  if (-not $name) { $name = "$($p.name.first) $($p.name.last)" }

  [pscustomobject][ordered]@{
    bioguide_id = $p.id.bioguide
    name        = $name
    chamber     = if ($first.type -eq 'sen') { 'Senate' } else { 'House' }
    party       = $startParty
    state       = $first.state
    district    = $first.district
    is_delegate = ($first.type -eq 'rep' -and $territories -contains $first.state)
    fec_ids     = @($p.id.fec | Where-Object { $_ })
    note        = ($notes -join '; ')
  }
})

$json = ConvertTo-Json -InputObject $roster -Depth 4
[IO.File]::WriteAllText((Join-Path $raw 'roster_118.json'), $json, (New-Object Text.UTF8Encoding $false))

$unique = @($roster | Select-Object -ExpandProperty bioguide_id -Unique).Count
"roster_118: $($roster.Count) records, $unique unique IDs"
"Senate: $(@($roster | Where-Object { $_.chamber -eq 'Senate' }).Count)"
"House: $(@($roster | Where-Object { $_.chamber -eq 'House' }).Count) (delegates: $(@($roster | Where-Object { $_.is_delegate }).Count))"
"No FEC ID: $(@($roster | Where-Object { $_.fec_ids.Count -eq 0 } | ForEach-Object { $_.name }) -join ', ')"
