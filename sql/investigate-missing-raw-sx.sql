WITH expected AS (
    SELECT
        d.so_po,d.sochungtu AS dsdh_sochungtu,d.ngaylap,d.md_trangthai_id AS dsdh_trangthai,
        kh.trangthai AS kh_trangthai,l.sochungtu AS lsx_sochungtu,l.ngaylap AS lsx_ngaylap,
        l.md_lenhsanxuat_id,c.md_lenhsanxuat_tosx_id,
        c.sp1 AS path_sp1,c.macuoi AS path_sp2,c.mathaydoi AS path_sp3,
        p.ma_sanpham AS ma_parent,child.ma_sanpham AS ma_hang_tho,child.md_sanpham_id AS child_id,
        child.ban_thanhpham,child.vattu,child.phongbanId AS child_xuong,child.nhacungung AS child_ncc,
        bv.soluong AS dinhmuc,bv.ngaytao AS bom_detail_ngaytao,bv.ngaycapnhat AS bom_detail_ngaycapnhat,
        c.sl_chiato,c.bomId
    FROM c_danhsachdathang d
    JOIN c_kehoachdathang kh ON kh.c_danhsachdathang_id=d.c_danhsachdathang_id
    JOIN md_lenhsanxuat l ON l.c_kehoachdathang_id=kh.c_kehoachdathang_id
    JOIN md_lenhsanxuat_tosx_cdh c ON c.md_lenhsanxuat_id=l.md_lenhsanxuat_id
    JOIN md_sanpham p ON p.md_sanpham_id=c.md_sanpham_id
    JOIN md_sanpham_bom_vattu bv ON bv.md_sanpham_bom_id=c.bomId AND bv.sanphamId=c.md_sanpham_id
    JOIN md_sanpham child ON child.md_sanpham_id=bv.md_sanpham_id
    WHERE d.so_po='005/ANNAMANCO-26'
      AND ISNULL(l.hoatdong,1)=1 AND ISNULL(c.hoatdong,1)=1
      AND ISNULL(bv.hoatdong,1)=1 AND ISNULL(child.hoatdong,1)=1
      AND ISNULL(child.ban_thanhpham,0)=1 AND ISNULL(child.vattu,0)=0 AND ISNULL(bv.soluong,0)>0
)
SELECT
    e.so_po,e.dsdh_sochungtu,CONVERT(varchar(19),e.ngaylap,120) AS ngaylap,e.dsdh_trangthai,e.kh_trangthai,
    e.lsx_sochungtu,CONVERT(varchar(19),e.lsx_ngaylap,120) AS lsx_ngaylap,
    e.ma_parent,e.ma_hang_tho,e.dinhmuc,e.sl_chiato,
    CONVERT(varchar(19),e.bom_detail_ngaytao,120) AS bom_detail_ngaytao,
    CONVERT(varchar(19),e.bom_detail_ngaycapnhat,120) AS bom_detail_ngaycapnhat,
    CASE WHEN e.bom_detail_ngaytao<=e.lsx_ngaylap THEN 1 ELSE 0 END AS bom_existed_when_lsx_created,
    CASE WHEN EXISTS (
        SELECT 1 FROM md_lenhsanxuat_tosx_vattu v
        WHERE v.md_lenhsanxuat_id=e.md_lenhsanxuat_id
          AND v.md_lenhsanxuat_tosx_id=e.md_lenhsanxuat_tosx_id
          AND v.md_sanpham_id=e.child_id
          AND ISNULL(v.sp1,'')=ISNULL(e.path_sp1,'')
          AND ISNULL(v.sp2,'')=ISNULL(e.path_sp2,'')
          AND ISNULL(v.sp3,'')=ISNULL(e.path_sp3,'')
    ) THEN 1 ELSE 0 END AS has_vattu,
    CASE WHEN EXISTS (
        SELECT 1 FROM md_lenhsanxuat_tosx_vattuBackup b
        WHERE b.md_lenhsanxuat_id=e.md_lenhsanxuat_id
          AND b.md_lenhsanxuat_tosx_id=e.md_lenhsanxuat_tosx_id
          AND b.vt=e.child_id
          AND ISNULL(b.sp1,'')=ISNULL(e.path_sp1,'')
          AND ISNULL(b.sp2,'')=ISNULL(e.path_sp2,'')
          AND ISNULL(b.sp3,'')=ISNULL(e.path_sp3,'')
    ) THEN 1 ELSE 0 END AS has_backup,
    e.path_sp1,e.path_sp2,e.path_sp3,e.bomId
FROM expected e
ORDER BY e.lsx_sochungtu,e.ma_parent,e.ma_hang_tho