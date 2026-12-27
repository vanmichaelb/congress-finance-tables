# 03_build.ps1 - T4.1: cycle and lifetime totals per member (design section 5)
# Reads the frozen roster and the FEC cache. No downloads.
$ErrorActionPreference = 'Stop'
$root  = Split-Path -Parent $PSScriptRoot
$cache = Join-Path $root 'data/raw/fec'
$cycle = 2022   # two-year period ending the year before the 118th starts
$fields = 'receipts', 'individual_contributions', 'other_political_committee_contributions', 'candidate_contribution', 'loans_made_by_candidate'

# Rows for one FEC file, up to the stat cycle. Rows with an empty cycle are ignored (A2).
function Get-Rows($id) {
  $path = Join-Path $cache "$id.json"
  if (-not (Test-Path $path)) { throw "Missing FEC file: $id" }
  $data = [IO.File]::ReadAllText($path) | ConvertFrom-Json
  $rows = @($data.results | Where-Object { $_.cycle -and [int]$_.cycle -le $cycle })
  if (@($rows | Group-Object cycle | Where-Object { $_.Count -gt 1 }).Count) { throw "Repeated cycle in $id" }
  foreach ($r in $rows) {
    foreach ($f in $fields) {
      if ($r.PSObject.Properties.Name -notcontains $f) { throw "Field $f missing in $id" }
    }
  }
  return $rows
}

$roster = [IO.File]::ReadAllText((Join-Path $root 'data/snapshots/roster_118.json')) | ConvertFrom-Json
# FEC IDs missing from the roster source (CG-27). The frozen roster is not changed.
foreach ($x in (Import-Csv (Join-Path $PSScriptRoot 'fec_id_fixes.csv'))) {
  $p = $roster | Where-Object { $_.bioguide_id -eq $x.bioguide_id }
  if (-not $p) { throw "Not in roster: $($x.name)" }
  if ($p.fec_ids -notcontains $x.fec_id) { $p.fec_ids = @($p.fec_ids) + $x.fec_id }
}
$fixes  = @(Import-Csv (Join-Path $PSScriptRoot 'fec_committee_fixes.csv'))

$members = @(foreach ($m in $roster) {
  $ids  = @($m.fec_ids | Where-Object { $_ -and $_ -notlike 'P*' })   # R20
  $rows = @(foreach ($id in $ids) { Get-Rows $id })
  # Committee totals only fill cycles the candidate totals do not have (design section 4)
  $have = @($rows | ForEach-Object { [int]$_.cycle })
  foreach ($x in @($fixes | Where-Object { $_.bioguide_id -eq $m.bioguide_id })) {
    $rows += @(Get-Rows $x.committee_id | Where-Object { $have -notcontains [int]$_.cycle })
  }
  $now = @($rows | Where-Object { [int]$_.cycle -eq $cycle })

  # Decimal keeps the cents exact
  $c = @{}; foreach ($f in $fields) { $c[$f] = [decimal]0; foreach ($r in $now) { $c[$f] += [decimal]$r.$f } }
  $life = [decimal]0; foreach ($r in $rows) { $life += [decimal]$r.receipts }

  # Cycles missing between the first one on file and the stat cycle (CG-08)
  $cycles = @($rows | ForEach-Object { [int]$_.cycle } | Sort-Object -Unique)
  $gaps = @(if ($cycles.Count) { for ($y = $cycles[0]; $y -le $cycle; $y += 2) { if ($cycles -notcontains $y) { $y } } })

  $has = $now.Count -gt 0
  [pscustomobject][ordered]@{
    bioguide_id       = $m.bioguide_id
    name              = $m.name
    fec_ids           = $ids
    has_cycle_data    = $has
    cycle_receipts    = if ($has) { $c['receipts'] } else { $null }
    cycle_individual  = if ($has) { $c['individual_contributions'] } else { $null }
    cycle_pac         = if ($has) { $c['other_political_committee_contributions'] } else { $null }
    cycle_self        = if ($has) { $c['candidate_contribution'] + $c['loans_made_by_candidate'] } else { $null }
    lifetime_receipts = if ($rows.Count) { $life } else { $null }
    first_cycle       = if ($cycles.Count) { $cycles[0] } else { $null }
    gap_cycles        = $gaps
  }
})

$with = @($members | Where-Object { $_.has_cycle_data })
"members: $($members.Count) | with $cycle data: $($with.Count) | without: $($members.Count - $with.Count)"
"no lifetime data: $(@($members | Where-Object { $null -eq $_.lifetime_receipts }).Count)"
"zero or negative $cycle receipts: $(@($with | Where-Object { $_.cycle_receipts -le 0 } | ForEach-Object { $_.name }) -join ', ')"
$g = @($members | Where-Object { $_.gap_cycles.Count -gt 0 })
"members with gaps before ${cycle}: $($g.Count) | earliest cycle on file: $(($members | Where-Object { $_.first_cycle } | Measure-Object first_cycle -Minimum).Minimum)"
