$ErrorActionPreference = 'Stop'

$server = $env:ANCO1_SQL_SERVER
$database = $env:ANCO1_SQL_DATABASE
$user = $env:ANCO1_SQL_USER
$password = $env:ANCO1_SQL_PASSWORD
if (!$server -or !$database -or !$user -or !$password) { throw 'Missing ANCO1_SQL_* configuration' }

Add-Type -AssemblyName System.Data
$builder = New-Object System.Data.SqlClient.SqlConnectionStringBuilder
$builder['Data Source'] = $server
$builder['Initial Catalog'] = $database
$builder['User ID'] = $user
$builder['Password'] = $password
$builder['Encrypt'] = $true
$builder['TrustServerCertificate'] = $true
$builder['Connect Timeout'] = 15
$builder['Application Name'] = 'Anco1-ANNAMANCO-Guarded-Repair'

$sql = @"
SET NOCOUNT ON;
SET XACT_ABORT ON;

IF DB_NAME() <> N'anco1.01.12.26'
    THROW 51000, 'Safety stop: unexpected database.', 1;

BEGIN TRANSACTION;

DECLARE @VattuId nvarchar(32) = N'cfca46311106442bbba2af572229bbd6';
DECLARE @DonMuaId varchar(32) = '851a8741b9ee4e9ab7c686c8046c64b8';
DECLARE @DonMuaChiTietId varchar(32) = '90bca4f187eb4b4793fe4ef20f087086';

IF (
    SELECT COUNT(*)
    FROM md_lenhsanxuat_tosx_vattu v
    JOIN md_sanpham sp ON sp.md_sanpham_id = v.md_sanpham_id
    WHERE v.md_lenhsanxuat_tosx_vattu_id = @VattuId
      AND sp.ma_sanpham = N'74-11003-03'
      AND v.md_lenhsanxuat_id = N'6f1d3000b24a47f4b133245870597fcf'
      AND ISNULL(v.sp1,N'') = N'74-11003-03-08'
      AND ISNULL(v.sp2,N'') = N'74-11003-03-08'
      AND ISNULL(v.sp3,N'') = N'74-11003-03-08'
      AND ABS(ISNULL(v.soluong,-999999) - 26) < 0.000001
      AND ABS(ISNULL(v.sl_giamhanngach,0)) < 0.000001
      AND (
          ABS(ISNULL(v.sl_hanngach,-999999) - 23) < 0.000001
          OR ABS(ISNULL(v.sl_hanngach,-999999) - 26) < 0.000001
      )
) <> 1
    THROW 51001, 'Safety stop: material row no longer matches verified ANNAMANCO state.', 1;

IF (
    SELECT COUNT(*)
    FROM c_donmuahang d
    WHERE d.c_donmuahang_id = @DonMuaId
      AND d.sochungtu = N'DMH/00882/26'
      AND d.donhang_thamchieu = N'005/ANNAMANCO-26'
      AND d.hoatdong = 1
      AND d.md_trangthai_id IN ('DAXONG','CHUAXONG')
) <> 1
    THROW 51002, 'Safety stop: purchase header no longer matches verified state.', 1;

IF (
    SELECT COUNT(*)
    FROM c_donmuahang_cdmh cd
    JOIN md_sanpham sp ON sp.md_sanpham_id = cd.md_sanpham_id
    WHERE cd.c_donmuahang_cdmh_id = @DonMuaChiTietId
      AND cd.c_donmuahang_id = @DonMuaId
      AND sp.ma_sanpham = N'74-11003-03'
      AND ABS(ISNULL(cd.sl_dadat,-999999) - 56) < 0.000001
      AND ABS(ISNULL(cd.sl_hanngach,-999999) - 56) < 0.000001
      AND cd.hoatdong = 1
) <> 1
    THROW 51003, 'Safety stop: purchase detail is not the verified 56/56 row.', 1;

IF (
    SELECT COUNT(*)
    FROM md_lenhsanxuat_tosx_cdh c
    WHERE c.md_lenhsanxuat_tosx_cdh_id = N'0de884f1d829477f9c6960d39e3c28c7'
      AND c.md_lenhsanxuat_id = N'6f1d3000b24a47f4b133245870597fcf'
      AND c.sp1 = N'74-11003-03-08'
      AND c.lsxCT = N'LSX/00729/26'
      AND c.lsxTen = N'005/ANNAMANCO-26'
      AND ABS(ISNULL(c.sl_dat,-999999) - 30) < 0.000001
      AND ABS(ISNULL(c.sl_chiato,-999999) - 26) < 0.000001
      AND ABS(ISNULL(c.sl_dahoanthanh,-999999) - 4) < 0.000001
) <> 1
    THROW 51004, 'Safety stop: production branch state changed.', 1;

UPDATE md_lenhsanxuat_tosx_vattu
SET sl_hanngach = 26,
    ngaycapnhat = GETDATE()
WHERE md_lenhsanxuat_tosx_vattu_id = @VattuId
  AND ABS(ISNULL(sl_hanngach,-999999) - 23) < 0.000001;

UPDATE c_donmuahang
SET md_trangthai_id = 'CHUAXONG',
    ngaycapnhat = GETDATE()
WHERE c_donmuahang_id = @DonMuaId
  AND md_trangthai_id = 'DAXONG';

IF EXISTS (
    SELECT 1
    FROM md_lenhsanxuat_tosx_vattu
    WHERE md_lenhsanxuat_tosx_vattu_id = @VattuId
      AND (
          ABS(ISNULL(soluong,-999999) - 26) >= 0.000001
          OR ABS(ISNULL(sl_hanngach,-999999) - 26) >= 0.000001
      )
)
    THROW 51005, 'Verification failed: material quota is not 26.', 1;

IF EXISTS (
    SELECT 1
    FROM c_donmuahang
    WHERE c_donmuahang_id = @DonMuaId
      AND md_trangthai_id <> 'CHUAXONG'
)
    THROW 51006, 'Verification failed: purchase order is not CHUAXONG.', 1;

COMMIT TRANSACTION;

SELECT
    DB_NAME() AS database_name,
    d.sochungtu AS don_mua,
    d.donhang_thamchieu,
    d.md_trangthai_id AS trangthai_don_mua,
    sp.ma_sanpham,
    cd.sl_dadat AS sl_dadat_don_mua,
    cd.sl_hanngach AS sl_hanngach_don_mua,
    v.soluong AS sl_can_vattu,
    v.sl_hanngach AS sl_hanngach_vattu,
    v.soluong - ISNULL(v.sl_hanngach,0) AS sl_vattu_chua_cap_hanngach
FROM c_donmuahang d
JOIN c_donmuahang_cdmh cd ON cd.c_donmuahang_id = d.c_donmuahang_id
JOIN md_sanpham sp ON sp.md_sanpham_id = cd.md_sanpham_id
JOIN md_lenhsanxuat_tosx_vattu v ON v.md_lenhsanxuat_tosx_vattu_id = @VattuId
WHERE d.c_donmuahang_id = @DonMuaId
  AND cd.c_donmuahang_cdmh_id = @DonMuaChiTietId;
"@

$conn = New-Object System.Data.SqlClient.SqlConnection($builder.ConnectionString)
try {
    $conn.Open()
    $cmd = $conn.CreateCommand()
    $cmd.CommandText = $sql
    $cmd.CommandTimeout = 45
    $reader = $cmd.ExecuteReader()
    $table = New-Object System.Data.DataTable
    $table.Load($reader)
    New-Item -ItemType Directory -Force -Path 'sql-results' | Out-Null
    $table | Export-Csv -Path 'sql-results/result.csv' -NoTypeInformation -Encoding UTF8
    Write-Host "Guarded ANNAMANCO repair succeeded. Rows: $($table.Rows.Count)"
}
finally {
    $conn.Dispose()
}
