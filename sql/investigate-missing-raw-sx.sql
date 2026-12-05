WITH d AS (
    SELECT c_danhsachdathang_id
    FROM c_danhsachdathang
    WHERE so_po='005/ANNAMANCO-26'
),
p AS (
    SELECT md_sanpham_id,ma_sanpham
    FROM md_sanpham
    WHERE ma_sanpham IN ('74-11003-03-07','74-11003-03-08')
),
lsx AS (
    SELECT l.md_lenhsanxuat_id,l.md_dondathangphanxuong_id
    FROM md_lenhsanxuat l
    JOIN c_kehoachdathang kh ON kh.c_kehoachdathang_id=l.c_kehoachdathang_id
    JOIN d ON d.c_danhsachdathang_id=kh.c_danhsachdathang_id
    WHERE l.sochungtu='LSX/00343/26'
),
src AS (
    SELECT
      'DSDH_LINE' AS row_type,p.ma_sanpham AS item,
      CAST(x.sl_dathang AS decimal(18,4)) AS n1,
      CAST(x.sl_giamhanngach AS decimal(18,4)) AS n2,
      CAST(x.sl_hanngach AS decimal(18,4)) AS n3,
      CAST(x.sl_nhaphang AS decimal(18,4)) AS n4,
      CAST(x.sl_conlai AS decimal(18,4)) AS n5,
      CAST(NULL AS decimal(18,4)) AS n6,
      CAST(x.ngaytao AS datetime) AS dt1,
      CAST(x.ngaycapnhat AS datetime) AS dt2,
      x.c_dongdsdh_id AS s1,
      CAST(NULL AS varchar(100)) AS s2
    FROM c_dongdsdh x
    JOIN d ON d.c_danhsachdathang_id=x.c_danhsachdathang_id
    JOIN p ON p.md_sanpham_id=x.md_sanpham_id
    UNION ALL
    SELECT
      'DHPX_LINE',p.ma_sanpham,
      CAST(x.tong_sl_dat AS decimal(18,4)),
      CAST(x.sl_giamhanngach AS decimal(18,4)),
      CAST(x.sl_hanngach AS decimal(18,4)),
      CAST(x.sl_chiato AS decimal(18,4)),
      CAST(x.sl_hoanthanh AS decimal(18,4)),
      CAST(x.sl_tamhoanthanh AS decimal(18,4)),
      CAST(x.ngaytao AS datetime),
      CAST(x.ngaycapnhat AS datetime),
      x.md_dondathangphanxuong_cdh_id,
      x.md_dondathangphanxuong_id
    FROM md_dondathangphanxuong_cdh x
    JOIN p ON p.md_sanpham_id=x.md_sanpham_id
    JOIN lsx ON lsx.md_dondathangphanxuong_id=x.md_dondathangphanxuong_id
    UNION ALL
    SELECT
      'LSX_CDH',p.ma_sanpham,
      CAST(x.sl_dat AS decimal(18,4)),
      CAST(x.sl_giamhanngach AS decimal(18,4)),
      CAST(x.sl_hanngach AS decimal(18,4)),
      CAST(x.sl_chiato AS decimal(18,4)),
      CAST(x.sl_chiato2 AS decimal(18,4)),
      CAST(x.sl_layton AS decimal(18,4)),
      CAST(x.ngaytao AS datetime),
      CAST(x.ngaycapnhat AS datetime),
      x.md_lenhsanxuat_tosx_cdh_id,
      x.md_lenhsanxuat_tosx_id
    FROM md_lenhsanxuat_tosx_cdh x
    JOIN p ON p.md_sanpham_id=x.md_sanpham_id
    JOIN lsx ON lsx.md_lenhsanxuat_id=x.md_lenhsanxuat_id
)
SELECT row_type,item,n1,n2,n3,n4,n5,n6,
       CONVERT(varchar(19),dt1,120) AS dt1,
       CONVERT(varchar(19),dt2,120) AS dt2,
       s1,s2
FROM src
ORDER BY row_type,item,dt1