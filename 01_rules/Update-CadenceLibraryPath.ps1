param(
  [string]$LibraryRoot = "D:\chr18\Documents\cadence\lib",
  [string]$EnvFile = "D:\Cadence\SPB_Data\pcbenv\env"
)

$ErrorActionPreference = "Stop"

function Convert-ToCadencePath {
  param([string]$Path)
  return ($Path -replace "\\", "/")
}

function Normalize-PathToken {
  param([string]$Token)
  return ((Convert-ToCadencePath $Token).Trim().TrimEnd([char[]]"/")).ToLowerInvariant()
}

function Get-LibraryDirs {
  param(
    [string]$Root,
    [string]$SubDir,
    [string]$Filter
  )

  $base = Join-Path $Root $SubDir
  if (-not (Test-Path -LiteralPath $base)) {
    return @()
  }

  $dirs = @()
  $dirs += Get-Item -LiteralPath $base
  $dirs += Get-ChildItem -LiteralPath $base -Directory -Recurse

  $dirs |
    Where-Object { Get-ChildItem -LiteralPath $_.FullName -Filter $Filter -File -ErrorAction SilentlyContinue } |
    Sort-Object FullName |
    ForEach-Object { Convert-ToCadencePath $_.FullName }
}

function Get-ExistingPathTokens {
  param(
    [string[]]$Lines,
    [string]$Name
  )

  $pattern = "^\s*set\s+$Name\s*=\s*(.*)$"
  foreach ($line in $Lines) {
    if ($line -match $pattern) {
      return @($Matches[1] -split "\s+" | Where-Object { $_ })
    }
  }

  return @()
}

function Update-EnvPathLine {
  param(
    [string[]]$Lines,
    [string]$Name,
    [string[]]$LibraryDirs,
    [string]$LibraryRootPath
  )

  $defaultTokens = @(
    ".",
    "symbols",
    "..",
    "../symbols"
  )

  if ($Name -eq "padpath") {
    $defaultTokens += @(
      "d:/cadence/spb_16.6/share/pcb/pcb_lib/symbols"
    )
  } elseif ($Name -eq "psmpath") {
    $defaultTokens += @(
      "d:/cadence/spb_16.6/share/pcb/pcb_lib/symbols"
    )
  }

  $defaultKeys = @{}
  foreach ($token in $defaultTokens) {
    $defaultKeys[(Normalize-PathToken $token)] = $true
  }

  $libraryRootKey = Normalize-PathToken $LibraryRootPath
  $existingTokens = @(Get-ExistingPathTokens -Lines $Lines -Name $Name)
  $preservedTokens = foreach ($token in $existingTokens) {
    $key = Normalize-PathToken $token
    if ($defaultKeys.ContainsKey($key)) {
      continue
    }
    if (($key -eq $libraryRootKey) -or $key.StartsWith("$libraryRootKey/")) {
      continue
    }
    $token
  }

  $seen = @{}
  # Search project symbols before Cadence examples with the same package name.
  $orderedPaths = $defaultTokens + $preservedTokens + $LibraryDirs
  if ($Name -eq "psmpath") {
    $orderedPaths = $defaultTokens[0..3] + @($preservedTokens) + $LibraryDirs + $defaultTokens[4]
  }
  $allTokens = foreach ($token in $orderedPaths) {
    if ([string]::IsNullOrWhiteSpace($token)) {
      continue
    }

    $cleanToken = Convert-ToCadencePath $token
    $key = Normalize-PathToken $cleanToken
    if (-not $seen.ContainsKey($key)) {
      $seen[$key] = $true
      $cleanToken
    }
  }

  $newLine = "set $Name = " + ($allTokens -join " ")
  $pattern = "^\s*set\s+$Name\s*="
  $found = $false
  $out = foreach ($line in $Lines) {
    if ($line -match $pattern) {
      $found = $true
      $newLine
    } else {
      $line
    }
  }

  if (-not $found) {
    $out += $newLine
  }

  return $out
}

if (-not (Test-Path -LiteralPath $LibraryRoot)) {
  throw "Library root not found: $LibraryRoot"
}

$LibraryRoot = (Resolve-Path -LiteralPath $LibraryRoot).Path
$LibraryRootCadencePath = Convert-ToCadencePath $LibraryRoot

$envDir = Split-Path -Parent $EnvFile
if (-not (Test-Path -LiteralPath $envDir)) {
  New-Item -ItemType Directory -Path $envDir | Out-Null
}

if (Test-Path -LiteralPath $EnvFile) {
  $timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
  Copy-Item -LiteralPath $EnvFile -Destination "$EnvFile.bak_$timestamp"
  $lines = Get-Content -LiteralPath $EnvFile
} else {
  $lines = @(
    'source $TELENV',
    '',
    '### User Preferences section',
    '### This section is managed by Cadence_Library\00_rules\Update-CadenceLibraryPath.ps1.'
  )
}

$padDirs = @(Get-LibraryDirs -Root $LibraryRoot -SubDir "02_padstack" -Filter "*.pad") + @(Get-LibraryDirs -Root $LibraryRoot -SubDir "06_released/pad" -Filter "*.pad")
$psmDirs = @(Get-LibraryDirs -Root $LibraryRoot -SubDir "03_footprint" -Filter "*.psm") + @(Get-LibraryDirs -Root $LibraryRoot -SubDir "06_released/psm" -Filter "*.psm")

$lines = @(Update-EnvPathLine -Lines $lines -Name "padpath" -LibraryDirs $padDirs -LibraryRootPath $LibraryRootCadencePath)
$lines = @(Update-EnvPathLine -Lines $lines -Name "psmpath" -LibraryDirs $psmDirs -LibraryRootPath $LibraryRootCadencePath)

$stepDirs = @(Get-LibraryDirs -Root $LibraryRoot -SubDir "05_3d_step" -Filter "*.stp")
if ($stepDirs.Count -gt 0) {
  $lines = @(Update-EnvPathLine -Lines $lines -Name "steppath" -LibraryDirs $stepDirs -LibraryRootPath $LibraryRootCadencePath)
}

Set-Content -LiteralPath $EnvFile -Value $lines -Encoding ASCII

Write-Host "Updated Cadence library paths:"
Write-Host "  EnvFile : $EnvFile"
Write-Host "  PADPATH : $($padDirs.Count) library directories"
Write-Host "  PSMPATH : $($psmDirs.Count) library directories"
Write-Host "  STEPPATH: $($stepDirs.Count) library directories"
