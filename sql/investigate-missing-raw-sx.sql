WITH d AS (
  SELECT *
  FROM c_donmuahang
  WHERE sochungtu='DMH/00882/26'
),
p AS (
  SELECT md_sanpham_id,ma_sanpham
  FROM md_sanpham
  WHERE ma_sanpham='74-11003-03'
)
SELECT
  'DMH_HEADER' AS row_type,
  d.sochungtu AS ref1,
  d.md_trangthai_id AS status1,
  CAST(d.tong_tienhang AS decimal(18,2)) AS n1,
  CAST(d.tong_tatca AS decimal(18,2)) AS n2,
  CAST(NULL AS decimal(18,4)) AS n3,
  CAST(NULL AS decimal(18,4)) AS n4,
  CAST(NULL AS decimal(18,4)) AS n5,
  d.c_donmuahang_id AS s1,
  ISNULL(d.phieunhapkho,'') AS s2,
  ISNULL(d.phieuXNNK,'') AS s3
FROM d

UNION ALL

SELECT
  'DMH_LINE',
  d.sochungtu,
  d.md_trangthai_id,
  CAST(c.sl_dadat AS decimal(18,4)),
  CAST(c.sl_hanngach AS decimal(18,4)),
  CAST(c.dongiamua AS decimal(18,4)),
  CAST(c.thanhtien AS decimal(18,4)),
  CAST(c.thanhtienThue AS decimal(18,4)),
  c.c_donmuahang_cdmh_id,
  p.ma_sanpham,
  ISNULL(CAST(c.thue AS varchar(100)),'')
FROM d
JOIN c_donmuahang_cdmh c ON c.c_donmuahang_id=d.c_donmuahang_id
JOIN p ON p.md_sanpham_id=c.md_sanpham_id

UNION ALL

SELECT
  'NK_HEADER',
  n.sochungtu,
  n.trangthai,
  CAST(NULL AS decimal(18,4)),
  CAST(NULL AS decimal(18,4)),
  CAST(NULL AS decimal(18,4)),
  CAST(NULL AS decimal(18,4)),
  CAST(NULL AS decimal(18,4)),
  n.md_nhapkho_ncc_id,
  CONVERT(varchar(19),n.ngayhieuluc,120),
  ISNULL(n.phieuXNNK,'')
FROM d
JOIN md_nhapkho_ncc n ON n.c_donmuahang_id LIKE '%' + d.c_donmuahang_id + '%'

UNION ALL

SELECT
  'NK_LINE',
  n.sochungtu,
  n.trangthai,
  CAST(x.tong_sl_dat AS decimal(18,4)),
  CAST(x.sl_danhap AS decimal(18,4)),
  CAST(x.sl_nhap AS decimal(18,4)),
  CAST(x.sl_muonnhap AS decimal(18,4)),
  CAST(x.sl_nhap2 AS decimal(18,4)),
  x.md_nhapkho_ncc_dh_id,
  p.ma_sanpham,
  ISNULL(x.so_dmh,'')
FROM d
JOIN md_nhapkho_ncc n ON n.c_donmuahang_id LIKE '%' + d.c_donmuahang_id + '%'
JOIN md_nhapkho_ncc_dh x ON x.md_nhapkho_ncc_id=n.md_nhapkho_ncc_id
JOIN p ON p.md_sanpham_id=x.md_sanpham_id

ORDER BY row_type,ref1,s1