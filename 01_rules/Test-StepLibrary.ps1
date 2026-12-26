[CmdletBinding()]
param([string]$Readback)

$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$models = Join-Path $root '05_3d_step'
$release = Join-Path $root '06_released/psm'
$mapped = @(Import-Csv (Join-Path $models 'mapping.csv'))
$pending = @(Import-Csv (Join-Path $models 'unmatched.csv'))
$packages = @(Get-ChildItem $release -File -Filter '*.psm')
$names = @($mapped.Footprint) + @($pending.Footprint)
if (($names | Group-Object | Where-Object Count -ne 1) -or
    (Compare-Object $packages.BaseName $names)) {
    throw 'STEP inventory must classify each released package exactly once.'
}

$source = @{}
foreach ($file in Get-ChildItem (Join-Path $root '03_footprint') -Recurse -Filter '*.psm' -File) {
    $source.Add($file.BaseName, $file.FullName)
}
$loaded = @{}
if ($Readback) {
    foreach ($line in Get-Content -LiteralPath $Readback) {
        $loaded.Add($line.Split(' ')[0], $line)
    }
}
$hashes = @{}
foreach ($row in $mapped) {
    $n = $row.Footprint
    $file = $row.StepFile
    if ($file -cnotmatch '^[a-z0-9_]+\.stp$') { throw "Invalid model name for $n" }
    if (!$hashes.ContainsKey($file)) {
        $hashes[$file] = (Get-FileHash -LiteralPath (Join-Path $models $file)).Hash
    }
    if ($hashes[$file] -ne $row.SHA256) { throw "Model checksum mismatch for $n" }
    $published = Join-Path $release "$n.psm"
    if ((Get-FileHash $published).Hash -ne (Get-FileHash $source[$n]).Hash) {
        throw "Working and released packages differ for $n"
    }
    foreach ($path in @($published, [IO.Path]::ChangeExtension($source[$n], '.dra'))) {
        $bytes = [Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes($path))
        if (!$bytes.Contains($file) -or !$bytes.Contains($row.Transform)) {
            throw "Missing STEP mapping in $path"
        }
    }
    if ($Readback) {
        $expected = '{0} {1} "{2}" "{3}"' -f $n, $row.Pins, $file, $row.Transform
        if ($loaded[$n] -cne $expected) { throw "Allegro load mismatch for $n" }
    }
}
$actual = @(Get-ChildItem $models -Filter '*.stp' -File)
if (Compare-Object $actual.Name @($hashes.Keys)) { throw 'Unreferenced or missing STEP files.' }
Write-Output "PASS packages=$($names.Count) mapped=$($mapped.Count) models=$($hashes.Count) pending=$($pending.Count) readback=$([bool]$Readback)"
