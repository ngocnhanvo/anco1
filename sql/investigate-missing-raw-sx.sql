WITH p AS (
  SELECT md_sanpham_id,ma_sanpham
  FROM md_sanpham
  WHERE ma_sanpham='74-11003-03'
),
l AS (
  SELECT md_lenhsanxuat_id
  FROM md_lenhsanxuat
  WHERE sochungtu='LSX/00343/26'
),
kht AS (
  SELECT *
  FROM c_kehoachdathang_dhncc
  WHERE donhang='005/ANNAMANCO-26'
     OR sctdathang='005/ANNAMANCO-26'
     OR chungtu='005/ANNAMANCO-26'
)
SELECT
  'LSX_CDH' AS row_type,
  'LSX/00343/26' AS ref1,
  p.ma_sanpham AS item,
  CAST(c.sl_dat AS decimal(18,4)) AS n1,
  CAST(c.sl_chiato AS decimal(18,4)) AS n2,
  CAST(c.sl_chiato2 AS decimal(18,4)) AS n3,
  CAST(c.sl_datncc AS decimal(18,4)) AS n4,
  CAST(c.sl_datncc2 AS decimal(18,4)) AS n5,
  c.md_lenhsanxuat_tosx_id AS s1,
  c.macuoi AS s2,
  c.mathaydoi AS s3
FROM md_lenhsanxuat_tosx_cdh c
JOIN l ON l.md_lenhsanxuat_id=c.md_lenhsanxuat_id
JOIN p ON p.md_sanpham_id=c.md_sanpham_id

UNION ALL

SELECT
  'KHT_NCC',
  k.donhang,
  p.ma_sanpham,
  CAST(c.soluong AS decimal(18,4)),
  CAST(NULL AS decimal(18,4)),
  CAST(NULL AS decimal(18,4)),
  CAST(NULL AS decimal(18,4)),
  CAST(NULL AS decimal(18,4)),
  k.c_kehoachdathang_dhncc_id,
  ISNULL(k.sctdathang,''),
  ISNULL(k.chungtu,'')
FROM kht k
JOIN c_kehoachdathang_dhncc_cdh c ON c.c_kehoachdathang_dhncc_id=k.c_kehoachdathang_dhncc_id
JOIN p ON p.md_sanpham_id=c.md_sanpham_id

UNION ALL

SELECT
  'DMH',
  d.sochungtu,
  p.ma_sanpham,
  CAST(c.sl_dadat AS decimal(18,4)),
  CAST(c.sl_dadat2 AS decimal(18,4)),
  CAST(c.sl_hanngach AS decimal(18,4)),
  CAST(c.sl_tonkho AS decimal(18,4)),
  CAST(NULL AS decimal(18,4)),
  d.c_donmuahang_id,
  ISNULL(d.md_trangthai_id,''),
  ISNULL(d.donhang_thamchieu,'')
FROM c_donmuahang d
JOIN c_donmuahang_cdmh c ON c.c_donmuahang_id=d.c_donmuahang_id
JOIN p ON p.md_sanpham_id=c.md_sanpham_id
WHERE d.c_kehoachdathang_dhncc_id IN (SELECT c_kehoachdathang_dhncc_id FROM kht)

ORDER BY row_type,ref1,s1