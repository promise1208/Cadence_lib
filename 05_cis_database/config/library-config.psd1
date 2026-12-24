@{
    LibraryRoot = 'D:\chr18\Documents\cadence\lib'
    SourceRoot = 'D:\chr18\Documents\cadence\lib'
    ProjectRoot = 'D:\chr18\Documents\cadence'
    CadenceRoot = 'D:\Cadence\SPB_16.6'
    MaxDatabaseRevision = '16.6'
    EnvFile = 'D:\Cadence\SPB_Data\pcbenv\env'
    DsnName = 'CadenceParts1660'
    Categories = @('resistor','capacitor','inductor','diode','transistor','ic','connector','crystal_oscillator','switch','module','mechanical')
    IcSubcategories = @('bga','qfn','qfp','soic','sop','sot','dip','lga','dfn','other')
    LegacyTopLevelDirectories = @('Allegro-Lib-Connector','Cadence-pcb-library','Cadence-sch-library','symbols')
    LegacySelflibRoot = 'D:\chr18\Documents\cadence\lib\selflib'
    ProtectedPaths = @(
        'D:\chr18\Documents\cadence\lib\01_rules',
        'D:\chr18\Documents\cadence\lib\02_padstack',
        'D:\chr18\Documents\cadence\lib\03_footprint',
        'D:\chr18\Documents\cadence\lib\04_capture_symbol',
        'D:\chr18\Documents\cadence\lib\05_cis_database',
        'D:\chr18\Documents\cadence\lib\06_released'
    )
}
