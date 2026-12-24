if {$argc != 3} {
    puts stderr "usage: enumerate_olb.tcl INPUT.OLB OUTPUT.CSV ORDB_DLL_TCL"
    exit 2
}

set inputPath [file normalize [lindex $argv 0]]
set outputPath [file normalize [lindex $argv 1]]
set databaseDll [file normalize [lindex $argv 2]]
load $databaseDll DboTclWriteBasic

proc csv_field {value} {
    set value [string map [list "\r" " " "\n" " " "\"" "\"\""] $value]
    return "\"$value\""
}

proc read_prop {part propName} {
    set name [DboTclHelper_sMakeCString $propName]
    set value [DboTclHelper_sMakeCString]
    set status [$part GetEffectivePropStringValue $name $value]
    if {[$status Failed]} {
        return ""
    }
    return [DboTclHelper_sGetConstCharPtr $value]
}

set session ""
set library NULL
set partsIter ""
set outputFile ""
set partCount 0

set resultCode [catch {
    set session [DboTclHelper_sCreateSession]
    set status [DboState]
    set inputCString [DboTclHelper_sMakeCString $inputPath]
    set library [$session GetLib $inputCString $status]
    if {$library == "NULL" || [$status Failed]} {
        error "Cadence GetLib failed for $inputPath"
    }

    set outputFile [open $outputPath w]
    fconfigure $outputFile -translation crlf -encoding utf-8
    puts $outputFile "PartName,ViewName,PCB_Footprint,Value,Part_Reference,PinCount"

    set partsIter [$library NewPartsIter $status]
    set part [$partsIter Next $status]
    while {$part != "NULL"} {
        set nameCString [DboTclHelper_sMakeCString]
        $part GetName $nameCString
        set viewName [DboTclHelper_sGetConstCharPtr $nameCString]
        set partName $viewName

        set libraryPart [DboBaseObjectToDboLibObject $part]
        set libraryPart [DboLibObjectToDboGraphicObject $libraryPart]
        set libraryPart [DboGraphicObjectToDboSymbol $libraryPart]
        set libraryPart [DboSymbolToDboLibPart $libraryPart]
        set package [$libraryPart GetPackagePtr]
        if {$package != "NULL"} {
            set packageNameCString [DboTclHelper_sMakeCString]
            $package GetName $packageNameCString
            set partName [DboTclHelper_sGetConstCharPtr $packageNameCString]
        }
        set pinCount [DboLibPart_sGetPinCount $libraryPart $status]

        puts $outputFile [join [list \
            [csv_field $partName] \
            [csv_field $viewName] \
            [csv_field [read_prop $part "PCB Footprint"]] \
            [csv_field [read_prop $part "Value"]] \
            [csv_field [read_prop $part "Part Reference"]] \
            [csv_field $pinCount]] ","]
        incr partCount
        set part [$partsIter Next $status]
    }
} resultText]

if {$outputFile != ""} {
    catch {close $outputFile}
}
if {$partsIter != ""} {
    catch {delete_DboLibPartsIter $partsIter}
}
if {$session != "" && $library != "NULL"} {
    catch {$session RemoveLib $library}
}
if {$session != ""} {
    catch {DboTclHelper_sDeleteSession $session}
}

if {$resultCode != 0} {
    puts stderr $resultText
    exit 1
}

puts "OLB_ENUM_OK parts=$partCount input=$inputPath output=$outputPath"
