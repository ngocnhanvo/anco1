/*
HABITAT 001 - OFFLINE PRODUCTION READ-ONLY VERIFICATION.
Execute on the isolated production SQL Server with SSMS or sqlcmd.
@ExpectApplied=0: BEFORE repair. @ExpectApplied=1: AFTER repair.
Never run AFTER check before completion; do not weaken checks on mismatch.
This file has SELECT and THROW only. Store results on isolated machine.
SQL target pre-filled based on SSMS screenshot: emanAnco1 on ANCOSERVER\SQLEXPRESS.
Check actual SELECT @@SERVERNAME and DB_NAME() on the target first.
*/
SET NOCOUNT ON;
DECLARE @ExpectApplied bit = 0;
DECLARE @ExpectedProductionDatabase sysname=N'emanAnco1';
DECLARE @ExpectedProductionSqlServer sysname=N'ANCOSERVER\SQLEXPRESS';
IF NULLIF(LTRIM(RTRIM(@ExpectedProductionDatabase)),N'') IS NULL
 OR NULLIF(LTRIM(RTRIM(@ExpectedProductionSqlServer)),N'') IS NULL
 OR DB_NAME()<>@ExpectedProductionDatabase
 OR CONVERT(nvarchar(128),@@SERVERNAME)<>@ExpectedProductionSqlServer
 THROW 51701, 'Offline production verifier: target database/server not approved',1;

DECLARE @PO nvarchar(150) = N'001/HABITAT HOME DECOR-26';
DECLARE @LSXNo nvarchar(60) = N'LSX/00385/26';
DECLARE @RequestNo nvarchar(60) = N'YCM/00110/26';
DECLARE @NeedId varchar(32) = '4f4bf1332fd44dd2911ee10324138240';
DECLARE @RootCode nvarchar(80) = N'42-04600-CW-16';
DECLARE @RawCode nvarchar(80) = N'42-04600-CW';
DECLARE @LSXId varchar(32) = (
    SELECT TOP (1) md_lenhsanxuat_id FROM dbo.md_lenhsanxuat
    WHERE sochungtu=@LSXNo AND donhang_thamchieu=@PO
);
DECLARE @RequestId varchar(32) = (
    SELECT TOP (1) c_yeucaumuavt_id FROM dbo.c_yeucaumuavt
    WHERE sochungtu=@RequestNo AND c_nhucauvattu_id=@NeedId
);
DECLARE @RootId varchar(32) = (
    SELECT TOP (1) md_sanpham_id FROM dbo.md_sanpham WHERE ma_sanpham=@RootCode
);
DECLARE @RawId varchar(32) = (
    SELECT TOP (1) md_sanpham_id FROM dbo.md_sanpham WHERE ma_sanpham=@RawCode
);
IF @LSXId IS NULL OR @RequestId IS NULL OR @RootId IS NULL OR @RawId IS NULL
    THROW 51101, 'Missing HABITAT documents/products; verify PRODUCTION snapshot', 1;

SELECT DB_NAME() AS database_checked, @@SERVERNAME AS sql_server_checked,
       CASE WHEN @ExpectApplied=1 THEN 'AFTER' ELSE 'BEFORE' END AS test_phase,
       @PO AS source_order,@LSXNo AS original_lsx,@RequestNo AS draft_request;

DECLARE @Actual TABLE (test_name varchar(50) PRIMARY KEY,actual_count bigint,expected_count bigint);
INSERT INTO @Actual (test_name,actual_count,expected_count)
SELECT 'raw_lsx_lines',COUNT_BIG(*),CASE WHEN @ExpectApplied=1 THEN 1 ELSE 0 END
FROM dbo.md_lenhsanxuat_tosx_cdh WHERE md_lenhsanxuat_id=@LSXId AND md_sanpham_id=@RawId
UNION ALL
SELECT 'direct_materials',COUNT_BIG(*),CASE WHEN @ExpectApplied=1 THEN 19 ELSE 0 END
FROM dbo.md_lenhsanxuat_tosx_vattu WHERE md_lenhsanxuat_id=@LSXId AND sp1=@RootCode AND sp2=@RootCode
UNION ALL
SELECT 'raw_materials',COUNT_BIG(*),CASE WHEN @ExpectApplied=1 THEN 6 ELSE 0 END
FROM dbo.md_lenhsanxuat_tosx_vattu WHERE md_lenhsanxuat_id=@LSXId AND sp1=@RawCode AND sp2=@RootCode
UNION ALL
SELECT 'direct_backup',COUNT_BIG(*),CASE WHEN @ExpectApplied=1 THEN 19 ELSE 0 END
FROM dbo.md_lenhsanxuat_tosx_vattuBackup WHERE md_lenhsanxuat_id=@LSXId AND sp1=@RootCode AND sp2=@RootCode
UNION ALL
SELECT 'raw_backup',COUNT_BIG(*),CASE WHEN @ExpectApplied=1 THEN 6 ELSE 0 END
FROM dbo.md_lenhsanxuat_tosx_vattuBackup WHERE md_lenhsanxuat_id=@LSXId AND sp1=@RawCode AND sp2=@RootCode
UNION ALL
SELECT 'purchase_request_lines',COUNT_BIG(*),CASE WHEN @ExpectApplied=1 THEN 142 ELSE 135 END
FROM dbo.c_yeucaumuavt_cdh WHERE c_yeucaumuavt_id=@RequestId;
SELECT test_name, actual_count,expected_count,
       CASE WHEN actual_count=expected_count THEN 'PASS' ELSE 'FAIL' END AS result
FROM @Actual ORDER BY test_name;

IF EXISTS (SELECT 1 FROM @Actual WHERE actual_count<>expected_count)
    THROW 51102, 'HABITAT PRODUCTION row counts differ from expected BEFORE/AFTER state', 1;

-- Material demand/request coverage after APPLY: all 24 individual material codes.
IF @ExpectApplied=1
BEGIN
    DECLARE @ExpectedMaterials TABLE (material_code nvarchar(80) NOT NULL PRIMARY KEY);
    INSERT INTO @ExpectedMaterials(material_code) VALUES
       (N'001-022'),(N'001-103'),(N'003-002'),(N'003-003'),
       (N'003-006'),(N'003-015'),(N'003-016'),(N'003-017'),
       (N'003-018'),(N'003-043'),(N'011-089'),(N'011-092'),
       (N'011-259'),(N'011-279'),(N'011-326'),(N'011-427'),
       (N'011-446'),(N'013-112'),(N'001-116'),(N'001-153'),
       (N'001-157'),(N'001-178'),(N'003-048'),(N'003-365');

    SELECT e.material_code, n.soluong AS demand_qty, r.soluong_yeucau AS request_qty,
           CASE WHEN n.c_nhucauvattu_ycmvt_id IS NULL OR r.c_yeucaumuavt_cdh_id IS NULL
                          OR r.soluong_yeucau<>CAST(ROUND(n.soluong,2) AS decimal(18,2))
                THEN 'FAIL' ELSE 'PASS' END AS result
    FROM @ExpectedMaterials e
    LEFT JOIN dbo.md_sanpham p ON p.ma_sanpham=e.material_code
    LEFT JOIN dbo.c_nhucauvattu_ycmvt n ON n.md_sanpham_id=p.md_sanpham_id
                                      AND n.c_nhucauvattu_id=@NeedId
    LEFT JOIN dbo.c_yeucaumuavt_cdh r ON r.md_sanpham_id=p.md_sanpham_id
                                     AND r.c_yeucaumuavt_id=@RequestId
    ORDER BY e.material_code;

    IF EXISTS (
        SELECT 1 FROM @ExpectedMaterials e
        LEFT JOIN dbo.md_sanpham p ON p.ma_sanpham=e.material_code
        LEFT JOIN dbo.c_nhucauvattu_ycmvt n ON n.md_sanpham_id=p.md_sanpham_id
                                        AND n.c_nhucauvattu_id=@NeedId
        LEFT JOIN dbo.c_yeucaumuavt_cdh r ON r.md_sanpham_id=p.md_sanpham_id
                                       AND r.c_yeucaumuavt_id=@RequestId
        WHERE n.c_nhucauvattu_ycmvt_id IS NULL OR r.c_yeucaumuavt_cdh_id IS NULL
           OR r.soluong_yeucau<>CAST(ROUND(n.soluong,2) AS decimal(18,2))
    ) THROW 51103, 'Missing or mismatched material demand/request after PRODUCTION apply', 1;
END;

-- The finished BOM has 18 normal materials PLUS one semi-finished child.
IF @ExpectApplied=1
BEGIN
  IF (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_vattu v
      WHERE v.md_lenhsanxuat_id=@LSXId AND v.md_sanpham_id=@RawId
        AND v.sp1=@RootCode AND v.sp2=@RootCode AND v.sp3=@RootCode
        AND v.soluong=20 AND v.bantp=1 AND ISNULL(v.vattu,0)=0)<>1
    THROW 51106, 'Expected exactly one BTP child (20) directly under finished product',1;
  IF (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_vattuBackup b
      WHERE b.md_lenhsanxuat_id=@LSXId AND b.vt=@RawId
        AND b.sp1=@RootCode AND b.sp2=@RootCode AND b.sp3=@RootCode
        AND b.soluong=1)<>1
    THROW 51107, 'Missing BTP child backup with unit BOM quantity 1',1;
END;

-- Each produced item must point to the LSX2 of its OWN workshop department.
-- For HABITAT: finished 42-04600-CW-16 -> LSX/00839/26 (Hoan Thien 2);
-- BTP 42-04600-CW -> LSX/00838/26 (Duc Rot). Matching root's LSXCT is WRONG.
IF @ExpectApplied=1
BEGIN
  IF (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_cdh c
      JOIN dbo.md_lenhsanxuat_tosx g
        ON g.md_lenhsanxuat_tosx_id=c.md_lenhsanxuat_tosx_id
      JOIN dbo.md_lenhsanxuat2 l
        ON l.sochungtu=c.lsxCT
       AND l.xuongPhu=g.xuongPhu
       AND l.xuongChinh=g.xuongChinh
       AND l.c_danhsachdathang_id=(SELECT c_danhsachdathang_id FROM dbo.c_danhsachdathang WHERE so_po=@PO)
      WHERE c.md_lenhsanxuat_id=@LSXId AND c.md_sanpham_id=@RootId
        AND c.lsxCT=N'LSX/00839/26')<>1
    THROW 51104, 'Finished product must link to Hoan Thien LSX2/00839',1;
  IF (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_cdh c
      JOIN dbo.md_lenhsanxuat_tosx g
        ON g.md_lenhsanxuat_tosx_id=c.md_lenhsanxuat_tosx_id
      JOIN dbo.md_lenhsanxuat2 l
        ON l.sochungtu=c.lsxCT
       AND l.xuongPhu=g.xuongPhu
       AND l.xuongChinh=g.xuongChinh
       AND l.c_danhsachdathang_id=(SELECT c_danhsachdathang_id FROM dbo.c_danhsachdathang WHERE so_po=@PO)
      WHERE c.md_lenhsanxuat_id=@LSXId AND c.md_sanpham_id=@RawId
        AND c.lsxCT=N'LSX/00838/26')<>1
    THROW 51105, 'Raw BTP must link to Duc Rot LSX2/00838',1;
END;

-- Export ALL three result sets below BEFORE and AFTER.
-- Their counts, identities, states and quantities must be compared externally.
-- These are snapshots; do not infer unchanged warehouse data from row counts alone.
SELECT 'PVC' AS document_type, sochungtu, md_vanchuyennoibo_id AS document_id,
       md_trangthai_id AS document_status, ngaycapnhat
FROM dbo.md_vanchuyennoibo
WHERE donhang_thamchieu=@PO OR chungtu_lenhsx=@LSXNo
ORDER BY sochungtu,md_vanchuyennoibo_id;

SELECT 'PNKNB' AS document_type, sochungtu, md_nhapkhonb_id AS document_id,
       trangthai AS document_status, ngaycapnhat
FROM dbo.md_nhapkhonb
WHERE donhang_thamchieu=@PO OR chungtu_lenhsx=@LSXNo
ORDER BY sochungtu,md_nhapkhonb_id;

SELECT md_kho_giaodich_id,donhang,lsx,dongnhapxuat,dongvanchuyen,
       md_sanpham_id,md_kho_id,soluong_dichchuyen,ngaycapnhat
FROM dbo.md_kho_giaodich
WHERE donhang=@PO OR lsx=@LSXNo
ORDER BY md_kho_giaodich_id;

-- Confirm the EXACT KHDHTC SQL grouping/where yields one row for each
-- workshop LSX2. The repaired BTP must not be incorrectly counted in root LSX2.
IF @ExpectApplied=1
BEGIN
  DECLARE @BTPDoc nvarchar(60)=N'LSX/00838/26';
  DECLARE @RootDoc nvarchar(60)=N'LSX/00839/26';
  DECLARE @ActualBTPQty decimal(18,5)=(
    SELECT SUM(c.sl_chiato-ISNULL(c.sl_chiato2,0)-ISNULL(c.sl_datncc,0)-ISNULL(c.sl_datncc2,0))
    FROM dbo.md_lenhsanxuat_tosx_cdh c
    JOIN dbo.md_lenhsanxuat2 l ON l.sochungtu=c.lsxCT
    WHERE c.md_sanpham_id=@RawId AND c.md_lenhsanxuat_id=@LSXId AND l.sochungtu=@BTPDoc
  );
  DECLARE @ActualRootQty decimal(18,5)=(
    SELECT SUM(c.sl_chiato-ISNULL(c.sl_chiato2,0)-ISNULL(c.sl_datncc,0)-ISNULL(c.sl_datncc2,0))
    FROM dbo.md_lenhsanxuat_tosx_cdh c
    JOIN dbo.md_lenhsanxuat2 l ON l.sochungtu=c.lsxCT
    WHERE c.md_sanpham_id=@RootId AND c.md_lenhsanxuat_id=@LSXId AND l.sochungtu=@RootDoc
  );
  IF @ActualBTPQty<>20 OR @ActualRootQty<>20
    THROW 51702, 'KHDHTC result differs: BTP must be 20 in 00838 and finished 20 in 00839',1;
  SELECT @BTPDoc AS BTP_workshop_LSX2,@RawCode AS BTP_code,@ActualBTPQty AS BTP_required,
         @RootDoc AS finished_workshop_LSX2,@RootCode AS finished_code,@ActualRootQty AS finished_required;
END;
