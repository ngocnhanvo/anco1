WITH p AS (
  SELECT md_sanpham_id,ma_sanpham
  FROM md_sanpham
  WHERE ma_sanpham='74-11003-03'
)
SELECT
  d.sochungtu,
  d.so_donmuahang,
  d.donhang_thamchieu,
  d.md_trangthai_id,
  CONVERT(varchar(19),d.ngaydonhang,120) AS ngaydonhang,
  d.c_kehoachdathang_dhncc_id,
  d.c_kehoachmuavt_id,
  c.c_donmuahang_cdmh_id,
  p.ma_sanpham,
  c.sl_dadat,
  c.sl_dadat2,
  c.sl_hanngach,
  c.sl_tonkho,
  c.saiso,
  c.dongiamua,
  c.giachuan,
  c.thanhtien,
  c.thanhtienThue,
  c.md_donvitinhsanpham_id,
  d.md_doitackinhdoanh_id
FROM c_donmuahang d
JOIN c_donmuahang_cdmh c ON c.c_donmuahang_id=d.c_donmuahang_id
JOIN p ON p.md_sanpham_id=c.md_sanpham_id
WHERE d.ngaydonhang >= '2026-08-01'
  AND d.ngaydonhang < '2026-10-01'
ORDER BY d.ngaydonhang,d.sochungtu