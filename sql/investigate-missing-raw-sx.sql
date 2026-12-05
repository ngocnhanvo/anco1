SELECT
  sp.ma_sanpham,
  c.sl_dadat,
  c.sl_hanngach,
  c.dongiamua,
  c.thanhtien,
  c.thanhtienThue,
  c.thue,
  c.saiso,
  c.sl_dadat2
FROM c_donmuahang d
JOIN c_donmuahang_cdmh c ON c.c_donmuahang_id=d.c_donmuahang_id
JOIN md_sanpham sp ON sp.md_sanpham_id=c.md_sanpham_id
WHERE d.sochungtu='DMH/00882/26'
ORDER BY sp.ma_sanpham