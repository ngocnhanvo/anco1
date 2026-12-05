WITH d AS (
    SELECT c_danhsachdathang_id
    FROM c_danhsachdathang
    WHERE so_po='005/ANNAMANCO-26'
),
l AS (
    SELECT x.md_lenhsanxuat_id
    FROM md_lenhsanxuat x
    JOIN c_kehoachdathang kh ON kh.c_kehoachdathang_id=x.c_kehoachdathang_id
    JOIN d ON d.c_danhsachdathang_id=kh.c_danhsachdathang_id
    WHERE x.sochungtu='LSX/00343/26'
)
SELECT
    p.ma_sanpham,
    c.sl_dat,
    c.sl_giamhanngach,
    c.sl_chiato,
    c.sl_chiato2,
    c.sl_datncc,
    c.sl_datncc2,
    c.sl_layton,
    c.sl_laytondu,
    c.sl_nkton,
    c.sl_nhapkho,
    c.sl_dahoanthanh,
    c.sl_hoanthanh,
    c.sl_dagiao,
    c.sl_tamgiao,
    c.md_lenhsanxuat_tosx_id,
    CONVERT(varchar(19),c.ngaytao,120) AS ngaytao,
    CONVERT(varchar(19),c.ngaycapnhat,120) AS ngaycapnhat
FROM md_lenhsanxuat_tosx_cdh c
JOIN l ON l.md_lenhsanxuat_id=c.md_lenhsanxuat_id
JOIN md_sanpham p ON p.md_sanpham_id=c.md_sanpham_id
WHERE p.ma_sanpham IN ('74-11003-03-07','74-11003-03-08')
ORDER BY p.ma_sanpham