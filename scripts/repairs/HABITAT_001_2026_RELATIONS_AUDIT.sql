/*
HABITAT 001 read-only 4-table relationship audit.
Report: header -> workshop -> LSX product lines -> material rows and material backup.
All statements are SELECT. Compatible with SQL Server 2017+.
*/
SET NOCOUNT ON;
DECLARE @PO nvarchar(150)=N'001/HABITAT HOME DECOR-26';
DECLARE @LSXNo nvarchar(60)=N'LSX/00385/26';
DECLARE @RootCode nvarchar(80)=N'42-04600-CW-16';
DECLARE @RawCode nvarchar(80)=N'42-04600-CW';
DECLARE @RootBomId varchar(32)='9A6AA69298D744469182ECF27DB48879';
DECLARE @RawBomId varchar(32)='DF2966792368444FBB44F97972AEF2E4';
DECLARE @OrderId varchar(32)=(SELECT TOP(1) c_danhsachdathang_id FROM dbo.c_danhsachdathang WHERE so_po=@PO);
DECLARE @LSXId varchar(32)=(SELECT TOP(1) md_lenhsanxuat_id FROM dbo.md_lenhsanxuat WHERE sochungtu=@LSXNo AND donhang_thamchieu=@PO);
DECLARE @RootId varchar(32)=(SELECT TOP(1) md_sanpham_id FROM dbo.md_sanpham WHERE ma_sanpham=@RootCode);
DECLARE @RawId varchar(32)=(SELECT TOP(1) md_sanpham_id FROM dbo.md_sanpham WHERE ma_sanpham=@RawCode);
IF @OrderId IS NULL OR @LSXId IS NULL OR @RootId IS NULL OR @RawId IS NULL THROW 51110,'HABITAT target not found',1;

/* 0: Entire LSX / four-table counts with independent CDH count */
SELECT N'OVERALL' AS check_type, DB_NAME() AS database_name, h.sochungtu, h.md_trangthai_id AS lsx_state,
  (SELECT COUNT_BIG(*) FROM dbo.c_dongdsdh d WHERE d.c_danhsachdathang_id=@OrderId) AS po_lines,
  (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx g WHERE g.md_lenhsanxuat_id=@LSXId) AS groups_total,
  (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_cdh c WHERE c.md_lenhsanxuat_id=@LSXId) AS lsx_product_lines,
  (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_vattu v WHERE v.md_lenhsanxuat_id=@LSXId) AS material_lines,
  (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_vattuBackup b WHERE b.md_lenhsanxuat_id=@LSXId) AS backup_lines,
  (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_vattu v WHERE v.md_lenhsanxuat_id=@LSXId AND v.sp1=@RootCode AND v.sp2=@RootCode) AS direct_materials,
  (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_vattu v WHERE v.md_lenhsanxuat_id=@LSXId AND v.sp1=@RawCode AND v.sp2=@RootCode) AS raw_materials
FROM dbo.md_lenhsanxuat h WHERE h.md_lenhsanxuat_id=@LSXId;

/* 1: Every workshop/group under header; lines and material expansion */
SELECT g.md_lenhsanxuat_tosx_id AS group_id, g.stt, g.ma_to, g.xuongChinh, g.xuongPhu,
  (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_cdh c WHERE c.md_lenhsanxuat_tosx_id=g.md_lenhsanxuat_tosx_id AND c.md_lenhsanxuat_id=@LSXId) AS cdh_lines,
  (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_vattu v WHERE v.md_lenhsanxuat_tosx_id=g.md_lenhsanxuat_tosx_id AND v.md_lenhsanxuat_id=@LSXId) AS vt_lines,
  (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_vattuBackup b WHERE b.md_lenhsanxuat_tosx_id=g.md_lenhsanxuat_tosx_id AND b.md_lenhsanxuat_id=@LSXId) AS backup_lines
FROM dbo.md_lenhsanxuat_tosx g WHERE g.md_lenhsanxuat_id=@LSXId ORDER BY g.stt,g.ma_to,g.md_lenhsanxuat_tosx_id;

/* 2: Parent/group FK-like structural violations in all three children */
SELECT 'CDH_MISSING_GROUP' AS finding, c.md_lenhsanxuat_tosx_cdh_id AS row_id, c.md_lenhsanxuat_tosx_id AS group_id, c.sp1,c.macuoi AS sp2,
       sp.ma_sanpham AS material_code
FROM dbo.md_lenhsanxuat_tosx_cdh c
LEFT JOIN dbo.md_lenhsanxuat_tosx g ON g.md_lenhsanxuat_tosx_id=c.md_lenhsanxuat_tosx_id AND g.md_lenhsanxuat_id=c.md_lenhsanxuat_id
LEFT JOIN dbo.md_sanpham sp ON sp.md_sanpham_id=c.md_sanpham_id
WHERE c.md_lenhsanxuat_id=@LSXId AND (g.md_lenhsanxuat_tosx_id IS NULL OR sp.md_sanpham_id IS NULL)
UNION ALL
SELECT 'VT_MISSING_GROUP_OR_ITEM',v.md_lenhsanxuat_tosx_vattu_id,v.md_lenhsanxuat_tosx_id,v.sp1,v.sp2,sp.ma_sanpham
FROM dbo.md_lenhsanxuat_tosx_vattu v
LEFT JOIN dbo.md_lenhsanxuat_tosx g ON g.md_lenhsanxuat_tosx_id=v.md_lenhsanxuat_tosx_id AND g.md_lenhsanxuat_id=v.md_lenhsanxuat_id
LEFT JOIN dbo.md_sanpham sp ON sp.md_sanpham_id=v.md_sanpham_id
WHERE v.md_lenhsanxuat_id=@LSXId AND (g.md_lenhsanxuat_tosx_id IS NULL OR sp.md_sanpham_id IS NULL)
UNION ALL
SELECT 'BACKUP_MISSING_GROUP_OR_ITEM',b.md_lenhsanxuat_tosx_vattuBackup_id,b.md_lenhsanxuat_tosx_id,b.sp1,b.sp2,sp.ma_sanpham
FROM dbo.md_lenhsanxuat_tosx_vattuBackup b
LEFT JOIN dbo.md_lenhsanxuat_tosx g ON g.md_lenhsanxuat_tosx_id=b.md_lenhsanxuat_tosx_id AND g.md_lenhsanxuat_id=b.md_lenhsanxuat_id
LEFT JOIN dbo.md_sanpham sp ON sp.md_sanpham_id=b.vt
WHERE b.md_lenhsanxuat_id=@LSXId AND (g.md_lenhsanxuat_tosx_id IS NULL OR sp.md_sanpham_id IS NULL);

/* 3: Special repaired BTP and finished product LSX line and both group memberships */
SELECT p.ma_sanpham AS product, c.md_lenhsanxuat_tosx_cdh_id AS line_id, c.md_lenhsanxuat_tosx_id AS group_id,
  g.stt AS group_stt,g.xuongChinh,g.xuongPhu, c.sl_dat,c.sl_chiato,c.sl_tinhvattu, c.bomId,c.noigiaohang,
  c.sp1,c.macuoi,c.mathaydoi,c.mabo
FROM dbo.md_lenhsanxuat_tosx_cdh c
JOIN dbo.md_sanpham p ON p.md_sanpham_id=c.md_sanpham_id
LEFT JOIN dbo.md_lenhsanxuat_tosx g ON g.md_lenhsanxuat_tosx_id=c.md_lenhsanxuat_tosx_id
WHERE c.md_lenhsanxuat_id=@LSXId AND c.md_sanpham_id IN (@RootId,@RawId)
ORDER BY p.ma_sanpham,c.md_lenhsanxuat_tosx_cdh_id;

/* 4: 43 order product lines vs LSX product trace by direct product ID (not a 1:1 assumption) */
SELECT d.md_sanpham_id,p.ma_sanpham,
  COUNT_BIG(*) AS po_rows, SUM(CONVERT(decimal(22,5),ISNULL(d.sl_dathang,0))) AS po_qty,
  (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_cdh c WHERE c.md_lenhsanxuat_id=@LSXId AND c.md_sanpham_id=d.md_sanpham_id) AS lsx_direct_rows,
  (SELECT SUM(CONVERT(decimal(22,5),ISNULL(c.sl_dat,0))) FROM dbo.md_lenhsanxuat_tosx_cdh c WHERE c.md_lenhsanxuat_id=@LSXId AND c.md_sanpham_id=d.md_sanpham_id) AS lsx_direct_qty
FROM dbo.c_dongdsdh d JOIN dbo.md_sanpham p ON p.md_sanpham_id=d.md_sanpham_id
WHERE d.c_danhsachdathang_id=@OrderId
GROUP BY d.md_sanpham_id,p.ma_sanpham
ORDER BY p.ma_sanpham;

/* 5: Full LSX material and backup keys match by group+ancestry+material+UOM.
   Distinguish count mismatches from harmless differences in quantities (VT total vs backup unit).
*/
WITH M AS (
 SELECT md_lenhsanxuat_tosx_id,md_sanpham_id AS product_id,md_donvitinhsanpham_id AS unit_id,
        ISNULL(sp1,N'') AS sp1,ISNULL(sp2,N'') AS sp2,ISNULL(sp3,N'') AS sp3,
        COUNT_BIG(*) AS count_m, SUM(CONVERT(decimal(22,5),ISNULL(soluong,0))) AS qty_m
 FROM dbo.md_lenhsanxuat_tosx_vattu
 WHERE md_lenhsanxuat_id=@LSXId
 GROUP BY md_lenhsanxuat_tosx_id,md_sanpham_id,md_donvitinhsanpham_id,ISNULL(sp1,N''),ISNULL(sp2,N''),ISNULL(sp3,N'')
), B AS (
 SELECT md_lenhsanxuat_tosx_id,vt AS product_id,md_donvitinhsanpham_id AS unit_id,
        ISNULL(sp1,N'') AS sp1,ISNULL(sp2,N'') AS sp2,ISNULL(sp3,N'') AS sp3,
        COUNT_BIG(*) AS count_b, SUM(CONVERT(decimal(22,5),ISNULL(soluong,0))) AS qty_b
 FROM dbo.md_lenhsanxuat_tosx_vattuBackup
 WHERE md_lenhsanxuat_id=@LSXId
 GROUP BY md_lenhsanxuat_tosx_id,vt,md_donvitinhsanpham_id,ISNULL(sp1,N''),ISNULL(sp2,N''),ISNULL(sp3,N'')
)
SELECT COALESCE(m.md_lenhsanxuat_tosx_id,b.md_lenhsanxuat_tosx_id) AS group_id,
 COALESCE(m.sp1,b.sp1) AS sp1,COALESCE(m.sp2,b.sp2) AS sp2,COALESCE(m.sp3,b.sp3) AS sp3,
 COALESCE(p.ma_sanpham,N'<MISSING>') AS material_code,
 m.count_m,b.count_b,m.qty_m,b.qty_b,
 CASE WHEN m.count_m IS NULL THEN 'MISSING_MATERIAL'
      WHEN b.count_b IS NULL THEN 'MISSING_BACKUP'
      WHEN m.count_m<>b.count_b THEN 'COUNT_MISMATCH'
      ELSE 'MATCH' END AS result
FROM M FULL OUTER JOIN B ON
 M.md_lenhsanxuat_tosx_id=B.md_lenhsanxuat_tosx_id
 AND M.product_id=B.product_id AND ISNULL(M.unit_id,'')=ISNULL(B.unit_id,'')
 AND M.sp1=B.sp1 AND M.sp2=B.sp2 AND M.sp3=B.sp3
LEFT JOIN dbo.md_sanpham p ON p.md_sanpham_id=COALESCE(m.product_id,b.product_id)
WHERE m.count_m IS NULL OR b.count_b IS NULL OR m.count_m<>b.count_b
ORDER BY result,sp1,sp2,material_code;

/* 6: Repaired 24 direct and raw materials vs effective BOM, per product and group.
   For VT, total quantity=unit BOM qty * 20; for backup, unit quantity=BOM qty.
*/
SELECT CASE WHEN bv.md_sanpham_bom_id=@RootBomId THEN 'ROOT' ELSE 'RAW' END AS bom_level,
 parent.ma_sanpham AS parent_code,p.ma_sanpham AS material_code,
 bv.soluong AS bom_qty_per_unit,
 CONVERT(decimal(22,5),bv.soluong*20) AS expected_vattu_qty,
 (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_vattu v
  WHERE v.md_lenhsanxuat_id=@LSXId AND v.md_sanpham_id=bv.md_sanpham_id
     AND v.sp1=parent.ma_sanpham AND v.sp2=@RootCode) AS actual_vattu_rows,
 (SELECT SUM(CONVERT(decimal(22,5),ISNULL(v.soluong,0))) FROM dbo.md_lenhsanxuat_tosx_vattu v
  WHERE v.md_lenhsanxuat_id=@LSXId AND v.md_sanpham_id=bv.md_sanpham_id
     AND v.sp1=parent.ma_sanpham AND v.sp2=@RootCode) AS actual_vattu_qty,
 (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_vattuBackup b
  WHERE b.md_lenhsanxuat_id=@LSXId AND b.vt=bv.md_sanpham_id
     AND b.sp1=parent.ma_sanpham AND b.sp2=@RootCode) AS actual_backup_rows,
 (SELECT SUM(CONVERT(decimal(22,5),ISNULL(b.soluong,0))) FROM dbo.md_lenhsanxuat_tosx_vattuBackup b
  WHERE b.md_lenhsanxuat_id=@LSXId AND b.vt=bv.md_sanpham_id
     AND b.sp1=parent.ma_sanpham AND b.sp2=@RootCode) AS actual_backup_qty
FROM dbo.md_sanpham_bom_vattu bv
JOIN dbo.md_sanpham parent ON parent.md_sanpham_id=bv.sanphamId
JOIN dbo.md_sanpham p ON p.md_sanpham_id=bv.md_sanpham_id
WHERE ((bv.md_sanpham_bom_id=@RootBomId AND bv.sanphamId=@RootId)
    OR (bv.md_sanpham_bom_id=@RawBomId AND bv.sanphamId=@RawId))
  AND ISNULL(p.vattu,0)=1 AND ISNULL(p.ban_thanhpham,0)=0
ORDER BY bom_level,material_code;

/* 7: Detail all material/backup lineage for the 24 modified rows, detect mismatched group/stt. */
SELECT 'VT' AS row_source,v.md_lenhsanxuat_tosx_id AS group_id,g.stt AS group_stt,g.xuongChinh,g.xuongPhu,
       v.sp1,v.sp2,v.sp3,p.ma_sanpham AS material_code,v.soluong,v.md_donvitinhsanpham_id AS unit_id
FROM dbo.md_lenhsanxuat_tosx_vattu v
JOIN dbo.md_sanpham p ON p.md_sanpham_id=v.md_sanpham_id
LEFT JOIN dbo.md_lenhsanxuat_tosx g ON g.md_lenhsanxuat_tosx_id=v.md_lenhsanxuat_tosx_id
WHERE v.md_lenhsanxuat_id=@LSXId
  AND ((v.sp1=@RootCode AND v.sp2=@RootCode) OR (v.sp1=@RawCode AND v.sp2=@RootCode))
UNION ALL
SELECT 'BACKUP',b.md_lenhsanxuat_tosx_id,g.stt,g.xuongChinh,g.xuongPhu,
       b.sp1,b.sp2,b.sp3,p.ma_sanpham,b.soluong,b.md_donvitinhsanpham_id
FROM dbo.md_lenhsanxuat_tosx_vattuBackup b
JOIN dbo.md_sanpham p ON p.md_sanpham_id=b.vt
LEFT JOIN dbo.md_lenhsanxuat_tosx g ON g.md_lenhsanxuat_tosx_id=b.md_lenhsanxuat_tosx_id
WHERE b.md_lenhsanxuat_id=@LSXId
  AND ((b.sp1=@RootCode AND b.sp2=@RootCode) OR (b.sp1=@RawCode AND b.sp2=@RootCode))
ORDER BY row_source,sp1,material_code;

/* 8: Multiple group assignments and duplicated BOM lineage scoped to 24 inserted materials */
SELECT 'DUPLICATE_VT' AS finding, v.md_lenhsanxuat_tosx_id AS group_id,v.sp1,v.sp2,v.sp3,p.ma_sanpham AS material_code,
       COUNT_BIG(*) AS duplicate_rows
FROM dbo.md_lenhsanxuat_tosx_vattu v JOIN dbo.md_sanpham p ON p.md_sanpham_id=v.md_sanpham_id
WHERE v.md_lenhsanxuat_id=@LSXId AND ((v.sp1=@RootCode AND v.sp2=@RootCode) OR (v.sp1=@RawCode AND v.sp2=@RootCode))
GROUP BY v.md_lenhsanxuat_tosx_id,v.sp1,v.sp2,v.sp3,p.ma_sanpham HAVING COUNT_BIG(*)>1
UNION ALL
SELECT 'DUPLICATE_BACKUP',b.md_lenhsanxuat_tosx_id,b.sp1,b.sp2,b.sp3,p.ma_sanpham,COUNT_BIG(*)
FROM dbo.md_lenhsanxuat_tosx_vattuBackup b JOIN dbo.md_sanpham p ON p.md_sanpham_id=b.vt
WHERE b.md_lenhsanxuat_id=@LSXId AND ((b.sp1=@RootCode AND b.sp2=@RootCode) OR (b.sp1=@RawCode AND b.sp2=@RootCode))
GROUP BY b.md_lenhsanxuat_tosx_id,b.sp1,b.sp2,b.sp3,p.ma_sanpham HAVING COUNT_BIG(*)>1;

/* 9: Investigate the order lines lacking a direct LSX product entry: stock vs purchase vs incomplete planning. */
SELECT p.ma_sanpham AS product_code,
  d.sl_dathang,d.sl_conlai,d.sl_hanngach,d.sl_giamhanngach,d.sl_dagiao,d.sl_nhaphang,
  p.sanpham,p.ban_thanhpham,p.vattu,p.muangoai,p.phongbanId,
  d.md_doitackinhdoanh_id AS po_vendor_id,d.md_sanpham_bom_id AS po_bom_id,
  (SELECT COUNT_BIG(*) FROM dbo.c_kehoachdathang_cdhcd c
      WHERE c.c_kehoachdathang_id='bc3edf77e4e840cab3fb753f617fb117' AND c.md_sanpham_id=p.md_sanpham_id) AS plan_distribution_rows,
  (SELECT SUM(CONVERT(decimal(22,5),ISNULL(c.sl_candat,0))) FROM dbo.c_kehoachdathang_cdhcd c
      WHERE c.c_kehoachdathang_id='bc3edf77e4e840cab3fb753f617fb117' AND c.md_sanpham_id=p.md_sanpham_id) AS plan_distribution_qty,
  (SELECT COUNT_BIG(*) FROM dbo.c_kehoachdathang_dhncc_cdh c
      WHERE c.c_kehoachdathang_id='bc3edf77e4e840cab3fb753f617fb117' AND c.md_sanpham_id=p.md_sanpham_id) AS plan_buy_rows,
  (SELECT SUM(CONVERT(decimal(22,5),ISNULL(c.soluong,0))) FROM dbo.c_kehoachdathang_dhncc_cdh c
      WHERE c.c_kehoachdathang_id='bc3edf77e4e840cab3fb753f617fb117' AND c.md_sanpham_id=p.md_sanpham_id) AS plan_buy_qty,
  (SELECT COUNT_BIG(*) FROM dbo.c_kehoachdathang_dhcpx_cdh c
      WHERE c.c_kehoachdathang_id='bc3edf77e4e840cab3fb753f617fb117' AND c.md_sanpham_id=p.md_sanpham_id) AS plan_workshop_rows,
  (SELECT SUM(CONVERT(decimal(22,5),ISNULL(c.soluong,0))) FROM dbo.c_kehoachdathang_dhcpx_cdh c
      WHERE c.c_kehoachdathang_id='bc3edf77e4e840cab3fb753f617fb117' AND c.md_sanpham_id=p.md_sanpham_id) AS plan_workshop_qty,
  (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_cdh c WHERE c.md_lenhsanxuat_id=@LSXId AND c.macuoi=p.ma_sanpham) AS lsx_descendant_lines
FROM dbo.c_dongdsdh d JOIN dbo.md_sanpham p ON p.md_sanpham_id=d.md_sanpham_id
WHERE d.c_danhsachdathang_id=@OrderId
 AND NOT EXISTS (SELECT 1 FROM dbo.md_lenhsanxuat_tosx_cdh c WHERE c.md_lenhsanxuat_id=@LSXId AND c.md_sanpham_id=p.md_sanpham_id)
ORDER BY p.ma_sanpham;

/* 10: Material lineage to an existing parent CDH within same workshop (diagnostic; distinct from FK audit). */
SELECT 'VT_WITHOUT_PARENT_CDH' AS finding, v.sp1,v.sp2,v.sp3,sp.ma_sanpham AS material_code,
       v.md_lenhsanxuat_tosx_id AS group_id, COUNT_BIG(*) AS rows_count
FROM dbo.md_lenhsanxuat_tosx_vattu v
LEFT JOIN dbo.md_sanpham sp ON sp.md_sanpham_id=v.md_sanpham_id
WHERE v.md_lenhsanxuat_id=@LSXId
 AND NOT EXISTS (
    SELECT 1 FROM dbo.md_lenhsanxuat_tosx_cdh c
    JOIN dbo.md_sanpham p ON p.md_sanpham_id=c.md_sanpham_id
    WHERE c.md_lenhsanxuat_id=@LSXId AND c.md_lenhsanxuat_tosx_id=v.md_lenhsanxuat_tosx_id
      AND p.ma_sanpham=v.sp1 AND (c.macuoi=v.sp2 OR (v.sp1=v.sp2 AND c.sp1=v.sp1))
 )
GROUP BY v.sp1,v.sp2,v.sp3,sp.ma_sanpham,v.md_lenhsanxuat_tosx_id
ORDER BY rows_count DESC,sp1;

/* 11: See if missing direct product rows belong to OTHER LSX under the same order/plan. */
SELECT h.md_lenhsanxuat_id,h.sochungtu,h.donhang_thamchieu,h.c_kehoachdathang_id,h.md_trangthai_id,
       (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_cdh c WHERE c.md_lenhsanxuat_id=h.md_lenhsanxuat_id) AS cdh_rows
FROM dbo.md_lenhsanxuat h
WHERE h.donhang_thamchieu=@PO
   OR h.c_kehoachdathang_id='bc3edf77e4e840cab3fb753f617fb117'
ORDER BY h.sochungtu;

/* 12: Product classification and supplier validity in the PO, split by direct LSX presence. */
;WITH Flags AS (
 SELECT CASE WHEN EXISTS(SELECT 1 FROM dbo.md_lenhsanxuat_tosx_cdh c
                       WHERE c.md_lenhsanxuat_id=@LSXId AND c.md_sanpham_id=p.md_sanpham_id)
                 THEN 'IN_LSX' ELSE 'MISSING_DIRECT_LSX' END AS lsx_membership,
       CASE WHEN p.sanpham IS NULL THEN 'NULL' WHEN p.sanpham=1 THEN 'TRUE' ELSE 'FALSE' END AS is_product,
       CASE WHEN p.ban_thanhpham IS NULL THEN 'NULL' WHEN p.ban_thanhpham=1 THEN 'TRUE' ELSE 'FALSE' END AS is_semi,
       CASE WHEN p.vattu IS NULL THEN 'NULL' WHEN p.vattu=1 THEN 'TRUE' ELSE 'FALSE' END AS is_material,
       CASE WHEN p.muangoai IS NULL THEN 'NULL' WHEN p.muangoai=1 THEN 'TRUE' ELSE 'FALSE' END AS is_external
 FROM dbo.c_dongdsdh d JOIN dbo.md_sanpham p ON p.md_sanpham_id=d.md_sanpham_id
 WHERE d.c_danhsachdathang_id=@OrderId
)
SELECT lsx_membership,is_product,is_semi,is_material,is_external,COUNT_BIG(*) AS line_count
FROM Flags GROUP BY lsx_membership,is_product,is_semi,is_material,is_external
ORDER BY lsx_membership,line_count DESC;

/* 13: Four missing rows have missing BOM/vendor vs whole plan and current supplier master. */
SELECT p.ma_sanpham, d.md_sanpham_bom_id AS po_bom_id,
    p.nhacungung AS master_vendor_id,
    CASE WHEN NULLIF(LTRIM(RTRIM(p.nhacungung)),N'') IS NULL THEN 'NO_MASTER_VENDOR'
         WHEN EXISTS(SELECT 1 FROM dbo.md_doitackinhdoanh x WHERE x.md_doitackinhdoanh_id=p.nhacungung)
              THEN 'VALID_MASTER_VENDOR' ELSE 'ORPHAN_MASTER_VENDOR' END AS master_vendor_status,
    CASE WHEN NULLIF(LTRIM(RTRIM(d.md_doitackinhdoanh_id)),N'') IS NULL THEN 'NO_PO_VENDOR'
         WHEN EXISTS(SELECT 1 FROM dbo.md_doitackinhdoanh x WHERE x.md_doitackinhdoanh_id=d.md_doitackinhdoanh_id)
              THEN 'VALID_PO_VENDOR' ELSE 'ORPHAN_PO_VENDOR' END AS po_vendor_status,
    (SELECT COUNT_BIG(*) FROM dbo.md_sanpham_bom b WHERE b.md_sanpham_id=p.md_sanpham_id AND b.ngay_hieuluc<=GETDATE()) AS effective_bom_versions,
    (SELECT COUNT_BIG(*) FROM dbo.md_lenhsanxuat_tosx_cdh c
      JOIN dbo.md_lenhsanxuat h ON h.md_lenhsanxuat_id=c.md_lenhsanxuat_id
      WHERE (h.donhang_thamchieu=@PO OR h.c_kehoachdathang_id='bc3edf77e4e840cab3fb753f617fb117')
        AND c.md_sanpham_id=p.md_sanpham_id) AS occurrences_in_all_order_lsx
FROM dbo.c_dongdsdh d JOIN dbo.md_sanpham p ON p.md_sanpham_id=d.md_sanpham_id
WHERE d.c_danhsachdathang_id=@OrderId AND NOT EXISTS
 (SELECT 1 FROM dbo.md_lenhsanxuat_tosx_cdh c WHERE c.md_lenhsanxuat_id=@LSXId AND c.md_sanpham_id=p.md_sanpham_id)
ORDER BY p.ma_sanpham;

/* 14: Classification cross-tab for all 43 PO products: avoid attributing missing LSX to a vendor defect without comparison. */
;WITH F AS (
 SELECT CASE WHEN EXISTS(SELECT 1 FROM dbo.md_lenhsanxuat_tosx_cdh c WHERE c.md_lenhsanxuat_id=@LSXId AND c.md_sanpham_id=p.md_sanpham_id) THEN 'IN_LSX' ELSE 'NO_DIRECT_LSX' END AS lsx_presence,
 CASE WHEN NULLIF(LTRIM(RTRIM(p.nhacungung)),N'') IS NULL THEN 'NO_MASTER_VENDOR'
      WHEN EXISTS(SELECT 1 FROM dbo.md_doitackinhdoanh x WHERE x.md_doitackinhdoanh_id=p.nhacungung) THEN 'VALID_MASTER_VENDOR'
      ELSE 'ORPHAN_MASTER_VENDOR' END AS master_vendor_status,
 CASE WHEN NULLIF(LTRIM(RTRIM(d.md_doitackinhdoanh_id)),N'') IS NULL THEN 'NO_PO_VENDOR'
      WHEN EXISTS(SELECT 1 FROM dbo.md_doitackinhdoanh x WHERE x.md_doitackinhdoanh_id=d.md_doitackinhdoanh_id) THEN 'VALID_PO_VENDOR'
      ELSE 'ORPHAN_PO_VENDOR' END AS po_vendor_status,
 CASE WHEN EXISTS(SELECT 1 FROM dbo.md_sanpham_bom b WHERE b.md_sanpham_id=p.md_sanpham_id AND b.ngay_hieuluc<=GETDATE()) THEN 'HAS_EFFECTIVE_BOM' ELSE 'NO_EFFECTIVE_BOM' END AS effective_bom,
 CASE WHEN NULLIF(LTRIM(RTRIM(d.md_sanpham_bom_id)),N'') IS NULL THEN 'NO_PO_BOM' ELSE 'HAS_PO_BOM' END AS po_bom
 FROM dbo.c_dongdsdh d JOIN dbo.md_sanpham p ON p.md_sanpham_id=d.md_sanpham_id
 WHERE d.c_danhsachdathang_id=@OrderId
)
SELECT lsx_presence,master_vendor_status,po_vendor_status,effective_bom,po_bom,COUNT_BIG(*) AS product_count
FROM F GROUP BY lsx_presence,master_vendor_status,po_vendor_status,effective_bom,po_bom
ORDER BY lsx_presence,master_vendor_status,effective_bom;
