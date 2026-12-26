[CmdletBinding()]
param(
    [string]$MappingCsv = 'D:\chr18\Documents\cadence\lib\05_cis_database\reports\footprint_geometry_and_naming.csv',
    [string]$LibraryRoot = 'D:\chr18\Documents\cadence\lib',
    [switch]$DryRun,
    [switch]$Execute
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

if (-not $Execute -and -not $DryRun) {
    $DryRun = $true
}

if (-not (Test-Path -LiteralPath $MappingCsv -PathType Leaf)) {
    throw "Mapping CSV not found: $MappingCsv"
}

$rows = @(Import-Csv -LiteralPath $MappingCsv)
$targets = @($rows | Where-Object {
    $_.RenameStatus -eq 'ReadyToRecompile' -and
    $_.OldName -ne $_.StandardName -and
    $_.HasDra -eq 'True' -and
    (Test-Path -LiteralPath $_.DraPath -PathType Leaf)
})

Write-Host "Loaded $($rows.Count) rows from $MappingCsv"
Write-Host "ReadyToRecompile targets: $($targets.Count)"

# Validate target names
$badNames = @($targets | Where-Object {
    $_.StandardName -notmatch '^[a-z0-9_]+$' -or $_.StandardName.Length -gt 31
})
if ($badNames.Count -gt 0) {
    throw "Found $($badNames.Count) invalid StandardName entries (must be [a-z0-9_], len <= 31)."
}
$dups = @($rows | Group-Object StandardName | Where-Object { $_.Count -gt 1 })
if ($dups.Count -gt 0) {
    throw "Found $($dups.Count) duplicate StandardName entries in mapping CSV."
}

if ($DryRun -and -not $Execute) {
    Write-Host "[DRY-RUN] Previewing first 20 renames (no files modified):"
    $targets | Select-Object -First 20 OldName, StandardName, Category, PinCount, MountType, MinPitch_mm | Format-Table -AutoSize
    Write-Host "[DRY-RUN] Total files that would be recompiled via Allegro: $($targets.Count)"
    Write-Host "To execute once Cadence 16.6 license is active, rerun with -Execute."
    return
}

# Verify Allegro 16.6 license availability before touching anything
$cadenceBin = 'D:\Cadence\SPB_16.6\tools\pcb\bin'
$allegroExe = Join-Path $cadenceBin 'allegro.exe'
$dbstatExe  = Join-Path $cadenceBin 'dbstat.exe'
$tempParent = Join-Path $env:LOCALAPPDATA 'Temp\dsh'
$tmpDir = Join-Path $tempParent ('cadence_rename_' + [guid]::NewGuid().ToString('N'))
$null = New-Item -ItemType Directory -Path $tmpDir -Force

try {
    $probeScr = Join-Path $tmpDir 'lic_probe.scr'
    Set-Content -LiteralPath $probeScr -Value @('exit') -Encoding ASCII
    Push-Location $tmpDir
    try {
        $prevEap = $ErrorActionPreference
        $ErrorActionPreference = 'Continue'
        $licOut = (& $allegroExe -product Allegro_PCB_Design_GXL -nographic -s $probeScr 2>&1 | Out-String)
        $licExit = $LASTEXITCODE
        $ErrorActionPreference = $prevEap
    } finally {
        $ErrorActionPreference = 'Stop'
        Pop-Location
    }
    if ($licExit -ne 0 -or $licOut -match '(?i)No licenses available') {
        throw "Allegro 16.6 license is not available. Start the license server and retry. Output: $($licOut.Trim())"
    }

    Add-Type -AssemblyName Microsoft.VisualBasic
    $relPsmDir = Join-Path $LibraryRoot '06_released\psm'
    $cisCsv = Join-Path $LibraryRoot '05_cis_database\generated\cis_parts.csv'
    $newCisScript = Join-Path $LibraryRoot '05_cis_database\scripts\New-CisDatabase.ps1'

    $renameMap = @{}
    $staged = New-Object 'System.Collections.Generic.List[object]'
    $ilLines = New-Object 'System.Collections.Generic.List[string]'
    $logCsv = ($tmpDir -replace '\\', '/') + '/compile_results.csv'
    $ilLines.Add("let((p res)")
    $ilLines.Add("  p = outfile(`"$logCsv`" `"w`")")

    foreach ($t in $targets) {
        $draDir = Split-Path -Parent $t.DraPath
        $newDra = Join-Path $draDir "$($t.StandardName).dra"
        $newPsm = Join-Path $draDir "$($t.StandardName).psm"
        if ((Test-Path -LiteralPath $newDra) -or (Test-Path -LiteralPath $newPsm) -or
            (Test-Path -LiteralPath (Join-Path $relPsmDir "$($t.StandardName).psm"))) {
            Write-Host "  SKIP (destination already exists): $newDra"
            continue
        }
        Copy-Item -LiteralPath $t.DraPath -Destination $newDra -Force
        $draFwd = $newDra -replace '\\', '/'
        $psmFwd = $newPsm -replace '\\', '/'
        $ilLines.Add("  res = axlOpenDesign(?design `"$draFwd`" ?mode `"wf`")")
        $ilLines.Add("  if(res then")
        $ilLines.Add("    if(axlCompileSymbol(?symbol `"$psmFwd`" ?type `"package`" ?silent t) then")
        $ilLines.Add("      axlSaveDesign(?design `"$draFwd`" ?noConfirm t)")
        $ilLines.Add("      fprintf(p `"OK,%s,%s\n`" `"$($t.OldName)`" `"$($t.StandardName)`")")
        $ilLines.Add("    else")
        $ilLines.Add("      fprintf(p `"COMPILE_FAIL,%s,%s\n`" `"$($t.OldName)`" `"$($t.StandardName)`")")
        $ilLines.Add("    )")
        $ilLines.Add("  else")
        $ilLines.Add("    fprintf(p `"OPEN_FAIL,%s,%s\n`" `"$($t.OldName)`" `"$($t.StandardName)`")")
        $ilLines.Add("  )")
        $staged.Add([pscustomobject]@{
            OldName = $t.OldName
            NewName = $t.StandardName
            OldDra = $t.DraPath
            OldPsm = $t.PsmPath
            NewDra = $newDra
            NewPsm = $newPsm
        })
    }
    $ilLines.Add("  close(p)")
    $ilLines.Add(")")

    $ilPath = Join-Path $tmpDir 'batch_compile.il'
    $scrPath = Join-Path $tmpDir 'batch_compile.scr'
    Set-Content -LiteralPath $ilPath -Value $ilLines -Encoding ASCII
    @(
        "skill load(`"$($ilPath -replace '\\', '/')`")"
        "exit"
    ) | Set-Content -LiteralPath $scrPath -Encoding ASCII

    Write-Host "Compiling $($staged.Count) renamed .dra -> .psm via Allegro 16.6 SKILL..."
    Push-Location $tmpDir
    try {
        $prevEap = $ErrorActionPreference
        $ErrorActionPreference = 'Continue'
        & $allegroExe -product Allegro_PCB_Design_GXL -nographic -s $scrPath 2>&1 | Out-Null
        $ErrorActionPreference = $prevEap
    } finally {
        $ErrorActionPreference = 'Stop'
        Pop-Location
    }

    $succeeded = 0
    $failed = 0
    foreach ($s in $staged) {
        if (-not (Test-Path -LiteralPath $s.NewPsm -PathType Leaf)) {
            $failed++
            Write-Host "  FAIL (no new psm): $($s.OldName) -> $($s.NewName)"
            if (Test-Path -LiteralPath $s.NewDra) {
                [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile($s.NewDra, 'OnlyErrorDialogs', 'SendToRecycleBin')
            }
            continue
        }
        $statOut = (& $dbstatExe $s.NewPsm 2>&1 | Out-String)
        if ($statOut -notmatch ':\s*(\d+)\.(\d+)\b' -or [int]$Matches[1] -gt 16 -or ([int]$Matches[1] -eq 16 -and [int]$Matches[2] -gt 6)) {
            $failed++
            Write-Host "  FAIL (dbstat gate): $($s.OldName) -> $($s.NewName)"
            [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile($s.NewPsm, 'OnlyErrorDialogs', 'SendToRecycleBin')
            [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile($s.NewDra, 'OnlyErrorDialogs', 'SendToRecycleBin')
            continue
        }
        Copy-Item -LiteralPath $s.NewPsm -Destination (Join-Path $relPsmDir "$($s.NewName).psm") -Force
        $oldRelPsm = Join-Path $relPsmDir "$($s.OldName).psm"
        if (Test-Path -LiteralPath $oldRelPsm) {
            [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile($oldRelPsm, 'OnlyErrorDialogs', 'SendToRecycleBin')
        }
        if (Test-Path -LiteralPath $s.OldPsm) {
            [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile($s.OldPsm, 'OnlyErrorDialogs', 'SendToRecycleBin')
        }
        if (Test-Path -LiteralPath $s.OldDra) {
            [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile($s.OldDra, 'OnlyErrorDialogs', 'SendToRecycleBin')
        }
        $renameMap[$s.OldName.ToLowerInvariant()] = $s.NewName
        $succeeded++
    }

    Write-Host "Recompile complete: Succeeded=$succeeded Failed=$failed"

    if ($renameMap.Count -gt 0 -and (Test-Path -LiteralPath $cisCsv)) {
        $cisRows = Import-Csv -LiteralPath $cisCsv
        $updated = 0
        foreach ($r in $cisRows) {
            $fp = ([string]$r.'Allegro PCB Footprint').Trim().ToLowerInvariant()
            if ($fp -and $renameMap.ContainsKey($fp)) {
                $newFp = $renameMap[$fp]
                $r.'Allegro PCB Footprint' = $newFp
                $r.Description = ($r.Description -replace "->\s*$([regex]::Escape($fp))\s*$", "-> $newFp")
                $updated++
            }
        }
        $cisRows | Export-Csv -LiteralPath $cisCsv -NoTypeInformation -Encoding UTF8
        Write-Host "Updated $updated CIS CSV references. Rebuilding MDB/DBC/DSN..."
        & $newCisScript -ManifestPath $cisCsv -OutputDirectory (Split-Path -Parent $cisCsv) -RegisterDsn
    }
}
finally {
    if (Test-Path -LiteralPath $tmpDir) {
        $resolved = (Resolve-Path -LiteralPath $tmpDir).Path
        if ((Split-Path $resolved -Parent) -ne $tempParent -or
            (Split-Path $resolved -Leaf) -notmatch '^cadence_rename_[0-9a-f]{32}$') {
            throw 'Unexpected cleanup path'
        }
        Add-Type -AssemblyName Microsoft.VisualBasic
        [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteDirectory($resolved, 'OnlyErrorDialogs', 'SendToRecycleBin')
    }
}
