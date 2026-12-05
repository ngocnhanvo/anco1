WITH expected AS (
    SELECT
        d.so_po,
        d.sochungtu AS dsdh_sochungtu,
        d.ngaylap,
        d.md_trangthai_id AS dsdh_trangthai,
        kh.trangthai AS kh_trangthai,
        l.sochungtu AS lsx_sochungtu,
        l.md_lenhsanxuat_id,
        c.md_lenhsanxuat_tosx_id,
        c.sp1 AS path_sp1,
        c.macuoi AS path_sp2,
        c.mathaydoi AS path_sp3,
        p.ma_sanpham AS ma_parent,
        child.ma_sanpham AS ma_hang_tho,
        child.md_sanpham_id AS child_id
    FROM c_danhsachdathang d
    JOIN c_kehoachdathang kh ON kh.c_danhsachdathang_id = d.c_danhsachdathang_id
    JOIN md_lenhsanxuat l ON l.c_kehoachdathang_id = kh.c_kehoachdathang_id
    JOIN md_lenhsanxuat_tosx_cdh c ON c.md_lenhsanxuat_id = l.md_lenhsanxuat_id
    JOIN md_sanpham p ON p.md_sanpham_id = c.md_sanpham_id
    JOIN md_sanpham_bom_vattu bv ON bv.md_sanpham_bom_id = c.bomId AND bv.sanphamId = c.md_sanpham_id
    JOIN md_sanpham child ON child.md_sanpham_id = bv.md_sanpham_id
    WHERE d.ngaylap >= '2026-01-01'
      AND ISNULL(d.hoatdong,1) = 1
      AND ISNULL(kh.hoatdong,1) = 1
      AND ISNULL(l.hoatdong,1) = 1
      AND ISNULL(c.hoatdong,1) = 1
      AND ISNULL(bv.hoatdong,1) = 1
      AND ISNULL(child.hoatdong,1) = 1
      AND ISNULL(child.ban_thanhpham,0) = 1
      AND ISNULL(child.vattu,0) = 0
      AND ISNULL(bv.soluong,0) > 0
),
missing AS (
    SELECT e.*,
      CASE WHEN EXISTS (
        SELECT 1 FROM md_lenhsanxuat_tosx_vattu v
        WHERE v.md_lenhsanxuat_id = e.md_lenhsanxuat_id
          AND v.md_lenhsanxuat_tosx_id = e.md_lenhsanxuat_tosx_id
          AND v.md_sanpham_id = e.child_id
          AND ISNULL(v.sp1,'') = ISNULL(e.path_sp1,'')
          AND ISNULL(v.sp2,'') = ISNULL(e.path_sp2,'')
          AND ISNULL(v.sp3,'') = ISNULL(e.path_sp3,'')
      ) THEN 1 ELSE 0 END AS has_vattu,
      CASE WHEN EXISTS (
        SELECT 1 FROM md_lenhsanxuat_tosx_vattuBackup b
        WHERE b.md_lenhsanxuat_id = e.md_lenhsanxuat_id
          AND b.md_lenhsanxuat_tosx_id = e.md_lenhsanxuat_tosx_id
          AND b.vt = e.child_id
          AND ISNULL(b.sp1,'') = ISNULL(e.path_sp1,'')
          AND ISNULL(b.sp2,'') = ISNULL(e.path_sp2,'')
          AND ISNULL(b.sp3,'') = ISNULL(e.path_sp3,'')
      ) THEN 1 ELSE 0 END AS has_backup
    FROM expected e
)
SELECT
    so_po,
    dsdh_sochungtu,
    CONVERT(varchar(10), MIN(ngaylap), 120) AS ngaylap,
    dsdh_trangthai,
    kh_trangthai,
    COUNT(*) AS missing_paths,
    SUM(CASE WHEN has_vattu = 0 THEN 1 ELSE 0 END) AS missing_vattu,
    SUM(CASE WHEN has_backup = 0 THEN 1 ELSE 0 END) AS missing_backup,
    MIN(lsx_sochungtu) AS first_lsx,
    MAX(lsx_sochungtu) AS last_lsx,
    MIN(ma_parent) AS sample_parent,
    MIN(ma_hang_tho) AS sample_hang_tho
FROM missing
WHERE has_vattu = 0 OR has_backup = 0
GROUP BY so_po, dsdh_sochungtu, dsdh_trangthai, kh_trangthai
ORDER BY MIN(ngaylap) DESC, so_po