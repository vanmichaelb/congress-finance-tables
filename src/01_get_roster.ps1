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
