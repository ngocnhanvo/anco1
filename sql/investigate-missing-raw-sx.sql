WITH expected AS (
    SELECT
        d.so_po,d.sochungtu AS dsdh_sochungtu,d.md_trangthai_id AS dsdh_trangthai,
        kh.trangthai AS kh_trangthai,l.sochungtu AS lsx_sochungtu,l.ngaylap AS lsx_ngaylap,
        l.md_lenhsanxuat_id,c.md_lenhsanxuat_tosx_id,
        c.sp1 AS path_sp1,c.macuoi AS path_sp2,c.mathaydoi AS path_sp3,
        p.ma_sanpham AS ma_parent,child.ma_sanpham AS ma_hang_tho,child.md_sanpham_id AS child_id,
        bv.ngaytao AS bom_detail_ngaytao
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
    e.ma_parent,e.ma_hang_tho,
    CONVERT(varchar(19),e.lsx_ngaylap,120) AS lsx_ngaylap,
    CONVERT(varchar(19),e.bom_detail_ngaytao,120) AS bom_ngaytao,
    CONVERT(varchar(19),MIN(v.ngaytao),120) AS vattu_ngaytao,
    MIN(v.nguoitao) AS vattu_nguoitao,
    CONVERT(varchar(19),MIN(b.ngaytao),120) AS backup_ngaytao,
    MIN(b.nguoitao) AS backup_nguoitao,
    COUNT(DISTINCT v.md_lenhsanxuat_tosx_vattu_id) AS vattu_rows,
    COUNT(DISTINCT b.md_lenhsanxuat_tosx_vattuBackup_id) AS backup_rows
FROM expected e
LEFT JOIN md_lenhsanxuat_tosx_vattu v
  ON v.md_lenhsanxuat_id=e.md_lenhsanxuat_id
 AND v.md_lenhsanxuat_tosx_id=e.md_lenhsanxuat_tosx_id
 AND v.md_sanpham_id=e.child_id
 AND ISNULL(v.sp1,'')=ISNULL(e.path_sp1,'')
 AND ISNULL(v.sp2,'')=ISNULL(e.path_sp2,'')
 AND ISNULL(v.sp3,'')=ISNULL(e.path_sp3,'')
LEFT JOIN md_lenhsanxuat_tosx_vattuBackup b
  ON b.md_lenhsanxuat_id=e.md_lenhsanxuat_id
 AND b.md_lenhsanxuat_tosx_id=e.md_lenhsanxuat_tosx_id
 AND b.vt=e.child_id
 AND ISNULL(b.sp1,'')=ISNULL(e.path_sp1,'')
 AND ISNULL(b.sp2,'')=ISNULL(e.path_sp2,'')
 AND ISNULL(b.sp3,'')=ISNULL(e.path_sp3,'')
GROUP BY e.ma_parent,e.ma_hang_tho,e.lsx_ngaylap,e.bom_detail_ngaytao
ORDER BY e.ma_parent,e.ma_hang_tho