[CmdletBinding()]
param(
    [string]$CaptureIni =
        'D:\Cadence\SPB_Data\cdssetup\OrCAD_Capture\16.6.0\Capture.ini',
    [Parameter(Mandatory = $true)][string]$DbcPath,
    [Parameter(Mandatory = $true)][string]$OlbDirectory,
    [Parameter(Mandatory = $true)][string]$PsmDirectory,
    [string]$LegacyLibraryRoot = 'D:\chr18\Documents\cadence\lib'
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

function Get-OrCadRegularFile {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$Kind
    )

    $item = Get-Item -LiteralPath ([IO.Path]::GetFullPath($Path)) -Force `
        -ErrorAction Stop
    if ($item.PSIsContainer -or
        ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) {
        throw "$Kind must be a regular file: '$Path'."
    }
    return $item
}

function Get-OrCadRegularDirectory {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$Kind
    )

    $item = Get-Item -LiteralPath ([IO.Path]::GetFullPath($Path)) -Force `
        -ErrorAction Stop
    if (-not $item.PSIsContainer -or
        ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) {
        throw "$Kind must be a non-reparse directory: '$Path'."
    }
    return $item
}

function Read-OrCadIniDocument {
    param([Parameter(Mandatory = $true)][string]$Path)

    $bytes = [IO.File]::ReadAllBytes($Path)
    $offset = 0
    $preamble = [byte[]]@()
    if ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and
        $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) {
        $encoding = New-Object Text.UTF8Encoding($false, $true)
        $offset = 3
        $preamble = [byte[]]@(0xEF, 0xBB, 0xBF)
    }
    elseif ($bytes.Length -ge 2 -and $bytes[0] -eq 0xFF -and
        $bytes[1] -eq 0xFE) {
        $encoding = New-Object Text.UnicodeEncoding($false, $false, $true)
        $offset = 2
        $preamble = [byte[]]@(0xFF, 0xFE)
    }
    elseif ($bytes.Length -ge 2 -and $bytes[0] -eq 0xFE -and
        $bytes[1] -eq 0xFF) {
        $encoding = New-Object Text.UnicodeEncoding($true, $false, $true)
        $offset = 2
        $preamble = [byte[]]@(0xFE, 0xFF)
    }
    else {
        $encoding = New-Object Text.UTF8Encoding($false, $true)
    }
    try {
        $text = $encoding.GetString($bytes, $offset, $bytes.Length - $offset)
    }
    catch [Text.DecoderFallbackException] {
        $encoding = [Text.Encoding]::GetEncoding(936)
        $text = $encoding.GetString($bytes)
        $preamble = [byte[]]@()
    }
    $newLineMatch = [regex]::Match($text, "`r`n|`n|`r")
    $newLine = if ($newLineMatch.Success) {
        $newLineMatch.Value
    }
    else { "`r`n" }
    $trailingNewLine = [regex]::IsMatch($text, "(`r`n|`n|`r)$")
    $lines = @([regex]::Split($text, "`r`n|`n|`r"))
    if ($trailingNewLine -and $lines.Count -gt 0) {
        if ($lines.Count -eq 1) { $lines = @() }
        else { $lines = @($lines[0..($lines.Count - 2)]) }
    }
    return [pscustomobject][ordered]@{
        Lines = [string[]]$lines
        NewLine = $newLine
        TrailingNewLine = $trailingNewLine
        Encoding = $encoding
        Preamble = $preamble
    }
}

function Get-OrCadIniSectionBounds {
    param(
        [AllowEmptyCollection()][string[]]$Lines,
        [Parameter(Mandatory = $true)][string]$Name
    )

    $start = -1
    $end = $Lines.Count
    $pattern = '^\s*\[' + [regex]::Escape($Name) + '\]\s*$'
    for ($index = 0; $index -lt $Lines.Count; $index++) {
        if ($start -lt 0 -and [regex]::IsMatch(
                $Lines[$index],
                $pattern,
                [Text.RegularExpressions.RegexOptions]::IgnoreCase
            )) {
            $start = $index
            continue
        }
        if ($start -ge 0 -and $Lines[$index] -match '^\s*\[[^]]+\]\s*$') {
            $end = $index
            break
        }
    }
    return [pscustomobject][ordered]@{ Start = $start; End = $end }
}

function Set-OrCadIniSection {
    param(
        [AllowEmptyCollection()][string[]]$Lines,
        [Parameter(Mandatory = $true)][string]$Name,
        [AllowEmptyCollection()][string[]]$Body
    )

    $bounds = Get-OrCadIniSectionBounds -Lines $Lines -Name $Name
    $output = New-Object 'System.Collections.Generic.List[string]'
    if ($bounds.Start -lt 0) {
        foreach ($line in $Lines) { $output.Add($line) }
        if ($output.Count -gt 0 -and
            -not [string]::IsNullOrWhiteSpace($output[$output.Count - 1])) {
            $output.Add('')
        }
        $output.Add('[' + $Name + ']')
        foreach ($line in $Body) { $output.Add($line) }
        return @($output.ToArray())
    }
    for ($index = 0; $index -lt $bounds.Start; $index++) {
        $output.Add($Lines[$index])
    }
    $output.Add('[' + $Name + ']')
    foreach ($line in $Body) { $output.Add($line) }
    for ($index = $bounds.End; $index -lt $Lines.Count; $index++) {
        $output.Add($Lines[$index])
    }
    return @($output.ToArray())
}

function Set-OrCadIniKey {
    param(
        [AllowEmptyCollection()][string[]]$Lines,
        [Parameter(Mandatory = $true)][string]$Section,
        [Parameter(Mandatory = $true)][string]$Key,
        [AllowEmptyString()][string]$Value
    )

    $bounds = Get-OrCadIniSectionBounds -Lines $Lines -Name $Section
    $body = New-Object 'System.Collections.Generic.List[string]'
    $found = $false
    if ($bounds.Start -ge 0) {
        $pattern = '^\s*' + [regex]::Escape($Key) + '\s*='
        for ($index = $bounds.Start + 1; $index -lt $bounds.End; $index++) {
            if ([regex]::IsMatch(
                    $Lines[$index],
                    $pattern,
                    [Text.RegularExpressions.RegexOptions]::IgnoreCase
                )) {
                if (-not $found) {
                    $body.Add($Key + '=' + $Value)
                    $found = $true
                }
                continue
            }
            $body.Add($Lines[$index])
        }
    }
    if (-not $found) { $body.Insert(0, $Key + '=' + $Value) }
    return @(Set-OrCadIniSection -Lines $Lines -Name $Section `
        -Body $body.ToArray())
}

function Get-OrCadIndexedValues {
    param(
        [AllowEmptyCollection()][string[]]$Lines,
        [Parameter(Mandatory = $true)][string]$Section,
        [Parameter(Mandatory = $true)][string]$Prefix
    )

    $bounds = Get-OrCadIniSectionBounds -Lines $Lines -Name $Section
    if ($bounds.Start -lt 0) { return @() }
    $values = New-Object 'System.Collections.Generic.List[string]'
    $pattern = '^\s*' + [regex]::Escape($Prefix) +
        '\d+\s*=\s*(?<value>.*)\s*$'
    for ($index = $bounds.Start + 1; $index -lt $bounds.End; $index++) {
        $match = [regex]::Match(
            $Lines[$index],
            $pattern,
            [Text.RegularExpressions.RegexOptions]::IgnoreCase
        )
        if ($match.Success -and
            -not [string]::IsNullOrWhiteSpace($match.Groups['value'].Value)) {
            $values.Add($match.Groups['value'].Value.Trim())
        }
    }
    return @($values.ToArray())
}

function Add-OrCadUniquePath {
    param(
        [Parameter(Mandatory = $true)][AllowEmptyCollection()]
        [Collections.Generic.List[string]]$List,
        [Parameter(Mandatory = $true)][AllowEmptyCollection()]
        [Collections.Generic.HashSet[string]]$Seen,
        [AllowEmptyString()][string]$Value
    )

    if ([string]::IsNullOrWhiteSpace($Value)) { return }
    $key = $Value.Trim().Trim('"').Replace('/', '\').TrimEnd('\')
    if ($Seen.Add($key)) { $List.Add($Value.Trim().Trim('"')) }
}

function New-OrCadIndexedSectionBody {
    param(
        [Parameter(Mandatory = $true)][string]$Prefix,
        [AllowEmptyCollection()][string[]]$Values
    )

    $body = New-Object 'System.Collections.Generic.List[string]'
    $body.Add('Number of Configured Libraries=' + $Values.Count)
    for ($index = 0; $index -lt $Values.Count; $index++) {
        $body.Add($Prefix + $index + '=' + $Values[$index])
    }
    return @($body.ToArray())
}

function Write-OrCadIniDocument {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [AllowEmptyCollection()][string[]]$Lines,
        [Parameter(Mandatory = $true)][object]$Document
    )

    $text = @($Lines) -join $Document.NewLine
    if ($Document.TrailingNewLine) { $text += $Document.NewLine }
    $body = $Document.Encoding.GetBytes($text)
    $bytes = New-Object byte[] ($Document.Preamble.Length + $body.Length)
    if ($Document.Preamble.Length -gt 0) {
        [Buffer]::BlockCopy(
            $Document.Preamble, 0, $bytes, 0, $Document.Preamble.Length
        )
    }
    if ($body.Length -gt 0) {
        [Buffer]::BlockCopy(
            $body, 0, $bytes, $Document.Preamble.Length, $body.Length
        )
    }
    $temporaryPath = $Path + '.next-' + [guid]::NewGuid().ToString('N')
    $swapPath = $Path + '.swap-' + [guid]::NewGuid().ToString('N')
    try {
        [IO.File]::WriteAllBytes($temporaryPath, $bytes)
        [IO.File]::Replace($temporaryPath, $Path, $swapPath, $true)
        [IO.File]::Delete($swapPath)
    }
    finally {
        if (Test-Path -LiteralPath $temporaryPath -PathType Leaf) {
            [IO.File]::Delete($temporaryPath)
        }
        if (Test-Path -LiteralPath $swapPath -PathType Leaf) {
            [IO.File]::Delete($swapPath)
        }
    }
}

$capture = Get-OrCadRegularFile -Path $CaptureIni -Kind 'Capture.ini'
$dbc = Get-OrCadRegularFile -Path $DbcPath -Kind 'CIS DBC'
$olbRoot = Get-OrCadRegularDirectory -Path $OlbDirectory `
    -Kind 'Released OLB directory'
$psmRoot = Get-OrCadRegularDirectory -Path $PsmDirectory `
    -Kind 'Released PSM directory'
$olbs = @(Get-ChildItem -LiteralPath $olbRoot.FullName -File -Force |
    Where-Object { $_.Extension -ieq '.olb' } |
    Sort-Object @{Expression = { $_.Name.ToLowerInvariant() }}, Name)
if ($olbs.Count -eq 0) {
    throw "Released OLB directory contains no OLB files: '$($olbRoot.FullName)'."
}
if (@($olbs | Where-Object {
            ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0
        }).Count -ne 0) {
    throw 'Released OLB directory contains a reparse file.'
}

$document = Read-OrCadIniDocument -Path $capture.FullName
$lines = [string[]]$document.Lines
$legacyKey = [IO.Path]::GetFullPath($LegacyLibraryRoot).TrimEnd('\') + '\'

$existingFootprints = @(Get-OrCadIndexedValues -Lines $lines `
    -Section 'Allegro Footprints' -Prefix 'Dir')
$footprints = New-Object 'System.Collections.Generic.List[string]'
$seenFootprints = New-Object 'System.Collections.Generic.HashSet[string]' `
    ([StringComparer]::OrdinalIgnoreCase)
Add-OrCadUniquePath -List $footprints -Seen $seenFootprints `
    -Value $psmRoot.FullName
foreach ($value in $existingFootprints) {
    $normalized = $value.Replace('/', '\').Trim('"')
    if ($normalized -match '(?i)(^|\\)SPB_24\.1(\\|$)' -or
        $normalized.StartsWith($legacyKey, [StringComparison]::OrdinalIgnoreCase)) {
        continue
    }
    Add-OrCadUniquePath -List $footprints -Seen $seenFootprints -Value $value
}
$footprintBody = New-Object 'System.Collections.Generic.List[string]'
for ($index = 0; $index -lt $footprints.Count; $index++) {
    $footprintBody.Add('Dir' + $index + '=' + $footprints[$index])
}

$releasedOlbs = [string[]]@($olbs | ForEach-Object { $_.FullName })
$existingSymbols = @(Get-OrCadIndexedValues -Lines $lines `
    -Section 'Symbol Selector Configured Libraries' -Prefix 'Library')
$symbols = New-Object 'System.Collections.Generic.List[string]'
$seenSymbols = New-Object 'System.Collections.Generic.HashSet[string]' `
    ([StringComparer]::OrdinalIgnoreCase)
foreach ($value in $existingSymbols) {
    $normalized = $value.Replace('/', '\').Trim('"')
    if ($normalized -match '(?i)(^|\\)SPB_24\.1(\\|$)' -or
        $normalized.StartsWith($legacyKey, [StringComparison]::OrdinalIgnoreCase)) {
        continue
    }
    Add-OrCadUniquePath -List $symbols -Seen $seenSymbols -Value $value
}
foreach ($value in $releasedOlbs) {
    Add-OrCadUniquePath -List $symbols -Seen $seenSymbols -Value $value
}

$lines = @(Set-OrCadIniKey -Lines $lines -Section 'Part Management' `
    -Key 'Configuration File' -Value $dbc.FullName)
$lines = @(Set-OrCadIniSection -Lines $lines -Name 'Allegro Footprints' `
    -Body $footprintBody.ToArray())
$lines = @(Set-OrCadIniSection -Lines $lines `
    -Name 'Part Selector Configured Libraries' `
    -Body (New-OrCadIndexedSectionBody -Prefix 'Library' `
        -Values $releasedOlbs))
$lines = @(Set-OrCadIniSection -Lines $lines `
    -Name 'Symbol Selector Configured Libraries' `
    -Body (New-OrCadIndexedSectionBody -Prefix 'Library' `
        -Values ([string[]]$symbols.ToArray())))

$beforeSha256 = (Get-FileHash -LiteralPath $capture.FullName `
    -Algorithm SHA256).Hash
$backupPath = $capture.FullName + '.bak_' +
    (Get-Date -Format 'yyyyMMdd_HHmmss_fff') + '_' +
    [guid]::NewGuid().ToString('N').Substring(0, 8)
Copy-Item -LiteralPath $capture.FullName -Destination $backupPath `
    -ErrorAction Stop
Write-OrCadIniDocument -Path $capture.FullName -Lines $lines -Document $document
$afterSha256 = (Get-FileHash -LiteralPath $capture.FullName `
    -Algorithm SHA256).Hash

[pscustomobject][ordered]@{
    CaptureIni = $capture.FullName
    BackupPath = $backupPath
    BeforeSha256 = $beforeSha256
    AfterSha256 = $afterSha256
    DbcPath = $dbc.FullName
    PsmDirectory = $psmRoot.FullName
    ConfiguredOlbCount = $releasedOlbs.Count
    ConfiguredSymbolLibraryCount = $symbols.Count
}
