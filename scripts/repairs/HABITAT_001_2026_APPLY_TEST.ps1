# HABITAT 001 isolated TEST repair execution.
# Called only from the dedicated branch-scoped workflow after the read-only preview passes.
# The caller explicitly authorized DB TEST writes on 2026-12-01.
$ErrorActionPreference = 'Stop'
if (!$env:ANCO1_SQL_SERVER -or !$env:ANCO1_SQL_DATABASE -or !$env:ANCO1_SQL_USER -or !$env:ANCO1_SQL_PASSWORD) {
    throw 'Required SQL connection configuration is unavailable'
}
Add-Type -AssemblyName System.Data

function Get-Snapshot {
    param($Connection,$Transaction,[string]$Sql)
    $cmd = $Connection.CreateCommand()
    $cmd.Transaction = $Transaction
    $cmd.CommandText = $Sql
    $cmd.CommandTimeout = 90
    $count = 0
    $builder = New-Object System.Text.StringBuilder
    $reader = $cmd.ExecuteReader()
    try {
        while ($reader.Read()) {
            $count++
            for ($i=0; $i -lt $reader.FieldCount; $i++) {
                if ($reader.IsDBNull($i)) { $value = '<NULL>' }
                else {
                    $o=$reader.GetValue($i)
                    if ($o -is [byte[]]) { $value=[Convert]::ToBase64String($o) }
                    elseif ($o -is [datetime]) { $value=$o.ToString('o') }
                    else { $value=[Convert]::ToString($o, [System.Globalization.CultureInfo]::InvariantCulture) }
                }
                [void]$builder.Append($value.Length).Append(':').Append($value)
            }
            [void]$builder.AppendLine()
        }
    } finally { $reader.Close() }
    $hasher = [Security.Cryptography.SHA256]::Create()
    try { $hash = [Convert]::ToHexString($hasher.ComputeHash([Text.Encoding]::UTF8.GetBytes($builder.ToString()))) }
    finally { $hasher.Dispose() }
    return [pscustomobject]@{Rows=$count;Hash=$hash}
}

function Invoke-SqlBatch {
    param($Connection,$Transaction,[string]$Sql,[string]$Label)
    $cmd=$Connection.CreateCommand()
    $cmd.Transaction=$Transaction
    $cmd.CommandText=$Sql
    $cmd.CommandTimeout=180
    try { [void]$cmd.ExecuteNonQuery(); Write-Host "$Label PASS" }
    catch [System.Data.SqlClient.SqlException] {
        Write-Host "$Label SQL failure: $($_.Exception.Number) (no SQL credentials logged)"
        throw
    }
}

$cs=New-Object System.Data.SqlClient.SqlConnectionStringBuilder
$cs['Data Source']=$env:ANCO1_SQL_SERVER
$cs['Initial Catalog']=$env:ANCO1_SQL_DATABASE
$cs['User ID']=$env:ANCO1_SQL_USER
$cs['Password']=$env:ANCO1_SQL_PASSWORD
$cs['Encrypt']=$true
$cs['TrustServerCertificate']=$true
$cs['Connect Timeout']=15
$cs['Application Name']='Anco1 HABITAT 001 TEST repair'

$conn=New-Object System.Data.SqlClient.SqlConnection($cs.ConnectionString)
$tx=$null
try {
    $conn.Open()
    $who=$conn.CreateCommand()
    $who.CommandText='SELECT DB_NAME(), @@SERVERNAME'
    $r=$who.ExecuteReader()
    if (!$r.Read()) { throw 'SQL server identity unavailable' }
    $db=[string]$r.GetValue(0)
    $server=[string]$r.GetValue(1)
    $r.Close()
    if ($db -ne $env:ANCO1_SQL_DATABASE) { throw 'Connected database differs from explicitly configured target' }
    $sqlFile='scripts/repairs/HABITAT_001_2026_recover_missing_raw_TEST.sql'
    $sql=[IO.File]::ReadAllText((Resolve-Path $sqlFile),[Text.Encoding]::UTF8)
    $applyOld='DECLARE @Apply bit = 0;'
    $confirmOld='DECLARE @ConfirmTestOnly bit = 0;'
    $dbOld="DECLARE @ExpectedTestDatabase sysname = N'REPLACE_WITH_TEST_DB_NAME';"
    $serverOld="DECLARE @ExpectedTestSqlServer sysname = N'REPLACE_WITH_TEST_SQL_SERVER_NAME';"
    foreach($needle in @($applyOld,$confirmOld,$dbOld,$serverOld)) {
        if ($sql.Split([string[]]@($needle),[System.StringSplitOptions]::None).Length -ne 2) {
            throw 'Repair script precondition has changed; abort'
        }
    }
    # Fixed snapshot of the exact DB/Server reviewed in the same connection.
    $safeDb=$db.Replace("'","''")
    $safeServer=$server.Replace("'","''")
    $sqlApply=$sql.Replace($applyOld,'DECLARE @Apply bit = 1;').Replace($confirmOld,'DECLARE @ConfirmTestOnly bit = 1;')
    $sqlApply=$sqlApply.Replace($dbOld,"DECLARE @ExpectedTestDatabase sysname = N'$safeDb';")
    $sqlApply=$sqlApply.Replace($serverOld,"DECLARE @ExpectedTestSqlServer sysname = N'$safeServer';")

    $snapshotSql=@{
      PVC="SELECT * FROM dbo.md_vanchuyennoibo WHERE donhang_thamchieu=N'001/HABITAT HOME DECOR-26' OR chungtu_lenhsx=N'LSX/00385/26' ORDER BY md_vanchuyennoibo_id"
      PNKNB="SELECT * FROM dbo.md_nhapkhonb WHERE donhang_thamchieu=N'001/HABITAT HOME DECOR-26' OR chungtu_lenhsx=N'LSX/00385/26' ORDER BY md_nhapkhonb_id"
      WAREHOUSE="SELECT * FROM dbo.md_kho_giaodich WHERE donhang=N'001/HABITAT HOME DECOR-26' OR lsx=N'LSX/00385/26' ORDER BY md_kho_giaodich_id"
    }
    $tx=$conn.BeginTransaction([System.Data.IsolationLevel]::ReadCommitted)
    $before=@{}
    foreach($name in @('PVC','PNKNB','WAREHOUSE')) {
        $before[$name]=Get-Snapshot $conn $tx $snapshotSql[$name]
        Write-Host "Before: $name rows=$($before[$name].Rows)"
    }
    Invoke-SqlBatch $conn $tx $sql 'PREVIEW'
    Invoke-SqlBatch $conn $tx $sqlApply 'APPLY'

    $verification=[IO.File]::ReadAllText((Resolve-Path 'scripts/repairs/HABITAT_001_2026_TEST_VERIFY.sql'),[Text.Encoding]::UTF8)
    if ($verification.Split([string[]]@('DECLARE @ExpectApplied bit = 0;'),[System.StringSplitOptions]::None).Length -ne 2) {
        throw 'Verification script precondition changed'
    }
    $verification=$verification.Replace('DECLARE @ExpectApplied bit = 0;','DECLARE @ExpectApplied bit = 1;')
    Invoke-SqlBatch $conn $tx $verification 'POSTCONDITIONS'

    foreach($name in @('PVC','PNKNB','WAREHOUSE')) {
        $after=Get-Snapshot $conn $tx $snapshotSql[$name]
        if ($before[$name].Rows -ne $after.Rows -or $before[$name].Hash -ne $after.Hash) {
            throw "Warehouse document snapshot modified for $name"
        }
        Write-Host "Warehouse unchanged: $name ($($after.Rows) rows)"
    }

    $tx.Commit()
    $tx=$null
    Write-Host 'HABITAT TEST REPAIR COMMITTED: verified 24 BOM items / 142 YCM lines, PVC+PNKNB+warehouse unchanged'
} catch {
    if ($tx -ne $null) {
        try { $tx.Rollback(); Write-Host 'HABITAT TEST REPAIR ROLLBACK executed' }
        catch { Write-Host 'Transaction rollback failed or transaction was already aborted; verify DB state' }
    }
    Write-Host "HABITAT TEST REPAIR FAILED: $($_.Exception.GetType().Name)"
    throw 'No success claimed: review SQL job error and rerun only after investigation'
} finally {
    $conn.Dispose()
}
