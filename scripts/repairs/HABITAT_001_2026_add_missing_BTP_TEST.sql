/*
HABITAT LSX/00385/26 - restore exactly ONE direct BOM child
  42-04600-CW-16 (20 finished goods)
    -> 42-04600-CW (20 semi-finished goods, BOM unit qty = 1).
All other 18 direct raw materials and 6 BTP child materials are already present.
User confirmed this SQL connection is TEST on 2026-12-01.
PREVIEW ONLY by default. Requires an explicit @Apply switch for TEST execution.
*/
SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @Apply bit = 0;
DECLARE @ExpectedPO nvarchar(150)=N'001/HABITAT HOME DECOR-26';
DECLARE @ExpectedLSX nvarchar(60)=N'LSX/00385/26';
DECLARE @FinishedCode nvarchar(80)=N'42-04600-CW-16';
DECLARE @BTPCode nvarchar(80)=N'42-04600-CW';
DECLARE @FinishedBom varchar(32)='9A6AA69298D744469182ECF27DB48879';
DECLARE @BTPBom varchar(32)='DF2966792368444FBB44F97972AEF2E4';
DECLARE @Qty decimal(18,5)=20.00000;
DECLARE @LSXId varchar(32),@FinishedId varchar(32),@BTPId varchar(32),
        @RootGroup varchar(32),@BTPGroup varchar(32),@UnitId varchar(32),
        @BomUnitQty decimal(18,5),@BTPRowQty decimal(18,5);

SELECT @LSXId=md_lenhsanxuat_id FROM dbo.md_lenhsanxuat
 WHERE sochungtu=@ExpectedLSX AND donhang_thamchieu=@ExpectedPO;
SELECT @FinishedId=md_sanpham_id FROM dbo.md_sanpham WHERE ma_sanpham=@FinishedCode;
SELECT @BTPId=md_sanpham_id FROM dbo.md_sanpham WHERE ma_sanpham=@BTPCode;
IF @LSXId IS NULL OR @FinishedId IS NULL OR @BTPId IS NULL
    THROW 51501,'Expected HABITAT order / products were not found',1;
IF (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat
    WHERE sochungtu=@ExpectedLSX AND donhang_thamchieu=@ExpectedPO)<>1
    THROW 51502,'Expected exactly one HABITAT LSX',1;
IF NOT EXISTS (
    SELECT 1 FROM dbo.md_sanpham WHERE md_sanpham_id=@BTPId
      AND ban_thanhpham=1 AND ISNULL(vattu,0)=0
) THROW 51503,'BOM child product must be semi-finished, not a normal material',1;

SELECT @UnitId=bv.md_donvitinhsanpham_id,@BomUnitQty=bv.soluong
FROM dbo.md_sanpham_bom_vattu bv
WHERE bv.md_sanpham_bom_id=@FinishedBom AND bv.sanphamId=@FinishedId
  AND bv.md_sanpham_id=@BTPId;
IF (SELECT COUNT_BIG(*) FROM dbo.md_sanpham_bom_vattu
    WHERE md_sanpham_bom_id=@FinishedBom AND sanphamId=@FinishedId
    AND md_sanpham_id=@BTPId AND soluong=1)<>1
    THROW 51504,'The exact 1-to-1 BTP line is not in the expected finished BOM',1;
IF @UnitId IS NULL OR @BomUnitQty<>1
    OR @UnitId<>(SELECT md_donvitinhsanpham_id FROM dbo.md_sanpham WHERE md_sanpham_id=@BTPId)
    THROW 51505,'BTP unit differs between BOM and product master',1;
IF NOT EXISTS (
    SELECT 1 FROM dbo.md_sanpham_bom
    WHERE md_sanpham_bom_id=@FinishedBom AND md_sanpham_id=@FinishedId
      AND ngay_hieuluc<=GETDATE()
) OR NOT EXISTS (
    SELECT 1 FROM dbo.md_sanpham_bom
    WHERE md_sanpham_bom_id=@BTPBom AND md_sanpham_id=@BTPId
      AND ngay_hieuluc<=GETDATE()
) THROW 51506,'Expected effective BOM versions are missing',1;

SELECT @RootGroup=md_lenhsanxuat_tosx_id
FROM dbo.md_lenhsanxuat_tosx_cdh
WHERE md_lenhsanxuat_id=@LSXId AND md_sanpham_id=@FinishedId
  AND sl_dat=@Qty AND bomId=@FinishedBom;
SELECT @BTPGroup=md_lenhsanxuat_tosx_id
FROM dbo.md_lenhsanxuat_tosx_cdh
WHERE md_lenhsanxuat_id=@LSXId AND md_sanpham_id=@BTPId
  AND sl_dat=@Qty AND bomId=@BTPBom;
IF @RootGroup IS NULL OR @BTPGroup IS NULL OR @RootGroup=@BTPGroup
  OR (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_cdh
      WHERE md_lenhsanxuat_id=@LSXId AND md_sanpham_id=@FinishedId)<>1
  OR (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_cdh
      WHERE md_lenhsanxuat_id=@LSXId AND md_sanpham_id=@BTPId)<>1
  OR NOT EXISTS (SELECT 1 FROM dbo.md_lenhsanxuat_tosx
     WHERE md_lenhsanxuat_tosx_id=@RootGroup AND md_lenhsanxuat_id=@LSXId AND stt=9999)
  OR NOT EXISTS (SELECT 1 FROM dbo.md_lenhsanxuat_tosx
     WHERE md_lenhsanxuat_tosx_id=@BTPGroup AND md_lenhsanxuat_id=@LSXId AND stt=9998)
  THROW 51507,'Finished/BTP production lines or workshop group mapping differs',1;

-- 18 direct raw material rows and 6 child BTP material rows must already exist.
IF (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_vattu
    WHERE md_lenhsanxuat_id=@LSXId AND md_lenhsanxuat_tosx_id=@RootGroup
       AND sp1=@FinishedCode AND sp2=@FinishedCode)<>18
 OR (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_vattuBackup
    WHERE md_lenhsanxuat_id=@LSXId AND md_lenhsanxuat_tosx_id=@RootGroup
       AND sp1=@FinishedCode AND sp2=@FinishedCode)<>18
 OR (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_vattu
    WHERE md_lenhsanxuat_id=@LSXId AND md_lenhsanxuat_tosx_id=@BTPGroup
       AND sp1=@BTPCode AND sp2=@FinishedCode)<>6
 OR (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_vattuBackup
    WHERE md_lenhsanxuat_id=@LSXId AND md_lenhsanxuat_tosx_id=@BTPGroup
       AND sp1=@BTPCode AND sp2=@FinishedCode)<>6
 THROW 51508,'Existing 18+6 material/backup rows changed; do not insert BTP',1;
IF EXISTS (
  SELECT 1 FROM dbo.md_lenhsanxuat_tosx_vattu
  WHERE md_lenhsanxuat_id=@LSXId AND md_sanpham_id=@BTPId AND sp2=@FinishedCode
) OR EXISTS (
  SELECT 1 FROM dbo.md_lenhsanxuat_tosx_vattuBackup
  WHERE md_lenhsanxuat_id=@LSXId AND vt=@BTPId AND sp2=@FinishedCode
) THROW 51509,'BTP already exists in the finished-product material expansion',1;

-- BTP is manufactured. This row must NOT also be added to c_nhucauvattu/YCM.
SET @BTPRowQty=@BomUnitQty * @Qty;
SELECT N'PREVIEW' AS action,DB_NAME() AS target_database,@ExpectedPO AS PO,@ExpectedLSX AS LSX,
       @FinishedCode AS finished_code,@BTPCode AS child_BTP_code,
       @RootGroup AS parent_workshop,@BTPGroup AS BTP_workshop,
       @BomUnitQty AS BOM_unit_quantity,@BTPRowQty AS required_BTP_quantity,
       @UnitId AS BTP_unit_id,@Apply AS apply_switch;

IF @Apply=0
BEGIN
  PRINT 'PREVIEW ONLY - no changes. For explicit TEST apply, set @Apply=1.';
  RETURN;
END;

BEGIN TRY
  BEGIN TRANSACTION;

  -- Lock the precise parent material group so concurrent insertions cannot race.
  IF EXISTS (
    SELECT 1 FROM dbo.md_lenhsanxuat_tosx_vattu WITH(UPDLOCK,HOLDLOCK)
    WHERE md_lenhsanxuat_id=@LSXId AND md_sanpham_id=@BTPId AND sp2=@FinishedCode
  ) OR EXISTS (
    SELECT 1 FROM dbo.md_lenhsanxuat_tosx_vattuBackup WITH(UPDLOCK,HOLDLOCK)
    WHERE md_lenhsanxuat_id=@LSXId AND vt=@BTPId AND sp2=@FinishedCode
  ) THROW 51510,'BTP inserted concurrently; cancel duplicate insertion',1;

  INSERT INTO dbo.md_lenhsanxuat_tosx_vattu (
    md_lenhsanxuat_tosx_vattu_id,md_lenhsanxuat_id,md_lenhsanxuat_tosx_id,
    md_sanpham_id,md_donvitinhsanpham_id,sp1,sp2,sp3,
    vattu,laVT,bantp,soluong,sl_hanngach,sl_giamhanngach,hoatdong,ngaytao,ngaycapnhat
  )
  VALUES (
    REPLACE(CONVERT(varchar(36),NEWID()),'-',''),@LSXId,@RootGroup,
    @BTPId,@UnitId,@FinishedCode,@FinishedCode,@FinishedCode,
    0,0,1,@BTPRowQty,0,0,1,GETDATE(),GETDATE()
  );
  IF @@ROWCOUNT<>1 THROW 51511,'Could not create the one expected BTP material row',1;

  INSERT INTO dbo.md_lenhsanxuat_tosx_vattuBackup (
    md_lenhsanxuat_tosx_vattuBackup_id,md_lenhsanxuat_id,md_lenhsanxuat_tosx_id,
    md_donvitinhsanpham_id,vt,sp1,sp2,sp3,soluong,hoatdong,ngaytao,ngaycapnhat
  )
  VALUES (
    REPLACE(CONVERT(varchar(36),NEWID()),'-',''),@LSXId,@RootGroup,
    @UnitId,@BTPId,@FinishedCode,@FinishedCode,@FinishedCode,
    @BomUnitQty,1,GETDATE(),GETDATE()
  );
  IF @@ROWCOUNT<>1 THROW 51512,'Could not create the one BTP backup BOM row',1;

  -- One more parent group row (18 + BTP), six child-group materials untouched.
  IF (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_vattu
      WHERE md_lenhsanxuat_id=@LSXId AND md_lenhsanxuat_tosx_id=@RootGroup
        AND sp1=@FinishedCode AND sp2=@FinishedCode)<>19
    OR (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_vattuBackup
      WHERE md_lenhsanxuat_id=@LSXId AND md_lenhsanxuat_tosx_id=@RootGroup
        AND sp1=@FinishedCode AND sp2=@FinishedCode)<>19
    OR (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_vattu
      WHERE md_lenhsanxuat_id=@LSXId AND md_lenhsanxuat_tosx_id=@BTPGroup
        AND sp1=@BTPCode AND sp2=@FinishedCode)<>6
    OR (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_vattuBackup
      WHERE md_lenhsanxuat_id=@LSXId AND md_lenhsanxuat_tosx_id=@BTPGroup
        AND sp1=@BTPCode AND sp2=@FinishedCode)<>6
    THROW 51513,'Postconditions failed on finished/BTP BOM expansion',1;

  IF (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_vattu
     WHERE md_lenhsanxuat_id=@LSXId AND md_lenhsanxuat_tosx_id=@RootGroup
       AND md_sanpham_id=@BTPId AND sp1=@FinishedCode
       AND sp2=@FinishedCode AND sp3=@FinishedCode
       AND soluong=@BTPRowQty AND bantp=1 AND ISNULL(vattu,0)=0)<>1
    OR (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_vattuBackup
     WHERE md_lenhsanxuat_id=@LSXId AND md_lenhsanxuat_tosx_id=@RootGroup
       AND vt=@BTPId AND sp1=@FinishedCode AND sp2=@FinishedCode
       AND sp3=@FinishedCode AND soluong=@BomUnitQty)<>1
    THROW 51514,'New BTP qty/classification or backup unit qty does not match BOM',1;

  SELECT N'HABITAT_BTP_PARENT_TEST_COMMITTED' AS result,
         @FinishedCode AS parent,@BTPCode AS BTP,@BTPRowQty AS required_qty,
         @BomUnitQty AS backup_unit_qty,19 AS finished_group_rows,6 AS BTP_child_materials;
  COMMIT TRANSACTION;
END TRY
BEGIN CATCH
  IF @@TRANCOUNT>0 ROLLBACK TRANSACTION;
  THROW;
END CATCH;
