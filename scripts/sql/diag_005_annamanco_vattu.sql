WITH target_product AS (
    SELECT md_sanpham_id, ma_sanpham, mota_tiengviet
    FROM md_sanpham
    WHERE ma_sanpham = '74-11003-03'
),
target_tosx AS (
    SELECT DISTINCT md_lenhsanxuat_tosx_id
    FROM md_lenhsanxuat_tosx_cdh
    WHERE lsxCT = 'LSX/00729/26'
)
SELECT
    'VATTU' AS record_type,
    vt.md_lenhsanxuat_tosx_vattu_id AS record_id,
    p.ma_sanpham,
    p.mota_tiengviet,
    vt.sp1,
    vt.sp2,
    vt.sp3,
    CONVERT(varchar(50), vt.soluong) AS qty_need,
    CONVERT(varchar(50), vt.sl_hanngach) AS qty_received,
    CONVERT(varchar(50), vt.sl_giamhanngach) AS qty_reduced,
    vt.md_lenhsanxuat_tosx_id AS ref_1,
    '' AS ref_2,
    CONVERT(varchar(10), ISNULL(vt.vattu, 0)) AS flag_1,
    CONVERT(varchar(10), ISNULL(vt.bantp, 0)) AS flag_2
FROM md_lenhsanxuat_tosx_vattu vt
JOIN target_product p ON p.md_sanpham_id = vt.md_sanpham_id
WHERE vt.md_lenhsanxuat_tosx_id IN (SELECT md_lenhsanxuat_tosx_id FROM target_tosx)
UNION ALL
SELECT
    'XUAT' AS record_type,
    d.md_xuatkhonb_cdh_id AS record_id,
    p.ma_sanpham,
    p.mota_tiengviet,
    '' AS sp1,
    '' AS sp2,
    '' AS sp3,
    CONVERT(varchar(50), d.tong_sl_xuat) AS qty_need,
    CONVERT(varchar(50), d.sl_thucxuat) AS qty_received,
    CONVERT(varchar(50), d.sl_daxuat) AS qty_reduced,
    x.sochungtu AS ref_1,
    ISNULL(d.lsx_to, '') AS ref_2,
    x.trangthai AS flag_1,
    ISNULL(x.bosung, '') AS flag_2
FROM md_xuatkhonb x
JOIN md_xuatkhonb_cdh d ON d.md_xuatkhonb_id = x.md_xuatkhonb_id
JOIN target_product p ON p.md_sanpham_id = d.md_sanpham_id
WHERE x.chungtu_lenhsx = 'LSX/00729/26'