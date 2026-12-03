/*
HABITAT 001: correct wrong workshop assignment for repaired BTP.
Original finished 42-04600-CW-16 -> LSX/00839/26 / Hoan Thien 2.
BTP child         42-04600-CW    -> LSX/00838/26 / Duc Rot.
Existing previous repair erroneously inherited the finished child's lsxCT.
This repairs exactly one row of dbo.md_lenhsanxuat_tosx_cdh.
No changes to BOM, VT, backup, YCM, stock transactions or parent LSX.
PREVIEW default; apply only on user-confirmed TEST DB using @Apply=1.
*/
SET NOCOUNT ON;
SET XACT_ABORT ON;
DECLARE @Apply bit = 0;
DECLARE @PO nvarchar(150)=N'001/HABITAT HOME DECOR-26';
DECLARE @LegacyLSX nvarchar(60)=N'LSX/00385/26';
DECLARE @RootCode nvarchar(80)=N'42-04600-CW-16';
DECLARE @BTPCode nvarchar(80)=N'42-04600-CW';
DECLARE @ParentLSX2 nvarchar(60)=N'LSX/00839/26';
DECLARE @BtpLSX2 nvarchar(60)=N'LSX/00838/26';
DECLARE @PlanId varchar(32)='bc3edf77e4e840cab3fb753f617fb117';
DECLARE @RawBom varchar(32)='DF2966792368444FBB44F97972AEF2E4';
DECLARE @OrderId varchar(32),@L varchar(32),@RootId varchar(32),@RawId varchar(32),
        @RootGroup varchar(32),@RawGroup varchar(32),@TargetName nvarchar(250),
        @TargetID varchar(32),@RawCdh varchar(32);
SELECT @OrderId=c_danhsachdathang_id FROM dbo.c_danhsachdathang WHERE so_po=@PO;
SELECT @L=md_lenhsanxuat_id FROM dbo.md_lenhsanxuat
  WHERE sochungtu=@LegacyLSX AND donhang_thamchieu=@PO;
SELECT @RootId=md_sanpham_id FROM dbo.md_sanpham WHERE ma_sanpham=@RootCode;
SELECT @RawId=md_sanpham_id FROM dbo.md_sanpham WHERE ma_sanpham=@BTPCode;
IF @OrderId IS NULL OR @L IS NULL OR @RootId IS NULL OR @RawId IS NULL
  THROW 51601,'Order, LSX or product lookup failed',1;
IF (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat WHERE sochungtu=@LegacyLSX AND donhang_thamchieu=@PO)<>1
  THROW 51602,'Expected exactly one source LSX',1;
IF (SELECT COUNT_BIG(*) FROM dbo.c_kehoachdathang WHERE c_kehoachdathang_id=@PlanId AND c_danhsachdathang_id=@OrderId)<>1
  THROW 51603,'Plan does not belong to this order',1;
SELECT @RawGroup=c.md_lenhsanxuat_tosx_id,@RawCdh=c.md_lenhsanxuat_tosx_cdh_id
FROM dbo.md_lenhsanxuat_tosx_cdh c
WHERE c.md_lenhsanxuat_id=@L AND c.md_sanpham_id=@RawId AND c.sl_dat=20;
SELECT @RootGroup=c.md_lenhsanxuat_tosx_id
FROM dbo.md_lenhsanxuat_tosx_cdh c
WHERE c.md_lenhsanxuat_id=@L AND c.md_sanpham_id=@RootId AND c.sl_dat=20;
IF @RawGroup IS NULL OR @RootGroup IS NULL OR @RawGroup=@RootGroup
 OR (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_cdh WHERE md_lenhsanxuat_id=@L AND md_sanpham_id=@RawId)<>1
 OR (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_cdh WHERE md_lenhsanxuat_id=@L AND md_sanpham_id=@RootId)<>1
  THROW 51604,'BTP or finished-product workshop lines not unique',1;

-- The BTP's actual department must match LSX/00838, not LSX/00839.
IF (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat2 l
    JOIN dbo.md_lenhsanxuat_tosx g
      ON g.xuongChinh=l.xuongChinh AND g.xuongPhu=l.xuongPhu
    WHERE l.sochungtu=@BtpLSX2 AND l.c_danhsachdathang_id=@OrderId
      AND l.c_kehoachdathang_id=@PlanId
      AND g.md_lenhsanxuat_tosx_id=@RawGroup AND g.md_lenhsanxuat_id=@L
      AND g.stt=9998)<>1
  THROW 51605,'Target BTP LSX2 does not match the actual workshop',1;
IF (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat2 l
    JOIN dbo.md_lenhsanxuat_tosx g
      ON g.xuongChinh=l.xuongChinh AND g.xuongPhu=l.xuongPhu
    WHERE l.sochungtu=@ParentLSX2 AND l.c_danhsachdathang_id=@OrderId
      AND l.c_kehoachdathang_id=@PlanId
      AND g.md_lenhsanxuat_tosx_id=@RootGroup AND g.md_lenhsanxuat_id=@L
      AND g.stt=9999)<>1
  THROW 51606,'Finished-product LSX2 does not match finished workshop',1;
IF (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_cdh
    WHERE md_lenhsanxuat_id=@L AND md_sanpham_id=@RootId
      AND lsxCT=@ParentLSX2 AND sl_chiato=20)<>1
  THROW 51607,'The finished parent should remain LSX/00839 x20',1;
IF (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_cdh
    WHERE md_lenhsanxuat_id=@L AND md_sanpham_id=@RawId
      AND lsxCT=@ParentLSX2 AND bomId=@RawBom AND sl_chiato=20)<>1
  THROW 51608,'The exact mislinked BTP row was not found: do not modify other rows',1;
IF (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_vattu WHERE md_lenhsanxuat_id=@L)<>390
 OR (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_vattuBackup WHERE md_lenhsanxuat_id=@L)<>390
  THROW 51609,'The restored 390 VT / 390 backup baseline changed',1;
IF (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_cdh WHERE lsxCT=@BtpLSX2)<>6
 OR (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_cdh WHERE lsxCT=@ParentLSX2)<>8
  THROW 51610,'Current workshop LSX2 line counts differ from verified 6 / 8 baseline',1;
SELECT @TargetID=md_lenhsanxuat2_id,@TargetName=donhang FROM dbo.md_lenhsanxuat2
WHERE sochungtu=@BtpLSX2 AND c_kehoachdathang_id=@PlanId AND c_danhsachdathang_id=@OrderId;
IF @TargetID IS NULL OR NULLIF(LTRIM(RTRIM(@TargetName)),N'') IS NULL
  THROW 51611,'Invalid target LSX2 metadata',1;
IF (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat2 WHERE sochungtu=@BtpLSX2)<>1
  THROW 51612,'Target LSX2 document not unique',1;

SELECT N'PREVIEW' AS mode,@PO AS order_no,@LegacyLSX AS parent_lsx,
       @BTPCode AS BTP_product,@ParentLSX2 AS existing_wrong_lsxCT,
       @BtpLSX2 AS correct_lsxCT,@TargetName AS correct_lsxTen,
       20 AS quantity,@Apply AS apply_switch;

IF @Apply=0 RETURN;

BEGIN TRY
  BEGIN TRANSACTION;

  UPDATE c SET lsxCT=@BtpLSX2,lsxTen=@TargetName,ngaycapnhat=GETDATE()
  FROM dbo.md_lenhsanxuat_tosx_cdh c WITH(UPDLOCK,HOLDLOCK)
  WHERE c.md_lenhsanxuat_tosx_cdh_id=@RawCdh
    AND c.md_lenhsanxuat_id=@L AND c.md_sanpham_id=@RawId
    AND c.lsxCT=@ParentLSX2;
  IF @@ROWCOUNT<>1 THROW 51613,'Expected exactly one BTP row update',1;

  IF (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_cdh
      WHERE md_lenhsanxuat_id=@L AND md_sanpham_id=@RawId
        AND lsxCT=@BtpLSX2 AND lsxTen=@TargetName AND sl_chiato=20)<>1
    THROW 51614,'BTP row after update does not match new LSX2',1;

  IF (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_cdh WHERE lsxCT=@BtpLSX2)<>7
    OR (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_cdh WHERE lsxCT=@ParentLSX2)<>7
    THROW 51615,'After-update workshop row counts do not match 7 / 7',1;

  -- Exact SELECT/FROM/WHERE semantics of MD_01_LenhSanXuatKHDHTC.
  IF (SELECT SUM(c.sl_chiato - ISNULL(c.sl_chiato2,0)
        - ISNULL(c.sl_datncc,0) - ISNULL(c.sl_datncc2,0))
      FROM dbo.md_lenhsanxuat_tosx_cdh c
      JOIN dbo.md_lenhsanxuat2 l ON l.sochungtu=c.lsxCT
      WHERE l.md_lenhsanxuat2_id=@TargetID AND c.md_sanpham_id=@RawId)<>20
    THROW 51616,'KHDHTC query for LSX/00838 does not show BTP qty 20',1;
  IF EXISTS (SELECT 1 FROM dbo.md_lenhsanxuat_tosx_cdh c
      WHERE c.md_lenhsanxuat_id=@L AND c.md_sanpham_id=@RootId AND c.lsxCT<>@ParentLSX2)
    THROW 51617,'Finished product LSX/00839 was changed unexpectedly',1;

  -- The six BTP child raw materials must now join through their actual LSX2.
  IF (SELECT COUNT(DISTINCT vt.md_lenhsanxuat_tosx_vattu_id)
      FROM dbo.md_lenhsanxuat_tosx_vattu vt
      JOIN dbo.md_lenhsanxuat_tosx_cdh c
        ON vt.sp2=c.macuoi AND vt.sp3=c.mathaydoi
        AND vt.md_lenhsanxuat_tosx_id=c.md_lenhsanxuat_tosx_id
      JOIN dbo.md_sanpham sp ON sp.md_sanpham_id=c.md_sanpham_id
      JOIN dbo.md_lenhsanxuat2 l ON l.sochungtu=c.lsxCT
      WHERE vt.md_lenhsanxuat_id=@L AND vt.sp1=@BTPCode AND vt.sp2=@RootCode
        AND sp.md_sanpham_id=@RawId AND l.md_lenhsanxuat2_id=@TargetID)<>6
    THROW 51618,'BTP six materials are not linked to LSX2/00838',1;

  COMMIT TRANSACTION;
  SELECT N'BTP_LSXCT_CORRECTED_COMMITTED' AS result,@BTPCode AS BTP_product,
         @BtpLSX2 AS linked_lsx2,7 AS workshop_00838_rows,
         7 AS workshop_00839_rows,390 AS unchanged_VT,390 AS unchanged_backup;
END TRY
BEGIN CATCH
  IF @@TRANCOUNT>0 ROLLBACK TRANSACTION;
  THROW;
END CATCH;
