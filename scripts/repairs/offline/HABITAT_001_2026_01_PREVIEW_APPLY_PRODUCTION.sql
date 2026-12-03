/*
HABITAT 001/HABITAT HOME DECOR-26
OFFLINE PRODUCTION DATA REPAIR - COPY FILE TO ISOLATED SQL SERVER, EXECUTE LOCALLY.

This is an audited migration, NOT a backup restore or wholesale table copy.
Run PREVIEW on PRODUCTION with @Apply=0; require manual review/backup.
Set @Apply=1, @ConfirmProductionWrite=1, and actual DB + SQL Server names
ONLY after the preflight matches the original untouched production baseline.

The expected baseline is: 43 PO rows, 135 YCM rows, 17 existing impacted
need/request lines, 24 verified material deltas (18 direct + 6 BTP child),
one 20-unit finished item, NO inserted raw BTP and NO affected LSX VT yet.
It also verifies both BOM versions and the separate workshop LSX2 mappings.

If production has new purchase approvals, purchases, BOM revisions,
warehouse/document changes, or a partially restored order, STOP.
Never bypass a guard to force a write. Update the plan on a separate clone.

No direct Internet/SQL connection to production is required. DO NOT commit
production credentials, .bak files or production query exports to GitHub.
Prepared from TEST-approved migration 2026-12-01; not executed on production.
Approved SQL connection for this package (from SSMS screenshot):
  DB = emanAnco1; SQL Server instance = ANCOSERVER\SQLEXPRESS.
IMPORTANT: @@SERVERNAME can differ from SSMS Object Explorer due to SQL
instance registration; compare SELECT @@SERVERNAME, DB_NAME() on the target
before running. Do not bypass the exact-target guard.
*/
SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @Apply bit = 0;
DECLARE @ConfirmProductionWrite bit = 0;
DECLARE @ExpectedProductionDatabase sysname = N'emanAnco1';
DECLARE @ExpectedProductionSqlServer sysname = N'ANCOSERVER\SQLEXPRESS';

DECLARE @PO nvarchar(150) = N'001/HABITAT HOME DECOR-26';
DECLARE @LSXNo nvarchar(60) = N'LSX/00385/26';
DECLARE @RootCode nvarchar(80) = N'42-04600-CW-16';
DECLARE @RawCode nvarchar(80) = N'42-04600-CW';
DECLARE @Qty decimal(18,5) = 20.00000;
DECLARE @PlanId varchar(32) = 'bc3edf77e4e840cab3fb753f617fb117';
DECLARE @NeedId varchar(32) = '4f4bf1332fd44dd2911ee10324138240';
DECLARE @RequestNo nvarchar(60) = N'YCM/00110/26';
DECLARE @RootBomId varchar(32) = '9A6AA69298D744469182ECF27DB48879';
DECLARE @RawBomId varchar(32) = 'DF2966792368444FBB44F97972AEF2E4';

DECLARE @OrderId varchar(32), @LSXId varchar(32), @RootId varchar(32),
        @RawId varchar(32), @GroupId varchar(32), @RootGroupId varchar(32), @RequestId varchar(32);
DECLARE @RawLSX2No nvarchar(80), @RawLSX2Donhang nvarchar(200);

SELECT @OrderId = c_danhsachdathang_id
FROM dbo.c_danhsachdathang WHERE so_po = @PO AND trangthai = N'HIEULUC';
SELECT @LSXId = md_lenhsanxuat_id
FROM dbo.md_lenhsanxuat WHERE sochungtu = @LSXNo AND donhang_thamchieu = @PO;
SELECT @RootId = md_sanpham_id FROM dbo.md_sanpham WHERE ma_sanpham = @RootCode;
SELECT @RawId = md_sanpham_id FROM dbo.md_sanpham WHERE ma_sanpham = @RawCode;
SELECT @GroupId = g.md_lenhsanxuat_tosx_id
FROM dbo.md_lenhsanxuat_tosx AS g
JOIN dbo.md_sanpham AS root ON root.md_sanpham_id = @RootId
JOIN dbo.md_sanpham AS raw ON raw.md_sanpham_id = @RawId
WHERE g.md_lenhsanxuat_id = @LSXId
  AND g.xuongChinh = root.phongbanId
  AND g.xuongPhu = raw.phongbanId
  AND g.stt = 9998;
SELECT @RootGroupId = g.md_lenhsanxuat_tosx_id
FROM dbo.md_lenhsanxuat_tosx AS g
JOIN dbo.md_sanpham AS root ON root.md_sanpham_id = @RootId
WHERE g.md_lenhsanxuat_id = @LSXId
  AND g.xuongChinh = root.phongbanId
  AND g.xuongPhu = root.phongbanId
  AND g.stt = 9999;
SELECT @RequestId = c_yeucaumuavt_id
FROM dbo.c_yeucaumuavt WHERE sochungtu = @RequestNo AND c_nhucauvattu_id = @NeedId
  AND md_trangthai_id = N'SOANTHAO'
  AND NULLIF(LTRIM(RTRIM(c_kehoachmuavt_id)),N'') IS NULL;

IF @OrderId IS NULL OR @LSXId IS NULL OR @RootId IS NULL
   OR @RawId IS NULL OR @GroupId IS NULL OR @RootGroupId IS NULL OR @RequestId IS NULL
   THROW 51001, 'Required HABITAT order, LSX, product, group, or draft purchase request is not found', 1;

-- The planned data must belong to this exact order, never just share a hard-coded ID.
IF NOT EXISTS (SELECT 1 FROM dbo.c_kehoachdathang
               WHERE c_kehoachdathang_id=@PlanId AND c_danhsachdathang_id=@OrderId)
   THROW 51042, 'Plan ID does not belong to the expected HABITAT order', 1;

-- A lower-level BTP belongs to the LSX2 document of ITS OWN workshop.
-- Do not blindly copy the parent finished-product lsxCT: for HABITAT,
-- raw BTP is XUONG DUC ROT (LSX/00838/26) but the finished root is
-- XUONG HOAN THIEN 2 (LSX/00839/26).
IF (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat2
    WHERE c_kehoachdathang_id=@PlanId AND c_danhsachdathang_id=@OrderId
      AND xuongChinh=(SELECT phongbanId FROM dbo.md_sanpham WHERE md_sanpham_id=@RootId)
      AND xuongPhu=(SELECT phongbanId FROM dbo.md_sanpham WHERE md_sanpham_id=@RawId))<>1
    THROW 51048, 'Expected exactly one LSX2 belonging to the BTP workshop', 1;

SELECT @RawLSX2No=sochungtu,@RawLSX2Donhang=donhang
FROM dbo.md_lenhsanxuat2
WHERE c_kehoachdathang_id=@PlanId AND c_danhsachdathang_id=@OrderId
  AND xuongChinh=(SELECT phongbanId FROM dbo.md_sanpham WHERE md_sanpham_id=@RootId)
  AND xuongPhu=(SELECT phongbanId FROM dbo.md_sanpham WHERE md_sanpham_id=@RawId);
IF @RawLSX2No<>N'LSX/00838/26'
    THROW 51049, 'The BTP workshop LSX2 reference has changed', 1;

-- Production-only extra guard: do not create a BTP if the finished product
-- has moved to a different LSX2/workshop since the approved TEST snapshot.
IF (SELECT COUNT_BIG(*)
    FROM dbo.md_lenhsanxuat_tosx_cdh c
    JOIN dbo.md_lenhsanxuat_tosx g
      ON g.md_lenhsanxuat_tosx_id=c.md_lenhsanxuat_tosx_id
    JOIN dbo.md_lenhsanxuat2 l
      ON l.sochungtu=c.lsxCT
      AND l.xuongChinh=g.xuongChinh AND l.xuongPhu=g.xuongPhu
    WHERE c.md_lenhsanxuat_id=@LSXId AND c.md_sanpham_id=@RootId
      AND c.sl_dat=@Qty AND c.lsxCT=N'LSX/00839/26'
      AND l.c_danhsachdathang_id=@OrderId AND l.c_kehoachdathang_id=@PlanId)<>1
   THROW 51051, 'Finished item no longer belongs to the expected workshop LSX2/00839', 1;

IF (SELECT COUNT_BIG(*) FROM dbo.c_dongdsdh WHERE c_danhsachdathang_id = @OrderId) <> 43
   THROW 51002, 'The source order no longer contains exactly 43 lines', 1;

IF (SELECT COUNT_BIG(*) FROM dbo.c_dongdsdh
    WHERE c_danhsachdathang_id = @OrderId AND md_sanpham_id = @RootId AND sl_dathang = @Qty) <> 1
   THROW 51003, 'Expected one 20-unit 42-04600-CW-16 line', 1;

IF (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_cdh
    WHERE md_lenhsanxuat_id = @LSXId AND md_sanpham_id = @RootId AND sl_dat = @Qty) <> 1
   THROW 51004, 'Expected one 20-unit finished-product LSX line', 1;

IF EXISTS (SELECT 1 FROM dbo.md_lenhsanxuat_tosx_cdh
    WHERE md_lenhsanxuat_id = @LSXId AND md_sanpham_id = @RawId)
   THROW 51005, 'The raw product already exists in the LSX; do not double-insert', 1;

IF NOT EXISTS (SELECT 1 FROM dbo.md_sanpham_bom
    WHERE md_sanpham_bom_id = @RootBomId AND md_sanpham_id = @RootId
      AND ngay_hieuluc <= GETDATE())
   THROW 51006, 'Expected finished-product BOM is not effective or has changed', 1;

IF NOT EXISTS (SELECT 1 FROM dbo.md_sanpham_bom
    WHERE md_sanpham_bom_id = @RawBomId AND md_sanpham_id = @RawId
      AND ngay_hieuluc <= GETDATE())
   THROW 51007, 'Expected raw-product BOM is not effective or has changed', 1;

IF (SELECT COUNT_BIG(*) FROM dbo.md_sanpham_bom_vattu
    WHERE md_sanpham_bom_id = @RootBomId AND sanphamId = @RootId
      AND md_sanpham_id = @RawId AND soluong = 1) <> 1
   THROW 51008, 'Finished-product BOM no longer requires exactly one raw unit', 1;

IF @RootBomId <> (
    SELECT TOP(1) md_sanpham_bom_id FROM dbo.md_sanpham_bom
    WHERE md_sanpham_id=@RootId AND ngay_hieuluc<=GETDATE()
    ORDER BY ngay_hieuluc DESC,ngaytao DESC
) OR @RawBomId <> (
    SELECT TOP(1) md_sanpham_bom_id FROM dbo.md_sanpham_bom
    WHERE md_sanpham_id=@RawId AND ngay_hieuluc<=GETDATE()
    ORDER BY ngay_hieuluc DESC,ngaytao DESC
) THROW 51031, 'A newer BOM exists; recalculate the production migration before applying', 1;

IF EXISTS (SELECT 1 FROM dbo.md_lenhsanxuat_tosx_vattu
    WHERE md_lenhsanxuat_id = @LSXId AND sp1 = @RawCode AND sp2 = @RootCode)
   OR EXISTS (SELECT 1 FROM dbo.md_lenhsanxuat_tosx_vattuBackup
    WHERE md_lenhsanxuat_id = @LSXId AND sp1 = @RawCode AND sp2 = @RootCode)
   THROW 51009, 'Raw-product material expansion already exists; stop to avoid duplicates', 1;

IF EXISTS (SELECT 1 FROM dbo.md_lenhsanxuat_tosx_vattu
    WHERE md_lenhsanxuat_id = @LSXId AND md_lenhsanxuat_tosx_id=@RootGroupId
       AND sp1=@RootCode AND sp2=@RootCode)
   OR EXISTS (SELECT 1 FROM dbo.md_lenhsanxuat_tosx_vattuBackup
    WHERE md_lenhsanxuat_id = @LSXId AND md_lenhsanxuat_tosx_id=@RootGroupId
       AND sp1=@RootCode AND sp2=@RootCode)
   THROW 51023, 'Finished-product material expansion exists; stop to avoid duplicates', 1;

DECLARE @Materials table (
    md_sanpham_id varchar(32) NOT NULL PRIMARY KEY,
    material_code nvarchar(80) NOT NULL,
    md_donvitinhsanpham_id varchar(32),
    unit_qty decimal(18,5) NOT NULL,
    additional_qty decimal(18,5) NOT NULL
);

INSERT INTO @Materials (md_sanpham_id,material_code,md_donvitinhsanpham_id,unit_qty,additional_qty)
SELECT bv.md_sanpham_id, sp.ma_sanpham,bv.md_donvitinhsanpham_id,
       CAST(bv.soluong AS decimal(18,5)),
       CAST(bv.soluong * @Qty AS decimal(18,5))
FROM dbo.md_sanpham_bom_vattu bv
JOIN dbo.md_sanpham sp ON sp.md_sanpham_id = bv.md_sanpham_id
WHERE bv.md_sanpham_bom_id = @RawBomId AND bv.sanphamId = @RawId
  AND bv.soluong > 0 AND sp.vattu = 1 AND ISNULL(sp.ban_thanhpham,0)=0;

IF (SELECT COUNT(*) FROM @Materials) <> 6
   THROW 51010, 'Expected exactly six normal raw materials', 1;

DECLARE @RootMaterials table (
    md_sanpham_id varchar(32) NOT NULL PRIMARY KEY,
    material_code nvarchar(80) NOT NULL,
    md_donvitinhsanpham_id varchar(32),
    unit_qty decimal(18,5) NOT NULL,
    additional_qty decimal(18,5) NOT NULL
);

INSERT INTO @RootMaterials (md_sanpham_id,material_code,md_donvitinhsanpham_id,unit_qty,additional_qty)
SELECT bv.md_sanpham_id,sp.ma_sanpham,bv.md_donvitinhsanpham_id,
       CAST(bv.soluong AS decimal(18,5)),
       CAST(bv.soluong * @Qty AS decimal(18,5))
FROM dbo.md_sanpham_bom_vattu bv
JOIN dbo.md_sanpham sp ON sp.md_sanpham_id=bv.md_sanpham_id
WHERE bv.md_sanpham_bom_id=@RootBomId AND bv.sanphamId=@RootId
  AND bv.soluong>0 AND sp.vattu=1 AND ISNULL(sp.ban_thanhpham,0)=0;

IF (SELECT COUNT(*) FROM @RootMaterials)<>18
    THROW 51024, 'Expected exactly 18 direct finished-product materials', 1;

DECLARE @TotalMaterialDelta table (
    md_sanpham_id varchar(32) NOT NULL PRIMARY KEY,
    material_code nvarchar(80) NOT NULL,
    md_donvitinhsanpham_id varchar(32),
    additional_qty decimal(18,5) NOT NULL
);

-- Roll up materials that may occur in both the raw BOM and the finished-product BOM.
INSERT INTO @TotalMaterialDelta
    (md_sanpham_id,material_code,md_donvitinhsanpham_id,additional_qty)
SELECT x.md_sanpham_id,MAX(x.material_code),MAX(x.md_donvitinhsanpham_id),
       SUM(x.additional_qty)
FROM (
    SELECT md_sanpham_id,material_code,md_donvitinhsanpham_id,additional_qty FROM @Materials
    UNION ALL
    SELECT md_sanpham_id,material_code,md_donvitinhsanpham_id,additional_qty FROM @RootMaterials
) x
GROUP BY x.md_sanpham_id;

-- Prevent a same-size but changed BOM from silently altering the repair amount.
-- All 24 codes and quantities are frozen to the verified 2026-12-01 snapshot.
DECLARE @ExpectedMaterialDeltas table (
    material_code nvarchar(80) NOT NULL PRIMARY KEY,
    additional_qty decimal(18,5) NOT NULL
);
INSERT INTO @ExpectedMaterialDeltas (material_code,additional_qty)
VALUES
    (N'001-022',16.36800),
    (N'001-103',297.92400),
    (N'003-002',546.48000),
    (N'003-003',1639.44000),
    (N'003-006',2176.24000),
    (N'003-015',49.65840),
    (N'003-016',56.43440),
    (N'003-017',7.35680),
    (N'003-018',12.87440),
    (N'003-043',1973.70800),
    (N'011-089',120.00000),
    (N'011-092',120.00000),
    (N'011-259',200.00000),
    (N'011-279',80.00000),
    (N'011-326',80.00000),
    (N'011-427',80.00000),
    (N'011-446',80.00000),
    (N'013-112',20.00000),
    (N'001-116',0.54720),
    (N'001-153',1.66000),
    (N'001-157',1.34500),
    (N'001-178',1.66000),
    (N'003-048',2.19300),
    (N'003-365',2.19300);

IF EXISTS (
    SELECT 1 FROM @ExpectedMaterialDeltas e
    FULL OUTER JOIN @TotalMaterialDelta a ON a.material_code=e.material_code
    WHERE e.material_code IS NULL OR a.material_code IS NULL
       OR e.additional_qty<>a.additional_qty
) OR EXISTS (
    SELECT 1 FROM @TotalMaterialDelta GROUP BY material_code HAVING COUNT_BIG(*)>1
) THROW 51036, 'BOM items or amounts differ from verified snapshot; recalculate before applying', 1;

-- Refuse ambiguous existing rows or request items already handed off for procurement.
-- An existing material demand that was approved for purchase cannot be increased safely.
IF EXISTS (
    SELECT 1 FROM dbo.c_nhucauvattu_ycmvt n
    JOIN @TotalMaterialDelta m ON m.md_sanpham_id=n.md_sanpham_id
    WHERE n.c_nhucauvattu_id=@NeedId AND ISNULL(n.sl_duyetmua,0)<>0
) THROW 51037, 'Some affected demand quantities were already approved for purchase', 1;

-- Do not mix BOM units with existing demand or request-line units.
IF EXISTS (
    SELECT 1 FROM @TotalMaterialDelta m
    LEFT JOIN dbo.c_nhucauvattu_ycmvt n
      ON n.c_nhucauvattu_id=@NeedId AND n.md_sanpham_id=m.md_sanpham_id
    LEFT JOIN dbo.c_yeucaumuavt_cdh r
      ON r.c_yeucaumuavt_id=@RequestId AND r.md_sanpham_id=m.md_sanpham_id
    WHERE m.md_donvitinhsanpham_id IS NULL
       OR (n.c_nhucauvattu_ycmvt_id IS NOT NULL AND
            (n.md_donvitinhsanpham_id IS NULL OR n.md_donvitinhsanpham_id<>m.md_donvitinhsanpham_id))
       OR (r.c_yeucaumuavt_cdh_id IS NOT NULL AND
            (r.md_donvitinhsanpham_id IS NULL OR r.md_donvitinhsanpham_id<>m.md_donvitinhsanpham_id))
) THROW 51038, 'Material unit differs between BOM, demand, and purchase request', 1;

IF EXISTS (
    SELECT 1 FROM dbo.c_nhucauvattu_ycmvt n
    JOIN @TotalMaterialDelta m ON m.md_sanpham_id=n.md_sanpham_id
    WHERE n.c_nhucauvattu_id=@NeedId
    GROUP BY n.md_sanpham_id HAVING COUNT_BIG(*)>1
) THROW 51011, 'Duplicated demand lines for the impacted materials', 1;

IF EXISTS (
    SELECT 1 FROM dbo.c_yeucaumuavt_cdh r
    JOIN @TotalMaterialDelta m ON m.md_sanpham_id=r.md_sanpham_id
    WHERE r.c_yeucaumuavt_id=@RequestId
    GROUP BY r.md_sanpham_id HAVING COUNT_BIG(*)>1
) THROW 51012, 'Duplicated draft request lines for the impacted materials', 1;

IF EXISTS (
    SELECT 1 FROM dbo.c_yeucaumuavt_cdh r
    JOIN @TotalMaterialDelta m ON m.md_sanpham_id=r.md_sanpham_id
    WHERE r.c_yeucaumuavt_id=@RequestId AND r.sapxep IS NOT NULL
) THROW 51013, 'Some affected purchase-request lines have already been processed', 1;

IF (SELECT COUNT_BIG(*) FROM dbo.c_nhucauvattu_ycmvt n
    JOIN @TotalMaterialDelta m ON m.md_sanpham_id=n.md_sanpham_id
    WHERE n.c_nhucauvattu_id=@NeedId)<>17
    THROW 51014, 'Expected 17 pre-existing material demands (six raw and eleven direct)', 1;

IF (SELECT COUNT_BIG(*) FROM dbo.c_yeucaumuavt_cdh r
    JOIN @TotalMaterialDelta m ON m.md_sanpham_id=r.md_sanpham_id
    WHERE r.c_yeucaumuavt_id=@RequestId AND r.sapxep IS NULL)<>17
    THROW 51025, 'Expected 17 pre-existing draft request lines', 1;

IF (SELECT COUNT_BIG(*) FROM @TotalMaterialDelta)<>24
    THROW 51026, 'Expected exactly 24 distinct material deltas', 1;

-- Preserve manual request adjustments: only rebase to demand when the baseline matched.
-- A mismatch requires explicit business review, not silent replacement of the request.
IF EXISTS (
    SELECT 1 FROM dbo.c_yeucaumuavt_cdh r
    JOIN @TotalMaterialDelta m ON m.md_sanpham_id=r.md_sanpham_id
    JOIN dbo.c_nhucauvattu_ycmvt n
         ON n.c_nhucauvattu_id=@NeedId AND n.md_sanpham_id=r.md_sanpham_id
    WHERE r.c_yeucaumuavt_id=@RequestId
      AND (n.soluong IS NULL OR
           r.soluong_yeucau<>CAST(ROUND(n.soluong,2) AS decimal(18,2)))
) THROW 51039, 'Existing request quantities differ from demand: investigate before rebasing', 1;

IF (SELECT COUNT_BIG(*) FROM dbo.c_yeucaumuavt_cdh WHERE c_yeucaumuavt_id=@RequestId)<>135
    THROW 51040, 'Draft purchase request no longer has the expected 135 source rows', 1;

-- Do not silently leave conflicting BOMs on the order/plan while patching the LSX.
IF EXISTS (SELECT 1 FROM dbo.c_dongdsdh
           WHERE c_danhsachdathang_id=@OrderId AND md_sanpham_id=@RootId
             AND NULLIF(LTRIM(RTRIM(md_sanpham_bom_id)),N'') IS NOT NULL
             AND md_sanpham_bom_id<>@RootBomId)
   OR EXISTS (SELECT 1 FROM dbo.c_kehoachdathang_dhcpx_cdh
              WHERE c_kehoachdathang_id=@PlanId AND md_sanpham_id=@RootId
                AND NULLIF(LTRIM(RTRIM(md_sanpham_bom_id)),N'') IS NOT NULL
                AND md_sanpham_bom_id<>@RootBomId)
   THROW 51043, 'Order/plan already has a different BOM; do not overwrite implicitly', 1;

IF EXISTS (SELECT 1 FROM dbo.md_lenhsanxuat_tosx_cdh
    WHERE md_lenhsanxuat_id=@LSXId AND md_sanpham_id=@RootId
      AND (NULLIF(LTRIM(RTRIM(bomId)),N'') IS NOT NULL AND bomId<>@RootBomId))
   THROW 51015, 'Finished-product LSX has a different BOM already selected', 1;

SELECT @PO AS source_order, @LSXNo AS source_lsx,
       @RootCode AS finished_product, @Qty AS finished_qty,
       @RawCode AS missing_raw, @Qty AS missing_raw_qty,
       @RequestNo AS existing_draft_request, DB_NAME() AS database_checked,
       CONVERT(nvarchar(128),@@SERVERNAME) AS server_checked;

SELECT m.material_code,m.additional_qty,
       n.soluong AS demand_before,
       CAST(ISNULL(n.soluong,0)+m.additional_qty AS decimal(18,5)) AS demand_after,
       r.soluong_yeucau AS request_before,
       CAST(ROUND(ISNULL(n.soluong,0)+m.additional_qty,2) AS decimal(18,2)) AS request_after,
       CASE WHEN n.c_nhucauvattu_ycmvt_id IS NULL THEN N'CREATE_NEED' ELSE N'UPDATE_NEED' END AS need_action,
       CASE WHEN r.c_yeucaumuavt_cdh_id IS NULL THEN N'CREATE_REQUEST_LINE' ELSE N'UPDATE_REQUEST_LINE' END AS request_action
FROM @TotalMaterialDelta m
LEFT JOIN dbo.c_nhucauvattu_ycmvt n ON n.md_sanpham_id=m.md_sanpham_id
    AND n.c_nhucauvattu_id=@NeedId
LEFT JOIN dbo.c_yeucaumuavt_cdh r ON r.md_sanpham_id=m.md_sanpham_id
    AND r.c_yeucaumuavt_id=@RequestId AND r.sapxep IS NULL
ORDER BY m.material_code;

IF @Apply=0
BEGIN
    PRINT 'PREVIEW ONLY: no changes. After backup and approved review set @Apply=1,';
    PRINT 'set @ConfirmProductionWrite=1 and BOTH exact production database/server names.';
    RETURN;
END;

IF @ConfirmProductionWrite<>1
   OR NULLIF(LTRIM(RTRIM(@ExpectedProductionDatabase)),N'') IS NULL
   OR NULLIF(LTRIM(RTRIM(@ExpectedProductionSqlServer)),N'') IS NULL
   THROW 51016, 'Production sign-off and approved database/server are required', 1;

IF DB_NAME()<>@ExpectedProductionDatabase OR CONVERT(nvarchar(128),@@SERVERNAME)<>@ExpectedProductionSqlServer
   THROW 51017, 'Database/server differs from the approved offline production target. Write refused.', 1;

BEGIN TRY
    BEGIN TRANSACTION;

    -- Correct broken local supplier ONLY for 42-04600-CW-16 and its saved references.
    UPDATE sp SET nhacungung=NULL
    FROM dbo.md_sanpham sp
    WHERE sp.md_sanpham_id=@RootId AND NULLIF(LTRIM(RTRIM(sp.nhacungung)),N'') IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM dbo.md_doitackinhdoanh d
                      WHERE d.md_doitackinhdoanh_id=sp.nhacungung);

    UPDATE li SET md_doitackinhdoanh_id=NULL
    FROM dbo.c_dongdsdh li
    WHERE li.c_danhsachdathang_id=@OrderId AND li.md_sanpham_id=@RootId
      AND NULLIF(LTRIM(RTRIM(li.md_doitackinhdoanh_id)),N'') IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM dbo.md_doitackinhdoanh d
                      WHERE d.md_doitackinhdoanh_id=li.md_doitackinhdoanh_id);

    UPDATE c SET md_doitackinhdoanh_id=NULL
    FROM dbo.c_kehoachdathang_cdhcd c
    WHERE c.c_kehoachdathang_id=@PlanId AND c.md_sanpham_id=@RootId
      AND NULLIF(LTRIM(RTRIM(c.md_doitackinhdoanh_id)),N'') IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM dbo.md_doitackinhdoanh d
                      WHERE d.md_doitackinhdoanh_id=c.md_doitackinhdoanh_id);

    UPDATE li SET md_sanpham_bom_id=@RootBomId
    FROM dbo.c_dongdsdh li
    WHERE li.c_danhsachdathang_id=@OrderId AND li.md_sanpham_id=@RootId
      AND NULLIF(LTRIM(RTRIM(li.md_sanpham_bom_id)),N'') IS NULL;

    UPDATE c SET md_sanpham_bom_id=@RootBomId
    FROM dbo.c_kehoachdathang_dhcpx_cdh c
    WHERE c.c_kehoachdathang_id=@PlanId AND c.md_sanpham_id=@RootId
      AND NULLIF(LTRIM(RTRIM(c.md_sanpham_bom_id)),N'') IS NULL;

    UPDATE c
    SET bomId=CASE WHEN NULLIF(LTRIM(RTRIM(c.bomId)),N'') IS NULL THEN @RootBomId ELSE c.bomId END
    FROM dbo.md_lenhsanxuat_tosx_cdh c
    WHERE c.md_lenhsanxuat_id=@LSXId AND c.md_sanpham_id=@RootId;

    -- Recreate the single BTP/raw line exactly in the existing correct workshop group.
    INSERT INTO dbo.md_lenhsanxuat_tosx_cdh (
       md_lenhsanxuat_tosx_cdh_id,md_lenhsanxuat_id,md_lenhsanxuat_tosx_id,
       md_sanpham_id,md_donvitinhsanpham_id,sp1,macuoi,mathaydoi,mabo,
       sl_dat,sl_chiato,sl_giamhanngach,stt,xuongChinh,xuongPhu,
       bomId,noigiaohang,lsxCT,lsxTen,hoatdong,ngaytao,ngaycapnhat,
       nguoitao,vaitrotao,bophantao,value_nguoitao,value_vaitrotao,value_bophantao
    )
    SELECT REPLACE(CONVERT(varchar(36),NEWID()),'-',''),@LSXId,@GroupId,
       @RawId,raw.md_donvitinhsanpham_id,@RawCode,@RootCode,@RootCode,@RootCode,
       @Qty,@Qty,0,9998,root.phongbanId,raw.phongbanId,
       @RawBomId,existing.noigiaohang,@RawLSX2No,@RawLSX2Donhang,1,GETDATE(),GETDATE(),
       existing.nguoitao,existing.vaitrotao,existing.bophantao,
       existing.value_nguoitao,existing.value_vaitrotao,existing.value_bophantao
    FROM dbo.md_lenhsanxuat_tosx_cdh existing
    JOIN dbo.md_sanpham root ON root.md_sanpham_id=@RootId
    JOIN dbo.md_sanpham raw ON raw.md_sanpham_id=@RawId
    WHERE existing.md_lenhsanxuat_id=@LSXId AND existing.md_sanpham_id=@RootId;
    IF @@ROWCOUNT<>1 THROW 51018, 'Expected one inserted raw LSX line', 1;
    -- The BTP must appear on the production list of its workshop,
    -- not on the parent finished-product LSX2.
    IF (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_cdh
        WHERE md_lenhsanxuat_id=@LSXId AND md_sanpham_id=@RawId
          AND lsxCT=@RawLSX2No AND lsxTen=@RawLSX2Donhang)<>1
        THROW 51050, 'Inserted BTP not connected to its own workshop LSX2', 1;


    INSERT INTO dbo.md_lenhsanxuat_tosx_vattu (
       md_lenhsanxuat_tosx_vattu_id,md_lenhsanxuat_id,md_lenhsanxuat_tosx_id,
       md_sanpham_id,md_donvitinhsanpham_id,sp1,sp2,sp3,
       vattu,laVT,bantp,sl_hanngach,sl_giamhanngach,soluong,hoatdong,ngaytao,ngaycapnhat
    )
    SELECT REPLACE(CONVERT(varchar(36),NEWID()),'-',''),@LSXId,@GroupId,
           m.md_sanpham_id,m.md_donvitinhsanpham_id,@RawCode,@RootCode,@RootCode,
           1,1,0,0,0,m.additional_qty,1,GETDATE(),GETDATE()
    FROM @Materials m;
    IF @@ROWCOUNT<>6 THROW 51019, 'Expected six inserted ToSX material rows', 1;

    INSERT INTO dbo.md_lenhsanxuat_tosx_vattuBackup (
       md_lenhsanxuat_tosx_vattuBackup_id,md_lenhsanxuat_id,md_lenhsanxuat_tosx_id,
       md_donvitinhsanpham_id,vt,sp1,sp2,sp3,soluong,hoatdong,ngaytao,ngaycapnhat
    )
    SELECT REPLACE(CONVERT(varchar(36),NEWID()),'-',''),@LSXId,@GroupId,
           m.md_donvitinhsanpham_id,m.md_sanpham_id,
           @RawCode,@RootCode,@RootCode,m.unit_qty,1,GETDATE(),GETDATE()
    FROM @Materials m;
    IF @@ROWCOUNT<>6 THROW 51020, 'Expected six inserted ToSX backup material rows', 1;

    -- Add the 18 direct VT of the finished product to its own ToSX group.
    INSERT INTO dbo.md_lenhsanxuat_tosx_vattu (
       md_lenhsanxuat_tosx_vattu_id,md_lenhsanxuat_id,md_lenhsanxuat_tosx_id,
       md_sanpham_id,md_donvitinhsanpham_id,sp1,sp2,sp3,
       vattu,laVT,bantp,sl_hanngach,sl_giamhanngach,soluong,hoatdong,ngaytao,ngaycapnhat
    )
    SELECT REPLACE(CONVERT(varchar(36),NEWID()),'-',''),@LSXId,@RootGroupId,
           m.md_sanpham_id,m.md_donvitinhsanpham_id,@RootCode,@RootCode,@RootCode,
           1,1,0,0,0,m.additional_qty,1,GETDATE(),GETDATE()
    FROM @RootMaterials m;
    IF @@ROWCOUNT<>18 THROW 51027, 'Expected 18 direct ToSX material rows', 1;

    INSERT INTO dbo.md_lenhsanxuat_tosx_vattuBackup (
       md_lenhsanxuat_tosx_vattuBackup_id,md_lenhsanxuat_id,md_lenhsanxuat_tosx_id,
       md_donvitinhsanpham_id,vt,sp1,sp2,sp3,soluong,hoatdong,ngaytao,ngaycapnhat
    )
    SELECT REPLACE(CONVERT(varchar(36),NEWID()),'-',''),@LSXId,@RootGroupId,
           m.md_donvitinhsanpham_id,m.md_sanpham_id,@RootCode,@RootCode,@RootCode,
           m.unit_qty,1,GETDATE(),GETDATE()
    FROM @RootMaterials m;
    IF @@ROWCOUNT<>18 THROW 51028, 'Expected 18 direct ToSX backup material rows', 1;

    -- The finished BOM also directly contains the semi-finished child 42-04600-CW.
    -- This BTP line is not a normal raw material and must not be sent to YCM.
    -- The child LSX production line/child raw materials were inserted above.
    INSERT INTO dbo.md_lenhsanxuat_tosx_vattu (
       md_lenhsanxuat_tosx_vattu_id,md_lenhsanxuat_id,md_lenhsanxuat_tosx_id,
       md_sanpham_id,md_donvitinhsanpham_id,sp1,sp2,sp3,
       vattu,laVT,bantp,sl_hanngach,sl_giamhanngach,soluong,hoatdong,ngaytao,ngaycapnhat
    )
    SELECT REPLACE(CONVERT(varchar(36),NEWID()),'-',''),@LSXId,@RootGroupId,
           @RawId,bv.md_donvitinhsanpham_id,@RootCode,@RootCode,@RootCode,
           0,0,1,0,0,CAST(bv.soluong * @Qty AS decimal(18,5)),1,GETDATE(),GETDATE()
    FROM dbo.md_sanpham_bom_vattu bv
    WHERE bv.md_sanpham_bom_id=@RootBomId AND bv.sanphamId=@RootId
      AND bv.md_sanpham_id=@RawId AND bv.soluong=1;
    IF @@ROWCOUNT<>1 THROW 51044, 'Expected one direct semi-finished BOM child in VT', 1;

    INSERT INTO dbo.md_lenhsanxuat_tosx_vattuBackup (
       md_lenhsanxuat_tosx_vattuBackup_id,md_lenhsanxuat_id,md_lenhsanxuat_tosx_id,
       md_donvitinhsanpham_id,vt,sp1,sp2,sp3,soluong,hoatdong,ngaytao,ngaycapnhat
    )
    SELECT REPLACE(CONVERT(varchar(36),NEWID()),'-',''),@LSXId,@RootGroupId,
           bv.md_donvitinhsanpham_id,@RawId,@RootCode,@RootCode,@RootCode,
           CAST(bv.soluong AS decimal(18,5)),1,GETDATE(),GETDATE()
    FROM dbo.md_sanpham_bom_vattu bv
    WHERE bv.md_sanpham_bom_id=@RootBomId AND bv.sanphamId=@RootId
      AND bv.md_sanpham_id=@RawId AND bv.soluong=1;
    IF @@ROWCOUNT<>1 THROW 51045, 'Expected one direct BTP backup unit BOM row', 1;

    -- Add all 24 material deltas to existing demand and create exactly seven new demands.
    UPDATE n
    SET soluong=CAST(ISNULL(n.soluong,0)+m.additional_qty AS decimal(18,5)),ngaycapnhat=GETDATE()
    FROM dbo.c_nhucauvattu_ycmvt n
    JOIN @TotalMaterialDelta m ON m.md_sanpham_id=n.md_sanpham_id
    WHERE n.c_nhucauvattu_id=@NeedId;
    IF @@ROWCOUNT<>17 THROW 51021, 'Expected 17 existing demand lines to be updated', 1;

    INSERT INTO dbo.c_nhucauvattu_ycmvt (
       c_nhucauvattu_ycmvt_id,c_nhucauvattu_id,md_sanpham_id,
       md_donvitinhsanpham_id,soluong,hoatdong,ngaytao,ngaycapnhat,
       nguoitao,vaitrotao,bophantao,value_nguoitao,value_vaitrotao,value_bophantao
    )
    SELECT REPLACE(CONVERT(varchar(36),NEWID()),'-',''),@NeedId,m.md_sanpham_id,
           m.md_donvitinhsanpham_id,m.additional_qty,1,GETDATE(),GETDATE(),
           source.nguoitao,source.vaitrotao,source.bophantao,
           source.value_nguoitao,source.value_vaitrotao,source.value_bophantao
    FROM @TotalMaterialDelta m
    CROSS JOIN (SELECT TOP(1) nguoitao,vaitrotao,bophantao,
                       value_nguoitao,value_vaitrotao,value_bophantao
                FROM dbo.c_nhucauvattu_ycmvt WHERE c_nhucauvattu_id=@NeedId
                ORDER BY c_nhucauvattu_ycmvt_id) AS source
    WHERE NOT EXISTS (SELECT 1 FROM dbo.c_nhucauvattu_ycmvt n
                      WHERE n.c_nhucauvattu_id=@NeedId AND n.md_sanpham_id=m.md_sanpham_id);
    IF @@ROWCOUNT<>7 THROW 51029, 'Expected seven new material demand lines', 1;

    -- Use precise demand for already-existing request lines (do NOT add to rounded old values).
    UPDATE r
    SET soluong_yeucau=CAST(ROUND(n.soluong,2) AS decimal(18,2)),ngaycapnhat=GETDATE()
    FROM dbo.c_yeucaumuavt_cdh r
    JOIN @TotalMaterialDelta m ON m.md_sanpham_id=r.md_sanpham_id
    JOIN dbo.c_nhucauvattu_ycmvt n
         ON n.c_nhucauvattu_id=@NeedId AND n.md_sanpham_id=r.md_sanpham_id
    WHERE r.c_yeucaumuavt_id=@RequestId AND r.sapxep IS NULL;
    IF @@ROWCOUNT<>17 THROW 51022, 'Expected 17 draft request lines to be updated', 1;

    INSERT INTO dbo.c_yeucaumuavt_cdh (
       c_yeucaumuavt_cdh_id,c_yeucaumuavt_id,md_sanpham_id,
       md_donvitinhsanpham_id,soluong_yeucau,hoatdong,ngaytao,ngaycapnhat,
       nguoitao,vaitrotao,bophantao,value_nguoitao,value_vaitrotao,value_bophantao
    )
    SELECT REPLACE(CONVERT(varchar(36),NEWID()),'-',''),@RequestId,m.md_sanpham_id,
           m.md_donvitinhsanpham_id,CAST(ROUND(n.soluong,2) AS decimal(18,2)),
           1,GETDATE(),GETDATE(),
           source.nguoitao,source.vaitrotao,source.bophantao,
           source.value_nguoitao,source.value_vaitrotao,source.value_bophantao
    FROM @TotalMaterialDelta m
    JOIN dbo.c_nhucauvattu_ycmvt n
       ON n.c_nhucauvattu_id=@NeedId AND n.md_sanpham_id=m.md_sanpham_id
    CROSS JOIN (SELECT TOP(1) nguoitao,vaitrotao,bophantao,
                       value_nguoitao,value_vaitrotao,value_bophantao
                FROM dbo.c_yeucaumuavt_cdh WHERE c_yeucaumuavt_id=@RequestId
                ORDER BY c_yeucaumuavt_cdh_id) AS source
    WHERE NOT EXISTS (SELECT 1 FROM dbo.c_yeucaumuavt_cdh r
          WHERE r.c_yeucaumuavt_id=@RequestId AND r.md_sanpham_id=m.md_sanpham_id);
    IF @@ROWCOUNT<>7 THROW 51030, 'Expected seven newly added draft request lines', 1;

    -- Transactional postconditions: fail atomically if any required relation was not created.
    IF (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_cdh
        WHERE md_lenhsanxuat_id=@LSXId AND md_sanpham_id=@RawId
          AND md_lenhsanxuat_tosx_id=@GroupId AND sl_dat=@Qty)<>1
       THROW 51032, 'Postcondition: missing or duplicate raw production line', 1;
    IF (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_vattu
        WHERE md_lenhsanxuat_id=@LSXId AND md_lenhsanxuat_tosx_id=@RootGroupId
          AND sp1=@RootCode AND sp2=@RootCode)<>19
       THROW 51033, 'Postcondition: 18 raw materials + 1 BTP child are incomplete', 1;
    IF (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_vattuBackup
        WHERE md_lenhsanxuat_id=@LSXId AND md_lenhsanxuat_tosx_id=@RootGroupId
          AND sp1=@RootCode AND sp2=@RootCode)<>19
       THROW 51046, 'Postcondition: 19 finished product BOM backups are incomplete', 1;
    IF (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_vattu
        WHERE md_lenhsanxuat_id=@LSXId AND md_lenhsanxuat_tosx_id=@RootGroupId
          AND md_sanpham_id=@RawId AND sp1=@RootCode AND sp2=@RootCode
          AND soluong=@Qty AND bantp=1 AND ISNULL(vattu,0)=0)<>1
       THROW 51047, 'Postcondition: missing or invalid direct semi-finished BTP line', 1;
    IF (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_vattu
        WHERE md_lenhsanxuat_id=@LSXId AND md_lenhsanxuat_tosx_id=@GroupId
          AND sp1=@RawCode AND sp2=@RootCode)<>6
       THROW 51034, 'Postcondition: materials of raw product are incomplete', 1;
    IF EXISTS (
        SELECT 1 FROM @TotalMaterialDelta m
        LEFT JOIN dbo.c_nhucauvattu_ycmvt n ON n.md_sanpham_id=m.md_sanpham_id
           AND n.c_nhucauvattu_id=@NeedId
        LEFT JOIN dbo.c_yeucaumuavt_cdh r ON r.md_sanpham_id=m.md_sanpham_id
           AND r.c_yeucaumuavt_id=@RequestId AND r.sapxep IS NULL
        WHERE n.c_nhucauvattu_ycmvt_id IS NULL OR r.c_yeucaumuavt_cdh_id IS NULL
           OR r.soluong_yeucau<>CAST(ROUND(n.soluong,2) AS decimal(18,2))
    ) THROW 51035, 'Postcondition: material needs and draft request are inconsistent', 1;

    IF (SELECT COUNT_BIG(*) FROM dbo.c_yeucaumuavt_cdh
        WHERE c_yeucaumuavt_id=@RequestId)<>142
       THROW 51041, 'Postcondition: YCM is not exactly 142 rows', 1;

    COMMIT TRANSACTION;
    PRINT 'OFFLINE PRODUCTION REPAIR COMMITTED. Run AFTER verifier and validate both LSX2 screens.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT>0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
