# Read-only relational audit for the HABITAT order on the configured database.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Data
$builder = New-Object System.Data.SqlClient.SqlConnectionStringBuilder
$builder['Data Source']=$env:ANCO1_SQL_SERVER
$builder['Initial Catalog']=$env:ANCO1_SQL_DATABASE
$builder['User ID']=$env:ANCO1_SQL_USER
$builder['Password']=$env:ANCO1_SQL_PASSWORD
$builder['Encrypt']=$true
$builder['TrustServerCertificate']=$true
$builder['Connect Timeout']=15
$builder['Application Name']='HABITAT relationship audit readonly'
$sql=[IO.File]::ReadAllText((Resolve-Path 'scripts/repairs/HABITAT_001_2026_RELATIONS_AUDIT.sql'),[Text.Encoding]::UTF8)
$conn = New-Object System.Data.SqlClient.SqlConnection($builder.ConnectionString)
try {
    $conn.Open()
    $cmd=$conn.CreateCommand()
    $cmd.CommandText=$sql
    $cmd.CommandTimeout=120
    $ds=New-Object System.Data.DataSet
    $adapter=New-Object System.Data.SqlClient.SqlDataAdapter($cmd)
    [void]$adapter.Fill($ds)
    $names=@('OVERALL','GROUPS','ORPHAN_LINKS','PRODUCT_ROOT_RAW','PO_PRODUCT_MAP','VT_BACKUP_MISMATCHES','BOM_24_CHECK','24_MATERIAL_LINEAGE','DUPLICATE_LINES','FOUR_PO_MISSING_DIRECT_LSX','VT_PARENT_CDH_MISMATCH','ALL_ORDER_LSX','PRODUCT_CLASSIFICATIONS','MISSING_ITEMS_VENDOR_BOM','ALL_PO_VENDOR_BOM_COMPARISON')
    if ($ds.Tables.Count -ne $names.Count) { throw "Unexpected result set count $($ds.Tables.Count)" }
    for($i=0;$i -lt $names.Count;$i++){
        $table=$ds.Tables[$i]
        Write-Host "#BEGIN_AUDIT $($names[$i]) ROWS=$($table.Rows.Count)"
        if($table.Rows.Count -gt 500){throw "Audit resultset too large"}
        foreach($row in $table.Rows){
            $obj=[ordered]@{}
            foreach($col in $table.Columns){
                $v=$row[$col]
                if($v -eq [DBNull]::Value){$v=$null}
                $obj[$col.ColumnName]=$v
            }
            $json=ConvertTo-Json -InputObject $obj -Compress -Depth 3
            Write-Host "AUDIT_ROW $json"
        }
        Write-Host "#END_AUDIT $($names[$i])"
    }
} catch {
    Write-Host "HABITAT RELATIONSHIP AUDIT FAILED: $($_.Exception.GetType().Name)"
    throw 'Audit SQL failed; no DB modifications'
} finally { $conn.Dispose() }
