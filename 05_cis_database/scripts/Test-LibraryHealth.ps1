[CmdletBinding()]
param(
    [string]$LibraryRoot = '',
    [string]$CadenceBin = 'D:\Cadence\SPB_16.6\tools\pcb\bin',
    [string]$EnvFile = 'D:\Cadence\SPB_Data\pcbenv\env',
    [string]$CaptureIni = 'D:\Cadence\SPB_Data\cdssetup\OrCAD_Capture\16.6.0\Capture.ini',
    [string]$DsnName = 'CadenceParts1660',
    [switch]$SkipDbstat
)

$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrWhiteSpace($LibraryRoot)) {
    $LibraryRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
}
$failed = 0

function Report-Check([string]$Name, [bool]$Ok, [string]$Detail) {
    if ($Ok) {
        Write-Host ("[PASS] {0,-32} : {1}" -f $Name, $Detail)
    } else {
        Write-Host ("[FAIL] {0,-32} : {1}" -f $Name, $Detail) -ForegroundColor Red
        $script:failed++
    }
}

# 1. Required directories
$expectedTop = @('01_rules','02_padstack','03_footprint','04_capture_symbol','05_cis_database','06_released')
$missingTop = @($expectedTop | Where-Object { -not (Test-Path -LiteralPath (Join-Path $LibraryRoot $_) -PathType Container) })
Report-Check 'Directory structure' ($missingTop.Count -eq 0) $(if ($missingTop.Count -eq 0) { '01_rules..06_released present' } else { "Missing: $($missingTop -join ',')" })

# 2. Junk & lock files
$junk = @(Get-ChildItem -LiteralPath $LibraryRoot -Recurse -File -Force | Where-Object {
    $_.FullName -notmatch '\\\.git\\' -and ($_.Extension -match '^\.(log|jrl|bak|ldb|sav|tag|obk|dbk)$' -or $_.Name -match '\.(log|jrl),\d+$')
})
Report-Check 'Junk/lock files' ($junk.Count -eq 0) "count=$($junk.Count)"

# 3. Workspace <-> 06_released 1:1 parity
$pairs = @(
    @{ Label = 'PAD parity'; Work = '02_padstack'; Rel = '06_released\pad'; Ext = '*.pad' },
    @{ Label = 'PSM parity'; Work = '03_footprint'; Rel = '06_released\psm'; Ext = '*.psm' },
    @{ Label = 'OLB parity'; Work = '04_capture_symbol'; Rel = '06_released\olb'; Ext = '*.olb' }
)
foreach ($p in $pairs) {
    $w = @(Get-ChildItem -LiteralPath (Join-Path $LibraryRoot $p.Work) -Recurse -File -Filter $p.Ext | Select-Object -ExpandProperty Name | Sort-Object)
    $r = @(Get-ChildItem -LiteralPath (Join-Path $LibraryRoot $p.Rel) -File -Filter $p.Ext | Select-Object -ExpandProperty Name | Sort-Object)
    $diff = @(Compare-Object $w $r).Count
    Report-Check $p.Label ($diff -eq 0) "work=$($w.Count) rel=$($r.Count) diff=$diff"
}

# 4. CIS CSV integrity
$cisCsv = Join-Path $LibraryRoot '05_cis_database\generated\cis_parts.csv'
$relPsmSet = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
Get-ChildItem -LiteralPath (Join-Path $LibraryRoot '06_released\psm') -Filter *.psm -File | ForEach-Object { $null = $relPsmSet.Add($_.BaseName) }
$olbSet = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
Get-ChildItem -LiteralPath (Join-Path $LibraryRoot '06_released\olb') -Filter *.olb -File | ForEach-Object { $null = $olbSet.Add($_.BaseName) }

$csv = @(Import-Csv -LiteralPath $cisCsv)
$verified = @($csv | Where-Object Status -eq 'Verified')
$dangling = @($verified | Where-Object { -not $relPsmSet.Contains($_.'Allegro PCB Footprint') }).Count
$badOlb = @($csv | Where-Object { $_.'Schematic Part' -match '^([^\\]+)\\' -and -not $olbSet.Contains($Matches[1]) }).Count
$dups = @($csv | Group-Object {
    $sp = $_.'Schematic Part'.Trim()
    $pn = if ($sp -match '^[^\\]+\\(.+)$') { $Matches[1].Trim().ToLowerInvariant() } else { $sp.ToLowerInvariant() }
    "$($_.Category)||$pn"
} | Where-Object Count -gt 1).Count
Report-Check 'CIS CSV integrity' ($dangling -eq 0 -and $badOlb -eq 0 -and $dups -eq 0) "rows=$($csv.Count) verified=$($verified.Count) dangling=$dangling badOlb=$badOlb dup=$dups"

# 5. DBC XML validity
$dbcPath = Join-Path $LibraryRoot '05_cis_database\generated\cadence_parts.dbc'
[xml]$dbc = Get-Content -LiteralPath $dbcPath -Raw -Encoding UTF8
$tblCount = $dbc.SelectNodes('/CFGManager/DbTableCfg').Count
$cisVer = $dbc.CFGManager.CISVersion.Value
Report-Check 'DBC XML' ($cisVer -eq 'CIS Version 16.6' -and $tblCount -eq 11) "version='$cisVer' tables=$tblCount"

# 6. 32-bit ODBC parity
$ps32 = Join-Path $env:WINDIR 'SysWOW64\WindowsPowerShell\v1.0\powershell.exe'
if (Test-Path -LiteralPath $ps32) {
    $q = @"
`$conn = New-Object System.Data.Odbc.OdbcConnection("DSN=$DsnName;")
`$conn.Open()
`$cats = @('resistor','capacitor','inductor','diode','transistor','ic','connector','crystal_oscillator','switch','module','mechanical')
`$tot = 0
foreach (`$c in `$cats) {
  `$cmd = `$conn.CreateCommand()
  `$cmd.CommandText = "SELECT COUNT(*) FROM [`$c]"
  `$tot += [int]`$cmd.ExecuteScalar()
}
`$conn.Close()
Write-Output `$tot
"@
    $enc = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($q))
    $odbcOut = (& $ps32 -NoProfile -NonInteractive -EncodedCommand $enc 2>&1 | Out-String)
    $m = [regex]::Match($odbcOut, '(?m)^\s*(\d+)\s*$')
    $odbcTot = if ($m.Success) { [int]$m.Groups[1].Value } else { -1 }
    Report-Check '32-bit ODBC DSN' ($odbcTot -eq $csv.Count) "odbc=$odbcTot csv=$($csv.Count)"
}

# 7. dbstat <= 16.6 gate on released pad + psm
$dbstat = Join-Path $CadenceBin 'dbstat.exe'
if (-not $SkipDbstat -and (Test-Path -LiteralPath $dbstat)) {
    $files = @(
        Get-ChildItem -LiteralPath (Join-Path $LibraryRoot '06_released\pad') -Filter *.pad -File
        Get-ChildItem -LiteralPath (Join-Path $LibraryRoot '06_released\psm') -Filter *.psm -File
    )
    $paths = [string[]]($files | ForEach-Object { $_.FullName })
    $batchSize = 25
    $totalBatches = [Math]::Ceiling($paths.Count / $batchSize)
    $wd = [IO.Path]::GetTempPath()
    $pool = [RunspaceFactory]::CreateRunspacePool(1, 6)
    $pool.Open()
    $jobs = New-Object 'System.Collections.Generic.List[object]'
    $sb = {
        param($Exe, $ArgStr, $WorkDir)
        $psi = New-Object Diagnostics.ProcessStartInfo
        $psi.FileName = $Exe; $psi.Arguments = $ArgStr; $psi.WorkingDirectory = $WorkDir
        $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true
        $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true
        $p = New-Object Diagnostics.Process; $p.StartInfo = $psi; $null = $p.Start()
        $o = $p.StandardOutput.ReadToEndAsync(); $e = $p.StandardError.ReadToEndAsync()
        $p.WaitForExit(); $res = $o.Result + "`n" + $e.Result; $p.Dispose(); return $res
    }
    for ($b = 0; $b -lt $totalBatches; $b++) {
        $s = $b * $batchSize; $eIdx = [Math]::Min($s + $batchSize - 1, $paths.Count - 1)
        $argStr = ($paths[$s..$eIdx] | ForEach-Object { '"' + $_ + '"' }) -join ' '
        $ps = [PowerShell]::Create(); $ps.RunspacePool = $pool
        $null = $ps.AddScript($sb).AddArgument($dbstat).AddArgument($argStr).AddArgument($wd)
        $jobs.Add(@{ PS = $ps; H = $ps.BeginInvoke() })
    }
    $parsed = 0; $bad = 0
    foreach ($j in $jobs) {
        $combined = $j.PS.EndInvoke($j.H); $j.PS.Dispose()
        foreach ($line in ($combined -split '\r?\n')) {
            if ($line -match '^\s*(.+?\.(?:pad|psm))\s*:\s*(\d+)\.(\d+)\b') {
                $parsed++
                $maj = [int]$Matches[2]; $min = [int]$Matches[3]
                if ($maj -gt 16 -or ($maj -eq 16 -and $min -gt 6)) { $bad++ }
            } elseif ($line -match '(?i)error') {
                $bad++
            }
        }
    }
    $pool.Close(); $pool.Dispose()
    Report-Check 'dbstat <= 16.6 gate' ($parsed -eq $files.Count -and $bad -eq 0) "parsed=$parsed/$($files.Count) bad=$bad"
}

# 8. pcbenv & Capture.ini paths
if (Test-Path -LiteralPath $EnvFile) {
    $envMiss = 0
    foreach ($el in (Get-Content -LiteralPath $EnvFile | Where-Object { $_ -match '^set\s+(padpath|psmpath)\s*=' })) {
        foreach ($t in (($el -replace '^set\s+\w+\s*=\s*', '') -split '\s+' | Where-Object { $_ -match '^[a-zA-Z]:/' })) {
            if (-not (Test-Path -LiteralPath $t)) { $envMiss++ }
        }
    }
    Report-Check 'pcbenv/env paths' ($envMiss -eq 0) "missing=$envMiss"
}
if (Test-Path -LiteralPath $CaptureIni) {
    $capMiss = 0
    foreach ($cl in (Get-Content -LiteralPath $CaptureIni)) {
        if ($cl -match '^(Configuration File|Dir\d+|Library\d+)=(.+)$') {
            $v = $Matches[2].Trim()
            if ($v -match '^[a-zA-Z]:\\' -and -not (Test-Path -LiteralPath $v)) { $capMiss++ }
        }
    }
    Report-Check 'Capture.ini library paths' ($capMiss -eq 0) "missing=$capMiss"
}

if ($failed -gt 0) {
    throw "Library health check failed ($failed check(s))."
}
Write-Host "ALL HEALTH CHECKS PASSED." -ForegroundColor Green
