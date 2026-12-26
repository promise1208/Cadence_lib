[CmdletBinding()]
param(
    [string]$CadenceRoot = 'D:\Cadence\SPB_16.6',
    [string]$ReportPath,
    [switch]$Strict
)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$release = Join-Path $root '06_released\psm'
$parts = Import-Csv (Join-Path $root '05_cis_database\generated\cis_parts.csv')
$packages = @(Get-ChildItem $release -Filter '*.psm' -File | Sort-Object Name)
$allegro = Join-Path $CadenceRoot 'tools\pcb\bin\allegro.exe'
$board = Join-Path $CadenceRoot 'share\pcb\translators\altium_proj_template\worklib\top\physical\Altium_Template1.brd'
if ($ReportPath) { $ReportPath = [IO.Path]::GetFullPath($ReportPath) }
$parent = Join-Path $env:LOCALAPPDATA 'Temp\dsh'
$work = Join-Path $parent ('cis_load_' + [guid]::NewGuid().ToString('N'))
$null = New-Item -ItemType Directory -Path $work -Force
Add-Type -AssemblyName Microsoft.VisualBasic
Push-Location $work
try {
    Copy-Item -LiteralPath $board -Destination src.brd
    $names = foreach ($p in $packages) {
        if ($p.BaseName -notmatch '^[a-zA-Z0-9_.-]+$') { throw "Unsupported name $($p.Name)" }
        '"' + $p.BaseName + '"'
    }
    $psmPath = $release.Replace('\','/')
    $padPath = (Join-Path $root '06_released/pad').Replace('\','/')
    $stepPath = (Join-Path $root '05_3d_step').Replace('\','/')
    if ($root -match '[^a-zA-Z0-9_:/\\.-]') { throw 'Allegro batch mode requires a plain ASCII library path without spaces.' }
    $skill = @"
unless(axlOpenDesign(?design "src.brd" ?mode "wf") error("Cannot open template"))
axlDBChangeDesignUnits("mils" 3)
unless(axlSetVariable("psmpath" "$psmPath") error("PSMPATH"))
unless(axlSetVariable("padpath" "$padPath") error("PADPATH"))
unless(axlSetVariable("steppath" "$stepPath") error("STEPPATH"))
f=outfile("load.txt")
step=outfile("step.txt")
foreach(n list(
$($names -join "`n")
)
 s=axlLoadSymbol("PACKAGE" n)
 if(s then
  fprintf(f "%s OK" n)
  foreach(x s->pins fprintf(f " %s" x->number))
  fprintf(f "\n")
  fprintf(step "%s %L %L %L\n" n length(s->pins) s->prop->PKGDEF_STEP_FILE s->prop->PKGDEF_STEP_TRANSFORMATION)
 else fprintf(f "%s FAILED\n" n))
)
close(f)
close(step)
axlSaveDesign(?design "checked.brd" ?noConfirm t)
"@
    Set-Content load.il $skill -Encoding ASCII
    Set-Content load.scr @('skill load("load.il")','exit') -Encoding ASCII
    $ErrorActionPreference = 'Continue'
    & $allegro -product Allegro_PCB_Design_GXL -nographic -s load.scr 2>&1 | Out-Null
    $rc = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    if ($rc -ne 0 -or !(Test-Path load.txt)) { throw "Allegro load audit failed ($rc)" }
    $loaded = @{}
    $report = @(foreach ($line in Get-Content load.txt) {
        $cols = $line -split ' ',3
        $loaded.Add($cols[0],$cols[1])
        [pscustomobject]@{Footprint=$cols[0];Load=$cols[1];PinNumbers=$cols[2]}
    })
    if ($report.Count -ne $packages.Count -or (Compare-Object $packages.BaseName $report.Footprint)) {
        throw 'Incomplete Allegro symbol enumeration'
    }
    if ($ReportPath) { $report | Export-Csv -LiteralPath $ReportPath -NoTypeInformation -Encoding UTF8 }
    $verified = @($parts | Where-Object Status -eq Verified)
    $bad = @($verified | Where-Object { $loaded[$_.'Allegro PCB Footprint'] -ne 'OK' })
    $failed = @($report | Where-Object Load -eq FAILED)
    Write-Output "Loaded=$($report.Count-$failed.Count)/$($report.Count) Verified=$($verified.Count) BrokenBindings=$($bad.Count)"
    if ($bad.Count) { throw 'Verified CIS records refer to unloadable packages.' }
    & (Join-Path $PSScriptRoot 'Test-StepLibrary.ps1') -Readback (Join-Path $work 'step.txt')
    $known = @(Import-Csv (Join-Path $root '05_cis_database/reports/footprint_load_failures.csv') | ForEach-Object { $_.Footprint })
    $unexpected = @($failed | Where-Object { $_.Footprint -notin $known })
    if ($unexpected.Count) { throw ("New failures: " + ($unexpected.Footprint -join ', ')) }
    if ($Strict -and $failed.Count) { throw "Strict audit found $($failed.Count) unloaded packages." }
    if ($failed.Count) { Write-Warning ("Unloaded packages: " + ($failed.Footprint -join ', ')) }
}
finally {
    Pop-Location
    if ((Split-Path $work -Parent) -eq $parent -and (Split-Path $work -Leaf) -match '^cis_load_[0-9a-f]{32}$') {
        [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteDirectory($work,'OnlyErrorDialogs','SendToRecycleBin')
    }
}
