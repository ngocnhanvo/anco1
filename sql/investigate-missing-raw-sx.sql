WITH expected AS (
    SELECT
        d.so_po,
        d.sochungtu AS dsdh_sochungtu,
        d.md_trangthai_id AS dsdh_trangthai,
        kh.trangthai AS kh_trangthai,
        l.sochungtu AS lsx_sochungtu,
        l.md_lenhsanxuat_id,
        c.md_lenhsanxuat_tosx_id,
        c.md_lenhsanxuat_tosx_cdh_id,
        p.ma_sanpham AS ma_parent,
        p.md_sanpham_id AS parent_id,
        child.ma_sanpham AS ma_hang_tho,
        child.md_sanpham_id AS child_id,
        child.ban_thanhpham,
        child.vattu,
        bv.soluong AS dinhmuc,
        c.sl_chiato,
        c.bomId
    FROM c_danhsachdathang d
    JOIN c_kehoachdathang kh ON kh.c_danhsachdathang_id = d.c_danhsachdathang_id
    JOIN md_lenhsanxuat l ON l.c_kehoachdathang_id = kh.c_kehoachdathang_id
    JOIN md_lenhsanxuat_tosx_cdh c ON c.md_lenhsanxuat_id = l.md_lenhsanxuat_id
    JOIN md_sanpham p ON p.md_sanpham_id = c.md_sanpham_id
    JOIN md_sanpham_bom_vattu bv ON bv.md_sanpham_bom_id = c.bomId AND bv.sanphamId = c.md_sanpham_id
    JOIN md_sanpham child ON child.md_sanpham_id = bv.md_sanpham_id
    WHERE d.so_po = '199/POTTERYPOT-26'
      AND ISNULL(l.hoatdong,1) = 1
      AND ISNULL(c.hoatdong,1) = 1
      AND ISNULL(bv.hoatdong,1) = 1
      AND ISNULL(child.hoatdong,1) = 1
      AND ISNULL(child.ban_thanhpham,0) = 1
      AND ISNULL(child.vattu,0) = 0
      AND ISNULL(bv.soluong,0) > 0
)
SELECT
    e.so_po,
    e.dsdh_sochungtu,
    e.dsdh_trangthai,
    e.kh_trangthai,
    e.lsx_sochungtu,
    e.ma_parent,
    e.ma_hang_tho,
    e.dinhmuc,
    e.sl_chiato,
    CAST(ISNULL(e.dinhmuc,0) * ISNULL(e.sl_chiato,0) AS decimal(18,4)) AS expected_qty,
    COUNT(DISTINCT v.md_lenhsanxuat_tosx_vattu_id) AS vattu_rows,
    CAST(ISNULL(MAX(v.soluong),0) AS decimal(18,4)) AS vattu_qty_max,
    COUNT(DISTINCT b.md_lenhsanxuat_tosx_vattuBackup_id) AS backup_rows,
    CAST(ISNULL(MAX(b.soluong),0) AS decimal(18,4)) AS backup_dinhmuc_max,
    e.bomId
FROM expected e
LEFT JOIN md_lenhsanxuat_tosx_vattu v
  ON v.md_lenhsanxuat_id = e.md_lenhsanxuat_id
 AND v.md_lenhsanxuat_tosx_id = e.md_lenhsanxuat_tosx_id
 AND v.md_sanpham_id = e.child_id
LEFT JOIN md_lenhsanxuat_tosx_vattuBackup b
  ON b.md_lenhsanxuat_id = e.md_lenhsanxuat_id
 AND b.md_lenhsanxuat_tosx_id = e.md_lenhsanxuat_tosx_id
 AND b.vt = e.child_id
GROUP BY
    e.so_po,e.dsdh_sochungtu,e.dsdh_trangthai,e.kh_trangthai,e.lsx_sochungtu,
    e.ma_parent,e.ma_hang_tho,e.dinhmuc,e.sl_chiato,e.bomId
ORDER BY e.lsx_sochungtu,e.ma_parent,e.ma_hang_tho
-- trigger diagnostic run