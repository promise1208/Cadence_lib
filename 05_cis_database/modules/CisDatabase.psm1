Set-StrictMode -Version 2.0

$script:CisFields = @(
    'Part Number',
    'Part Type',
    'Value',
    'Description',
    'Schematic Part',
    'Allegro PCB Footprint',
    'Reference Prefix',
    'Status'
)
$script:CisModulePath = Join-Path $PSScriptRoot 'CisDatabase.psm1'

function Get-CisProperty {
    param(
        [Parameter(Mandatory = $true)][object]$InputObject,
        [Parameter(Mandatory = $true)][string]$Name
    )

    $property = $InputObject.PSObject.Properties[$Name]
    if ($null -eq $property) {
        return ''
    }
    return [string]$property.Value
}

function Get-CisHash {
    param([Parameter(Mandatory = $true)][string]$Text)

    $sha256 = [Security.Cryptography.SHA256]::Create()
    try {
        $bytes = [Text.Encoding]::UTF8.GetBytes($Text)
        return ([BitConverter]::ToString($sha256.ComputeHash($bytes))).Replace('-', '')
    }
    finally {
        $sha256.Dispose()
    }
}

function Get-CisCategories {
    param([Parameter(Mandatory = $true)][hashtable]$Config)

    if (-not $Config.ContainsKey('Categories')) {
        throw 'CIS configuration is missing Categories.'
    }
    $categories = @($Config.Categories)
    if ($categories.Count -eq 0) {
        throw 'CIS configuration has no categories.'
    }

    $seen = New-Object 'System.Collections.Generic.HashSet[string]' (
        [System.StringComparer]::OrdinalIgnoreCase
    )
    foreach ($categoryValue in $categories) {
        $category = [string]$categoryValue
        if ($category -notmatch '^[a-z][a-z0-9_]*$') {
            throw "Invalid CIS category/table name '$category'."
        }
        if (-not $seen.Add($category)) {
            throw "Duplicate CIS category/table name '$category'."
        }
    }
    return $categories
}

function ConvertTo-CisParts {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true, Position = 0)]
        [AllowEmptyCollection()][object[]]$Parts,

        [Parameter(Mandatory = $true, Position = 1)]
        [hashtable]$Config
    )

    $categories = @(Get-CisCategories -Config $Config)
    $categorySet = New-Object 'System.Collections.Generic.HashSet[string]' (
        [System.StringComparer]::Ordinal
    )
    foreach ($category in $categories) {
        $null = $categorySet.Add([string]$category)
    }
    $partNumbers = New-Object 'System.Collections.Generic.HashSet[string]' (
        [System.StringComparer]::OrdinalIgnoreCase
    )
    $validated = New-Object 'System.Collections.Generic.List[object]'

    foreach ($part in @($Parts | Where-Object { $null -ne $_ })) {
        $rawStatus = (Get-CisProperty $part 'Status').Trim()
        if ([string]::Equals($rawStatus, 'Verified', [System.StringComparison]::OrdinalIgnoreCase)) {
            $status = 'Verified'
        }
        elseif ([string]::Equals($rawStatus, 'Pending', [System.StringComparison]::OrdinalIgnoreCase)) {
            $status = 'Pending'
        }
        else {
            continue
        }

        $category = (Get-CisProperty $part 'Category').Trim()
        if (-not $categorySet.Contains($category)) {
            throw "$status CIS part has invalid Category '$category'."
        }
        $schematicPart = (Get-CisProperty $part 'Schematic Part').Trim()
        if ([string]::IsNullOrWhiteSpace($schematicPart)) {
            throw "$status CIS part in '$category' has blank Schematic Part."
        }
        $footprint = (Get-CisProperty $part 'Allegro PCB Footprint').Trim()
        if ($status -eq 'Verified' -and [string]::IsNullOrWhiteSpace($footprint)) {
            throw "Verified CIS part in '$category' has blank Allegro PCB Footprint."
        }
        if (-not [string]::IsNullOrWhiteSpace($footprint) -and (
            $footprint.IndexOfAny([char[]]@('\', '/')) -ge 0 -or
            [IO.Path]::GetExtension($footprint) -ne ''
        )) {
            throw "Allegro PCB Footprint must contain a footprint name only: '$footprint'."
        }

        $partNumber = (Get-CisProperty $part 'Part Number').Trim()
        if ([string]::IsNullOrWhiteSpace($partNumber)) {
            $identity = $category + '|' + $schematicPart + '|' + $footprint
            $partNumber = 'LIB-' + (Get-CisHash $identity).Substring(0, 12)
        }
        if (-not $partNumbers.Add($partNumber)) {
            throw "Duplicate Part Number '$partNumber'."
        }

        $partType = (Get-CisProperty $part 'Part Type').Trim()
        if ([string]::IsNullOrWhiteSpace($partType)) {
            $partType = $category
        }
        $referencePrefix = (Get-CisProperty $part 'Reference Prefix').Trim()
        if ([string]::IsNullOrWhiteSpace($referencePrefix)) {
            throw "$status CIS part '$partNumber' has blank Reference Prefix."
        }

        $row = [pscustomobject][ordered]@{
            Category = $category
            'Part Number' = $partNumber
            'Part Type' = $partType
            Value = (Get-CisProperty $part 'Value').Trim()
            Description = (Get-CisProperty $part 'Description').Trim()
            'Schematic Part' = $schematicPart
            'Allegro PCB Footprint' = $footprint
            'Reference Prefix' = $referencePrefix
            Status = $status
        }
        foreach ($field in $script:CisFields) {
            $value = Get-CisProperty $row $field
            if ($value.Length -gt 255) {
                throw "CIS field '$field' exceeds 255 characters for '$partNumber'."
            }
        }
        $validated.Add($row)
    }

    return @($validated.ToArray())
}

function Add-CisXmlElement {
    param(
        [Parameter(Mandatory = $true)][System.Xml.XmlElement]$Parent,
        [Parameter(Mandatory = $true)][string]$Name,
        [AllowEmptyString()][string]$Value
    )

    $element = $Parent.OwnerDocument.CreateElement($Name)
    $element.InnerText = $Value
    $null = $Parent.AppendChild($element)
    return $element
}

function Add-CisFieldDefinition {
    param(
        [Parameter(Mandatory = $true)][System.Xml.XmlElement]$Table,
        [Parameter(Mandatory = $true)][int]$Index,
        [AllowEmptyString()][string]$FieldName,
        [Parameter(Mandatory = $true)][string]$DatabaseFieldName,
        [int]$Key = 0,
        [int]$Ignore = 0,
        [int]$Visibility = 0,
        [int]$PropertyType = 0
    )

    $field = $Table.OwnerDocument.CreateElement('DbFieldDef')
    $field.SetAttribute('indx', [string]$Index)
    $null = $Table.AppendChild($field)
    $values = [ordered]@{
        FieldName = $FieldName
        DBFieldName = $DatabaseFieldName
        ICAFieldName = if ($DatabaseFieldName -eq 'Value') { 'Value' } else { '' }
        DBFieldType = '12'
        DBFieldPrecision = '255'
        DBFieldLength = '510'
        DBFieldScale = '32484'
        DBFieldRadix = '32484'
        DBFieldNullable = '0'
        Browse = '0'
        Protected = '0'
        Key = [string]$Key
        Ignore = [string]$Ignore
        Visibility = [string]$Visibility
        PropertyType = [string]$PropertyType
        UpdatePartProp = '1'
    }
    foreach ($entry in $values.GetEnumerator()) {
        $null = Add-CisXmlElement -Parent $field -Name $entry.Key -Value $entry.Value
    }
}

function New-CisDbc {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true, Position = 0)]
        [AllowEmptyCollection()][object[]]$Parts,

        [Parameter(Mandatory = $true, Position = 1)][string]$Path,
        [Parameter(Mandatory = $true, Position = 2)][hashtable]$Config
    )

    $null = @(ConvertTo-CisParts -Parts $Parts -Config $Config)
    $categories = @(Get-CisCategories -Config $Config)
    if (-not $Config.ContainsKey('DsnName') -or
        [string]::IsNullOrWhiteSpace([string]$Config.DsnName)) {
        throw 'CIS configuration is missing DsnName.'
    }
    $revision = if ($Config.ContainsKey('MaxDatabaseRevision')) {
        [string]$Config.MaxDatabaseRevision
    }
    else {
        '16.6'
    }
    if ($revision -ne '16.6') {
        throw "DBC generation requires Cadence CIS version 16.6, not '$revision'."
    }

    $templatePath = Join-Path $PSScriptRoot '..\templates\cadence_parts.dbc.xml'
    [xml]$document = Get-Content -LiteralPath $templatePath -Raw
    $document.CFGManager.CISVersion.Value = 'CIS Version 16.6'
    $document.CFGManager.DSNName = [string]$Config.DsnName
    $document.CFGManager.LastModifiedTime = [string][DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
    $index = 0
    foreach ($category in $categories) {
        $table = $document.CreateElement('DbTableCfg')
        $table.SetAttribute('indx', [string]$index)
        $null = $document.CFGManager.AppendChild($table)
        $null = Add-CisXmlElement $table 'NewPartDB' '0'
        $null = Add-CisXmlElement $table 'TableName' ([string]$category)
        $null = Add-CisXmlElement $table 'TableUsed' '1'
        Add-CisFieldDefinition $table 0 'Part Number' 'Part Number' `
            -PropertyType 1
        Add-CisFieldDefinition $table 1 '' 'Part Type' -Ignore 1 `
            -PropertyType 2
        Add-CisFieldDefinition $table 2 'Value' 'Value' -Key 1
        Add-CisFieldDefinition $table 3 'Description' 'Description'
        Add-CisFieldDefinition $table 4 '' 'Schematic Part' -Ignore 1 `
            -PropertyType 3
        Add-CisFieldDefinition $table 5 'PCB Footprint' 'Allegro PCB Footprint' `
            -Visibility 2 -PropertyType 4
        Add-CisFieldDefinition $table 6 'Reference' 'Reference Prefix'
        Add-CisFieldDefinition $table 7 'Status' 'Status'
        $index++
    }

    $parent = Split-Path ([IO.Path]::GetFullPath($Path)) -Parent
    $null = New-Item -Path $parent -ItemType Directory -Force
    $settings = New-Object System.Xml.XmlWriterSettings
    $settings.Encoding = New-Object System.Text.UTF8Encoding($false)
    $settings.Indent = $true
    $settings.NewLineChars = "`r`n"
    $writer = [Xml.XmlWriter]::Create([IO.Path]::GetFullPath($Path), $settings)
    try {
        $document.Save($writer)
    }
    finally {
        $writer.Dispose()
    }
    return [pscustomobject][ordered]@{
        Path = [IO.Path]::GetFullPath($Path)
        Succeeded = $true
        TableCount = $categories.Count
    }
}

function Quote-CisSqlName {
    param([Parameter(Mandatory = $true)][string]$Name)
    return '[' + $Name.Replace(']', ']]') + ']'
}

function Close-CisComObject {
    param([object]$ComObject)
    if ($null -ne $ComObject -and [Runtime.InteropServices.Marshal]::IsComObject($ComObject)) {
        $null = [Runtime.InteropServices.Marshal]::FinalReleaseComObject($ComObject)
    }
}

function New-CisMdbInternal {
    param(
        [Parameter(Mandatory = $true)][object[]]$Parts,
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][hashtable]$Config
    )

    if ([Environment]::Is64BitProcess) {
        throw 'Jet 4.0 MDB creation must run in a 32-bit PowerShell process.'
    }
    $validated = @(ConvertTo-CisParts -Parts $Parts -Config $Config)
    $categories = @(Get-CisCategories -Config $Config)
    $targetPath = [IO.Path]::GetFullPath($Path)
    $parent = Split-Path $targetPath -Parent
    $null = New-Item -Path $parent -ItemType Directory -Force
    $nextPath = Join-Path $parent (
        [IO.Path]::GetFileNameWithoutExtension($targetPath) + '.next-' +
        [guid]::NewGuid().ToString('N') + '.mdb'
    )
    $backupPath = $targetPath + '.backup-' + [guid]::NewGuid().ToString('N')
    $catalog = $null
    $catalogConnection = $null
    $connection = $null

    try {
        $catalog = New-Object -ComObject ADOX.Catalog
        $null = $catalog.Create(
            'Provider=Microsoft.Jet.OLEDB.4.0;Data Source=' + $nextPath +
            ';Jet OLEDB:Engine Type=5;'
        )
        $catalogConnection = $catalog.ActiveConnection
        $catalogConnection.Close()
        Close-CisComObject $catalogConnection
        $catalogConnection = $null
        Close-CisComObject $catalog
        $catalog = $null

        $connection = New-Object -ComObject ADODB.Connection
        $connection.Open('Provider=Microsoft.Jet.OLEDB.4.0;Data Source=' + $nextPath + ';')
        foreach ($category in $categories) {
            $columns = @($script:CisFields | ForEach-Object {
                (Quote-CisSqlName $_) + ' TEXT(255) NOT NULL'
            })
            $constraintName = 'PK_' + $category
            $createSql = 'CREATE TABLE ' + (Quote-CisSqlName $category) + ' (' +
                ($columns -join ', ') + ', CONSTRAINT ' +
                (Quote-CisSqlName $constraintName) + ' PRIMARY KEY (' +
                (Quote-CisSqlName 'Part Number') + '))'
            $executeResult = $connection.Execute($createSql)
            Close-CisComObject $executeResult
        }

        foreach ($part in $validated) {
            $command = New-Object -ComObject ADODB.Command
            try {
                $command.ActiveConnection = $connection
                $fieldSql = @($script:CisFields | ForEach-Object {
                    Quote-CisSqlName $_
                }) -join ', '
                $placeholders = (@($script:CisFields | ForEach-Object { '?' }) -join ', ')
                $command.CommandText = 'INSERT INTO ' +
                    (Quote-CisSqlName $part.Category) + ' (' + $fieldSql +
                    ') VALUES (' + $placeholders + ')'
                $parameterIndex = 0
                foreach ($field in $script:CisFields) {
                    $value = Get-CisProperty $part $field
                    $parameter = $command.CreateParameter(
                        'p' + $parameterIndex,
                        202,
                        1,
                        255,
                        $value
                    )
                    $command.Parameters.Append($parameter)
                    Close-CisComObject $parameter
                    $parameterIndex++
                }
                $executeResult = $command.Execute()
                Close-CisComObject $executeResult
            }
            finally {
                Close-CisComObject $command
            }
        }
        $connection.Close()
        Close-CisComObject $connection
        $connection = $null
        [GC]::Collect()
        [GC]::WaitForPendingFinalizers()

        if (Test-Path -LiteralPath $targetPath -PathType Leaf) {
            [IO.File]::Replace($nextPath, $targetPath, $backupPath, $true)
            Remove-Item -LiteralPath $backupPath -Force
        }
        else {
            Move-Item -LiteralPath $nextPath -Destination $targetPath
        }
    }
    finally {
        if ($null -ne $catalogConnection) {
            try { $catalogConnection.Close() } catch { }
            Close-CisComObject $catalogConnection
        }
        if ($null -ne $connection) {
            try { $connection.Close() } catch { }
            Close-CisComObject $connection
        }
        Close-CisComObject $catalog
        if (Test-Path -LiteralPath $nextPath -PathType Leaf) {
            Remove-Item -LiteralPath $nextPath -Force
        }
        if ((Test-Path -LiteralPath $backupPath -PathType Leaf) -and
            -not (Test-Path -LiteralPath $targetPath -PathType Leaf)) {
            Move-Item -LiteralPath $backupPath -Destination $targetPath
        }
    }

    return [pscustomobject][ordered]@{
        Path = $targetPath
        Succeeded = $true
        TableCount = $categories.Count
        RecordCount = $validated.Count
    }
}

function ConvertTo-CisSingleQuotedString {
    param([Parameter(Mandatory = $true)][string]$Value)
    return "'" + $Value.Replace("'", "''") + "'"
}

function Invoke-Cis32BitPowerShell {
    param([Parameter(Mandatory = $true)][string]$Command)

    $powerShellPath = Join-Path $env:WINDIR `
        'SysWOW64\WindowsPowerShell\v1.0\powershell.exe'
    if (-not (Test-Path -LiteralPath $powerShellPath -PathType Leaf)) {
        throw "32-bit Windows PowerShell was not found at '$powerShellPath'."
    }
    $encodedCommand = [Convert]::ToBase64String(
        [Text.Encoding]::Unicode.GetBytes($Command)
    )
    $startInfo = New-Object Diagnostics.ProcessStartInfo
    $startInfo.FileName = $powerShellPath
    $startInfo.Arguments = '-NoProfile -NonInteractive -EncodedCommand ' + $encodedCommand
    $startInfo.UseShellExecute = $false
    $startInfo.CreateNoWindow = $true
    $startInfo.RedirectStandardOutput = $true
    $startInfo.RedirectStandardError = $true
    $process = New-Object Diagnostics.Process
    $process.StartInfo = $startInfo
    try {
        if (-not $process.Start()) {
            throw 'Failed to start 32-bit Windows PowerShell.'
        }
        $stdoutTask = $process.StandardOutput.ReadToEndAsync()
        $stderrTask = $process.StandardError.ReadToEndAsync()
        $process.WaitForExit()
        $stdout = $stdoutTask.Result
        $stderr = $stderrTask.Result
        $exitCode = $process.ExitCode
    }
    finally {
        $process.Dispose()
    }
    if ($exitCode -ne 0) {
        throw "32-bit PowerShell failed with exit code $exitCode. $stderr $stdout"
    }
}

function New-CisTransferDirectory {
    $path = Join-Path ([IO.Path]::GetTempPath()) (
        'cadence-cis-' + [guid]::NewGuid().ToString('N')
    )
    return (New-Item -Path $path -ItemType Directory).FullName
}

function Remove-CisTransferDirectory {
    param([Parameter(Mandatory = $true)][string]$Path)

    if (-not (Test-Path -LiteralPath $Path -PathType Container)) {
        return
    }
    $item = Get-Item -LiteralPath $Path -Force
    $expectedParent = [IO.Path]::GetTempPath().TrimEnd('\')
    $safe = [string]::Equals(
        $item.Parent.FullName.TrimEnd('\'),
        $expectedParent,
        [System.StringComparison]::OrdinalIgnoreCase
    ) -and $item.Name.StartsWith('cadence-cis-', [System.StringComparison]::Ordinal)
    if (-not $safe) {
        throw "Refusing to remove unvalidated CIS transfer directory '$Path'."
    }
    Remove-Item -LiteralPath $item.FullName -Recurse -Force
}

function New-CisMdb {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true, Position = 0)]
        [AllowEmptyCollection()][object[]]$Parts,

        [Parameter(Mandatory = $true, Position = 1)][string]$Path,
        [Parameter(Mandatory = $true, Position = 2)][hashtable]$Config,
        [switch]$Internal32Bit
    )

    $validated = @(ConvertTo-CisParts -Parts $Parts -Config $Config)
    if ($Internal32Bit -or -not [Environment]::Is64BitProcess) {
        return New-CisMdbInternal -Parts $validated -Path $Path -Config $Config
    }

    $transferDirectory = New-CisTransferDirectory
    try {
        $partsPath = Join-Path $transferDirectory 'parts.clixml'
        $configPath = Join-Path $transferDirectory 'config.clixml'
        $validated | Export-Clixml -LiteralPath $partsPath
        $Config | Export-Clixml -LiteralPath $configPath
        $command = @(
            '$ErrorActionPreference = ''Stop'''
            'Import-Module ' + (ConvertTo-CisSingleQuotedString $script:CisModulePath) + ' -Force'
            '$parts = @(Import-Clixml ' + (ConvertTo-CisSingleQuotedString $partsPath) + ')'
            '$config = Import-Clixml ' + (ConvertTo-CisSingleQuotedString $configPath)
            'New-CisMdb -Parts $parts -Path ' +
                (ConvertTo-CisSingleQuotedString ([IO.Path]::GetFullPath($Path))) +
                ' -Config $config -Internal32Bit | Out-Null'
        ) -join '; '
        Invoke-Cis32BitPowerShell -Command $command
    }
    finally {
        Remove-CisTransferDirectory -Path $transferDirectory
    }

    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw "32-bit Jet process did not create '$Path'."
    }
    return [pscustomobject][ordered]@{
        Path = [IO.Path]::GetFullPath($Path)
        Succeeded = $true
        TableCount = @(Get-CisCategories -Config $Config).Count
        RecordCount = $validated.Count
    }
}

function Get-CisMdbTableCountsInternal {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string[]]$Tables
    )

    if ([Environment]::Is64BitProcess) {
        throw 'Jet 4.0 MDB queries must run in a 32-bit PowerShell process.'
    }
    $connection = New-Object -ComObject ADODB.Connection
    $counts = @{}
    try {
        $connection.Open(
            'Provider=Microsoft.Jet.OLEDB.4.0;Data Source=' +
            [IO.Path]::GetFullPath($Path) + ';Mode=Read;'
        )
        foreach ($table in $Tables) {
            if ($table -notmatch '^[a-z][a-z0-9_]*$') {
                throw "Invalid CIS table name '$table'."
            }
            $recordset = $connection.Execute(
                'SELECT COUNT(*) AS RecordCount FROM ' + (Quote-CisSqlName $table)
            )
            try {
                $counts[$table] = [int]$recordset.Fields.Item('RecordCount').Value
            }
            finally {
                $recordset.Close()
                Close-CisComObject $recordset
            }
        }
        $connection.Close()
    }
    finally {
        try { $connection.Close() } catch { }
        Close-CisComObject $connection
    }
    return $counts
}

function Get-CisMdbTableCounts {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true, Position = 0)][string]$Path,
        [Parameter(Mandatory = $true, Position = 1)][string[]]$Tables,
        [switch]$Internal32Bit,
        [string]$OutputPath
    )

    if ($Internal32Bit -or -not [Environment]::Is64BitProcess) {
        $counts = Get-CisMdbTableCountsInternal -Path $Path -Tables $Tables
        if (-not [string]::IsNullOrWhiteSpace($OutputPath)) {
            $counts | Export-Clixml -LiteralPath $OutputPath
        }
        return $counts
    }

    $transferDirectory = New-CisTransferDirectory
    try {
        $tablesPath = Join-Path $transferDirectory 'tables.clixml'
        $resultPath = Join-Path $transferDirectory 'counts.clixml'
        $Tables | Export-Clixml -LiteralPath $tablesPath
        $command = @(
            '$ErrorActionPreference = ''Stop'''
            'Import-Module ' + (ConvertTo-CisSingleQuotedString $script:CisModulePath) + ' -Force'
            '$tables = @(Import-Clixml ' + (ConvertTo-CisSingleQuotedString $tablesPath) + ')'
            'Get-CisMdbTableCounts -Path ' +
                (ConvertTo-CisSingleQuotedString ([IO.Path]::GetFullPath($Path))) +
                ' -Tables $tables -Internal32Bit -OutputPath ' +
                (ConvertTo-CisSingleQuotedString $resultPath) + ' | Out-Null'
        ) -join '; '
        Invoke-Cis32BitPowerShell -Command $command
        return Import-Clixml -LiteralPath $resultPath
    }
    finally {
        Remove-CisTransferDirectory -Path $transferDirectory
    }
}

function Get-CisDsnRegistrySnapshot {
    param([Parameter(Mandatory = $true)][string]$Name)

    $baseKey = [Microsoft.Win32.RegistryKey]::OpenBaseKey(
        [Microsoft.Win32.RegistryHive]::CurrentUser,
        [Microsoft.Win32.RegistryView]::Registry32
    )
    $dsnKey = $null
    $dataSourcesKey = $null
    try {
        $dsnKey = $baseKey.OpenSubKey("Software\ODBC\ODBC.INI\$Name")
        $values = if ($null -eq $dsnKey) {
            @()
        }
        else {
            @($dsnKey.GetValueNames() | Sort-Object | ForEach-Object {
                $valueName = [string]$_
                [pscustomobject][ordered]@{
                    Name = $valueName
                    Kind = [string]$dsnKey.GetValueKind($valueName)
                    Value = $dsnKey.GetValue(
                        $valueName,
                        $null,
                        [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames
                    )
                }
            })
        }

        $dataSourcesKey = $baseKey.OpenSubKey(
            'Software\ODBC\ODBC.INI\ODBC Data Sources'
        )
        $mappingExists = $false
        $mappingName = ''
        $mappingKind = ''
        $mappingValue = $null
        if ($null -ne $dataSourcesKey) {
            foreach ($valueName in @($dataSourcesKey.GetValueNames())) {
                if ([string]::Equals(
                    [string]$valueName,
                    $Name,
                    [System.StringComparison]::OrdinalIgnoreCase
                )) {
                    $mappingExists = $true
                    $mappingName = [string]$valueName
                    $mappingKind = [string]$dataSourcesKey.GetValueKind($valueName)
                    $mappingValue = $dataSourcesKey.GetValue(
                        $valueName,
                        $null,
                        [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames
                    )
                    break
                }
            }
        }

        return [pscustomobject][ordered]@{
            KeyExists = ($null -ne $dsnKey)
            Values = @($values)
            MappingExists = $mappingExists
            MappingName = $mappingName
            MappingKind = $mappingKind
            MappingValue = $mappingValue
        }
    }
    finally {
        if ($null -ne $dsnKey) {
            $dsnKey.Dispose()
        }
        if ($null -ne $dataSourcesKey) {
            $dataSourcesKey.Dispose()
        }
        $baseKey.Dispose()
    }
}

function ConvertTo-CisRegistryValue {
    param(
        [Parameter(Mandatory = $true)][object]$Value,
        [Parameter(Mandatory = $true)][string]$Kind
    )

    switch ($Kind) {
        'Binary' { return ,([byte[]]@($Value)) }
        'None' { return ,([byte[]]@($Value)) }
        'DWord' { return [int]$Value }
        'QWord' { return [long]$Value }
        'MultiString' { return ,([string[]]@($Value)) }
        default { return [string]$Value }
    }
}

function Assert-CisRegistrySnapshotSupported {
    param(
        [Parameter(Mandatory = $true)][string]$Name,
        [Parameter(Mandatory = $true)][object]$Snapshot
    )

    $supportedKinds = @(
        'String', 'ExpandString', 'Binary', 'DWord',
        'MultiString', 'QWord', 'None'
    )
    foreach ($row in @($Snapshot.Values)) {
        if ([string]$row.Kind -notin $supportedKinds) {
            throw "ODBC DSN '$Name' has unsupported registry value kind '$($row.Kind)'; replacement was not started."
        }
    }
    if ([bool]$Snapshot.MappingExists -and
        [string]$Snapshot.MappingKind -notin $supportedKinds) {
        throw "ODBC DSN '$Name' has unsupported data-source mapping kind '$($Snapshot.MappingKind)'; replacement was not started."
    }
}

function ConvertTo-CisRegistryComparableValue {
    param(
        [object]$Value,
        [Parameter(Mandatory = $true)][string]$Kind
    )

    switch ($Kind) {
        'Binary' { return [Convert]::ToBase64String([byte[]]@($Value)) }
        'None' { return [Convert]::ToBase64String([byte[]]@($Value)) }
        'MultiString' {
            return (@([string[]]@($Value) | ForEach-Object {
                [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($_))
            }) -join ',')
        }
        default { return [string]$Value }
    }
}

function Remove-CisDsnRegistryState {
    param([Parameter(Mandatory = $true)][string]$Name)

    $baseKey = [Microsoft.Win32.RegistryKey]::OpenBaseKey(
        [Microsoft.Win32.RegistryHive]::CurrentUser,
        [Microsoft.Win32.RegistryView]::Registry32
    )
    $odbcIniKey = $null
    $dataSourcesKey = $null
    try {
        $odbcIniKey = $baseKey.OpenSubKey('Software\ODBC\ODBC.INI', $true)
        if ($null -ne $odbcIniKey) {
            $odbcIniKey.DeleteSubKeyTree($Name, $false)
        }
        $dataSourcesKey = $baseKey.OpenSubKey(
            'Software\ODBC\ODBC.INI\ODBC Data Sources',
            $true
        )
        if ($null -ne $dataSourcesKey) {
            $dataSourcesKey.DeleteValue($Name, $false)
        }
    }
    finally {
        if ($null -ne $odbcIniKey) {
            $odbcIniKey.Dispose()
        }
        if ($null -ne $dataSourcesKey) {
            $dataSourcesKey.Dispose()
        }
        $baseKey.Dispose()
    }
}

function Restore-CisDsnRegistrySnapshot {
    param(
        [Parameter(Mandatory = $true)][string]$Name,
        [Parameter(Mandatory = $true)][object]$Snapshot
    )

    Remove-CisDsnRegistryState -Name $Name
    $baseKey = [Microsoft.Win32.RegistryKey]::OpenBaseKey(
        [Microsoft.Win32.RegistryHive]::CurrentUser,
        [Microsoft.Win32.RegistryView]::Registry32
    )
    $dsnKey = $null
    $dataSourcesKey = $null
    try {
        if ([bool]$Snapshot.KeyExists) {
            $dsnKey = $baseKey.CreateSubKey("Software\ODBC\ODBC.INI\$Name")
            foreach ($row in @($Snapshot.Values)) {
                $kind = [Microsoft.Win32.RegistryValueKind][Enum]::Parse(
                    [Microsoft.Win32.RegistryValueKind],
                    [string]$row.Kind
                )
                $value = ConvertTo-CisRegistryValue -Value $row.Value `
                    -Kind ([string]$row.Kind)
                $dsnKey.SetValue([string]$row.Name, $value, $kind)
            }
        }
        if ([bool]$Snapshot.MappingExists) {
            $dataSourcesKey = $baseKey.CreateSubKey(
                'Software\ODBC\ODBC.INI\ODBC Data Sources'
            )
            $mappingKind = [Microsoft.Win32.RegistryValueKind][Enum]::Parse(
                [Microsoft.Win32.RegistryValueKind],
                [string]$Snapshot.MappingKind
            )
            $mappingValue = ConvertTo-CisRegistryValue `
                -Value $Snapshot.MappingValue -Kind ([string]$Snapshot.MappingKind)
            $dataSourcesKey.SetValue(
                [string]$Snapshot.MappingName,
                $mappingValue,
                $mappingKind
            )
        }
    }
    finally {
        if ($null -ne $dsnKey) {
            $dsnKey.Dispose()
        }
        if ($null -ne $dataSourcesKey) {
            $dataSourcesKey.Dispose()
        }
        $baseKey.Dispose()
    }
}

function Assert-CisDsnRegistrySnapshot {
    param(
        [Parameter(Mandatory = $true)][string]$Name,
        [Parameter(Mandatory = $true)][object]$Expected
    )

    $actual = Get-CisDsnRegistrySnapshot -Name $Name
    if ([bool]$actual.KeyExists -ne [bool]$Expected.KeyExists -or
        [bool]$actual.MappingExists -ne [bool]$Expected.MappingExists) {
        throw "ODBC DSN '$Name' registry presence was not restored."
    }
    if ([bool]$Expected.MappingExists) {
        $actualMapping = ConvertTo-CisRegistryComparableValue `
            -Value $actual.MappingValue -Kind ([string]$actual.MappingKind)
        $expectedMapping = ConvertTo-CisRegistryComparableValue `
            -Value $Expected.MappingValue -Kind ([string]$Expected.MappingKind)
        if (-not [string]::Equals(
            [string]$actual.MappingName,
            [string]$Expected.MappingName,
            [System.StringComparison]::Ordinal
        ) -or -not [string]::Equals(
            [string]$actual.MappingKind,
            [string]$Expected.MappingKind,
            [System.StringComparison]::Ordinal
        ) -or -not [string]::Equals(
            $actualMapping,
            $expectedMapping,
            [System.StringComparison]::Ordinal
        )) {
            throw "ODBC DSN '$Name' data-source mapping was not restored exactly."
        }
    }

    $expectedValues = @($Expected.Values)
    $actualValues = @($actual.Values)
    if ($actualValues.Count -ne $expectedValues.Count) {
        throw "ODBC DSN '$Name' registry value count was not restored exactly."
    }
    for ($index = 0; $index -lt $expectedValues.Count; $index++) {
        $expectedRow = $expectedValues[$index]
        $actualRow = $actualValues[$index]
        $actualValue = ConvertTo-CisRegistryComparableValue `
            -Value $actualRow.Value -Kind ([string]$actualRow.Kind)
        $expectedValue = ConvertTo-CisRegistryComparableValue `
            -Value $expectedRow.Value -Kind ([string]$expectedRow.Kind)
        if (-not [string]::Equals(
            [string]$actualRow.Name,
            [string]$expectedRow.Name,
            [System.StringComparison]::Ordinal
        ) -or -not [string]::Equals(
            [string]$actualRow.Kind,
            [string]$expectedRow.Kind,
            [System.StringComparison]::Ordinal
        ) -or -not [string]::Equals(
            $actualValue,
            $expectedValue,
            [System.StringComparison]::Ordinal
        )) {
            throw "ODBC DSN '$Name' registry values were not restored exactly."
        }
    }
}

function Assert-CisOdbcContent {
    param(
        [Parameter(Mandatory = $true)][string]$DsnName,
        [Parameter(Mandatory = $true)][System.Collections.IDictionary]
        $ExpectedTableCounts,
        [Parameter(Mandatory = $true)][System.Collections.IDictionary]
        $ExpectedTableColumns
    )

    $tables = @($ExpectedTableCounts.Keys | ForEach-Object { [string]$_ } |
        Sort-Object)
    if ($tables.Count -eq 0) {
        throw 'ODBC validation requires at least one expected table.'
    }
    foreach ($table in $tables) {
        if (-not $ExpectedTableColumns.Contains($table)) {
            throw "ODBC validation has no expected columns for table '$table'."
        }
    }

    $counts = Get-CisOdbcTableCounts -DsnName $DsnName -Tables $tables
    foreach ($table in $tables) {
        if (-not $counts.Contains($table)) {
            throw "ODBC count query returned no result for table '$table'."
        }
        $actualCount = [int]$counts[$table]
        $expectedCount = [int]$ExpectedTableCounts[$table]
        if ($actualCount -ne $expectedCount) {
            throw "ODBC row count mismatch for table '$table': expected $expectedCount, found $actualCount."
        }
    }

    $columns = Get-CisOdbcTableColumns -DsnName $DsnName -Tables $tables
    foreach ($table in $tables) {
        if (-not $columns.Contains($table)) {
            throw "ODBC schema query returned no result for table '$table'."
        }
        $actualColumns = @($columns[$table] | ForEach-Object { [string]$_ })
        $expectedColumns = @($ExpectedTableColumns[$table] |
            ForEach-Object { [string]$_ })
        if (-not [string]::Equals(
            ($actualColumns -join [char]31),
            ($expectedColumns -join [char]31),
            [System.StringComparison]::Ordinal
        )) {
            throw "ODBC column schema mismatch for table '$table'."
        }
    }

    return [pscustomobject][ordered]@{
        Tables = $tables
        Counts = $counts
        Columns = $columns
    }
}

function Register-CisDsn {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$Name,
        [Parameter(Mandatory = $true)][string]$Path,
        [string]$BackupDirectory,
        [Parameter(Mandatory = $true)][System.Collections.IDictionary]
        $ExpectedTableCounts,
        [Parameter(Mandatory = $true)][System.Collections.IDictionary]
        $ExpectedTableColumns
    )

    if ($Name -notmatch '^[A-Za-z][A-Za-z0-9_-]*$') {
        throw "Invalid ODBC DSN name '$Name'."
    }
    $resolvedPath = (Get-Item -LiteralPath $Path -ErrorAction Stop).FullName
    $driverName = 'Microsoft Access Driver (*.mdb)'
    $driver = @(Get-OdbcDriver -Name $driverName -Platform '32-bit' `
        -ErrorAction Stop)
    if ($driver.Count -ne 1) {
        throw "Expected one 32-bit '$driverName' driver, found $($driver.Count)."
    }

    $existingSnapshot = Get-CisDsnRegistrySnapshot -Name $Name
    $hadExisting = [bool]$existingSnapshot.KeyExists -or
        [bool]$existingSnapshot.MappingExists
    $backupPath = ''
    if ($hadExisting) {
        Assert-CisRegistrySnapshotSupported -Name $Name `
            -Snapshot $existingSnapshot
        if ([string]::IsNullOrWhiteSpace($BackupDirectory)) {
            throw "BackupDirectory is required before replacing existing DSN '$Name'."
        }
        $backupRoot = (New-Item -Path $BackupDirectory -ItemType Directory -Force).FullName
        $backupPath = Join-Path $backupRoot (
            'dsn-' + $Name + '-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' +
            [guid]::NewGuid().ToString('N').Substring(0, 8) + '.clixml'
        )
        [pscustomobject][ordered]@{
            Registry = $existingSnapshot
        } | Export-Clixml -LiteralPath $backupPath
    }

    $validation = $null
    try {
        if ($hadExisting) {
            Remove-OdbcDsn -Name $Name -DsnType User -Platform '32-bit' `
                -ErrorAction SilentlyContinue
            Remove-CisDsnRegistryState -Name $Name
        }
        Add-OdbcDsn -Name $Name -DsnType User -Platform '32-bit' `
            -DriverName $driverName -SetPropertyValue @("DBQ=$resolvedPath") `
            -ErrorAction Stop
        $registered = @(Get-OdbcDsn -Name $Name -DsnType User -Platform '32-bit' `
            -ErrorAction Stop)
        if ($registered.Count -ne 1) {
            throw "ODBC DSN '$Name' was not registered exactly once."
        }
        $registeredDbq = [string]$registered[0].Attribute['DBQ']
        if (-not [string]::Equals(
            [IO.Path]::GetFullPath($registeredDbq),
            $resolvedPath,
            [System.StringComparison]::OrdinalIgnoreCase
        )) {
            throw "ODBC DSN '$Name' DBQ does not match '$resolvedPath'."
        }
        $validation = Assert-CisOdbcContent -DsnName $Name `
            -ExpectedTableCounts $ExpectedTableCounts `
            -ExpectedTableColumns $ExpectedTableColumns
    }
    catch {
        $registrationError = $_
        try {
            Remove-OdbcDsn -Name $Name -DsnType User -Platform '32-bit' `
                -ErrorAction SilentlyContinue
            if ($hadExisting) {
                $backup = Import-Clixml -LiteralPath $backupPath
                Restore-CisDsnRegistrySnapshot -Name $Name `
                    -Snapshot $backup.Registry
                Assert-CisDsnRegistrySnapshot -Name $Name `
                    -Expected $backup.Registry
            }
            else {
                Remove-CisDsnRegistryState -Name $Name
                $emptySnapshot = [pscustomobject]@{
                    KeyExists = $false
                    Values = @()
                    MappingExists = $false
                    MappingName = ''
                    MappingKind = ''
                    MappingValue = $null
                }
                Assert-CisDsnRegistrySnapshot -Name $Name `
                    -Expected $emptySnapshot
            }
        }
        catch {
            throw "ODBC DSN '$Name' registration failed and rollback failed: $($_.Exception.Message) Original error: $($registrationError.Exception.Message)"
        }
        throw $registrationError
    }

    return [pscustomobject][ordered]@{
        Name = $Name
        Path = $resolvedPath
        Platform = '32-bit'
        DriverName = $driverName
        Registered = $true
        OdbcVerified = $true
        VerifiedTableCount = @($validation.Tables).Count
        BackupPath = $backupPath
    }
}

function Get-CisOdbcTableCountsInternal {
    param(
        [Parameter(Mandatory = $true)][string]$DsnName,
        [Parameter(Mandatory = $true)][string[]]$Tables
    )

    if ([Environment]::Is64BitProcess) {
        throw '32-bit ODBC queries must run in a 32-bit PowerShell process.'
    }
    if ($DsnName -notmatch '^[A-Za-z][A-Za-z0-9_-]*$') {
        throw "Invalid ODBC DSN name '$DsnName'."
    }
    $connection = New-Object Data.Odbc.OdbcConnection("DSN=$DsnName;")
    $counts = @{}
    try {
        $connection.Open()
        foreach ($table in $Tables) {
            if ($table -notmatch '^[a-z][a-z0-9_]*$') {
                throw "Invalid CIS table name '$table'."
            }
            $command = $connection.CreateCommand()
            try {
                $command.CommandText = 'SELECT COUNT(*) FROM ' +
                    (Quote-CisSqlName $table)
                $counts[$table] = [int]$command.ExecuteScalar()
            }
            finally {
                $command.Dispose()
            }
        }
    }
    finally {
        $connection.Dispose()
    }
    return $counts
}

function Get-CisOdbcTableCounts {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true, Position = 0)][string]$DsnName,
        [Parameter(Mandatory = $true, Position = 1)][string[]]$Tables,
        [switch]$Internal32Bit,
        [string]$OutputPath
    )

    if ($Internal32Bit -or -not [Environment]::Is64BitProcess) {
        $counts = Get-CisOdbcTableCountsInternal -DsnName $DsnName -Tables $Tables
        if (-not [string]::IsNullOrWhiteSpace($OutputPath)) {
            $counts | Export-Clixml -LiteralPath $OutputPath
        }
        return $counts
    }

    $transferDirectory = New-CisTransferDirectory
    try {
        $tablesPath = Join-Path $transferDirectory 'tables.clixml'
        $resultPath = Join-Path $transferDirectory 'odbc-counts.clixml'
        $Tables | Export-Clixml -LiteralPath $tablesPath
        $command = @(
            '$ErrorActionPreference = ''Stop'''
            'Import-Module ' + (ConvertTo-CisSingleQuotedString $script:CisModulePath) + ' -Force'
            '$tables = @(Import-Clixml ' + (ConvertTo-CisSingleQuotedString $tablesPath) + ')'
            'Get-CisOdbcTableCounts -DsnName ' +
                (ConvertTo-CisSingleQuotedString $DsnName) +
                ' -Tables $tables -Internal32Bit -OutputPath ' +
                (ConvertTo-CisSingleQuotedString $resultPath) + ' | Out-Null'
        ) -join '; '
        Invoke-Cis32BitPowerShell -Command $command
        return Import-Clixml -LiteralPath $resultPath
    }
    finally {
        Remove-CisTransferDirectory -Path $transferDirectory
    }
}

function Get-CisOdbcTableColumnsInternal {
    param(
        [Parameter(Mandatory = $true)][string]$DsnName,
        [Parameter(Mandatory = $true)][string[]]$Tables
    )

    if ([Environment]::Is64BitProcess) {
        throw '32-bit ODBC schema queries must run in a 32-bit PowerShell process.'
    }
    if ($DsnName -notmatch '^[A-Za-z][A-Za-z0-9_-]*$') {
        throw "Invalid ODBC DSN name '$DsnName'."
    }
    $connection = New-Object Data.Odbc.OdbcConnection("DSN=$DsnName;")
    $columns = @{}
    try {
        $connection.Open()
        foreach ($table in $Tables) {
            if ($table -notmatch '^[a-z][a-z0-9_]*$') {
                throw "Invalid CIS table name '$table'."
            }
            $command = $connection.CreateCommand()
            $reader = $null
            try {
                $command.CommandText = 'SELECT * FROM ' +
                    (Quote-CisSqlName $table) + ' WHERE 1 = 0'
                $reader = $command.ExecuteReader()
                $fieldNames = New-Object 'System.Collections.Generic.List[string]'
                for ($index = 0; $index -lt $reader.FieldCount; $index++) {
                    $fieldNames.Add($reader.GetName($index))
                }
                $columns[$table] = [string[]]$fieldNames.ToArray()
            }
            finally {
                if ($null -ne $reader) {
                    $reader.Dispose()
                }
                $command.Dispose()
            }
        }
    }
    finally {
        $connection.Dispose()
    }
    return $columns
}

function Get-CisOdbcTableColumns {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true, Position = 0)][string]$DsnName,
        [Parameter(Mandatory = $true, Position = 1)][string[]]$Tables,
        [switch]$Internal32Bit,
        [string]$OutputPath
    )

    if ($Internal32Bit -or -not [Environment]::Is64BitProcess) {
        $columns = Get-CisOdbcTableColumnsInternal -DsnName $DsnName `
            -Tables $Tables
        if (-not [string]::IsNullOrWhiteSpace($OutputPath)) {
            $columns | Export-Clixml -LiteralPath $OutputPath
        }
        return $columns
    }

    $transferDirectory = New-CisTransferDirectory
    try {
        $tablesPath = Join-Path $transferDirectory 'tables.clixml'
        $resultPath = Join-Path $transferDirectory 'odbc-columns.clixml'
        $Tables | Export-Clixml -LiteralPath $tablesPath
        $command = @(
            '$ErrorActionPreference = ''Stop'''
            'Import-Module ' + (ConvertTo-CisSingleQuotedString $script:CisModulePath) + ' -Force'
            '$tables = @(Import-Clixml ' + (ConvertTo-CisSingleQuotedString $tablesPath) + ')'
            'Get-CisOdbcTableColumns -DsnName ' +
                (ConvertTo-CisSingleQuotedString $DsnName) +
                ' -Tables $tables -Internal32Bit -OutputPath ' +
                (ConvertTo-CisSingleQuotedString $resultPath) + ' | Out-Null'
        ) -join '; '
        Invoke-Cis32BitPowerShell -Command $command
        return Import-Clixml -LiteralPath $resultPath
    }
    finally {
        Remove-CisTransferDirectory -Path $transferDirectory
    }
}

Export-ModuleMember -Function @(
    'ConvertTo-CisParts',
    'New-CisDbc',
    'New-CisMdb',
    'Get-CisMdbTableCounts',
    'Register-CisDsn',
    'Get-CisOdbcTableCounts',
    'Get-CisOdbcTableColumns'
)
