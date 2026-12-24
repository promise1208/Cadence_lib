[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$ManifestPath,
    [string]$OutputDirectory,
    [switch]$RegisterDsn
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

$configPath = Join-Path $PSScriptRoot '..\config\library-config.psd1'
$modulePath = Join-Path $PSScriptRoot '..\modules\CisDatabase.psm1'
$config = Import-PowerShellDataFile -LiteralPath $configPath
Import-Module $modulePath -Force

if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path $PSScriptRoot '..\generated'
}
$output = (New-Item -Path $OutputDirectory -ItemType Directory -Force).FullName
$parts = @(Import-Csv -LiteralPath $ManifestPath)
$validated = @(ConvertTo-CisParts -Parts $parts -Config $config)
$mdbPath = Join-Path $output 'cadence_parts.mdb'
$dbcPath = Join-Path $output 'cadence_parts.dbc'

$mdbResult = New-CisMdb -Parts $validated -Path $mdbPath -Config $config
$dbcResult = New-CisDbc -Parts $validated -Path $dbcPath -Config $config
$cisFields = @(
    'Part Number',
    'Part Type',
    'Value',
    'Description',
    'Schematic Part',
    'Allegro PCB Footprint',
    'Reference Prefix',
    'Status'
)
$expectedTableCounts = @{}
$expectedTableColumns = @{}
foreach ($category in @($config.Categories)) {
    $expectedTableCounts[[string]$category] = @($validated | Where-Object {
        [string]::Equals(
            [string]$_.Category,
            [string]$category,
            [System.StringComparison]::Ordinal
        )
    }).Count
    $expectedTableColumns[[string]$category] = [string[]]@($cisFields)
}
$dsnResult = if ($RegisterDsn) {
    Register-CisDsn -Name $config.DsnName -Path $mdbPath `
        -BackupDirectory (Join-Path $output 'dsn-backups') `
        -ExpectedTableCounts $expectedTableCounts `
        -ExpectedTableColumns $expectedTableColumns
}
else {
    $null
}

[pscustomobject][ordered]@{
    MdbPath = $mdbResult.Path
    DbcPath = $dbcResult.Path
    TableCount = $mdbResult.TableCount
    RecordCount = $mdbResult.RecordCount
    DsnName = $config.DsnName
    DsnRegistered = ($null -ne $dsnResult -and $dsnResult.Registered)
    DsnOdbcVerified = ($null -ne $dsnResult -and $dsnResult.OdbcVerified)
}
