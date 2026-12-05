WITH parent AS (
  SELECT md_sanpham_id,ma_sanpham
  FROM md_sanpham
  WHERE ma_sanpham='74-11003-03-08'
),
b AS (
  SELECT TOP 1 bom.*
  FROM md_sanpham_bom bom
  JOIN parent p ON p.md_sanpham_id=bom.md_sanpham_id
  WHERE bom.ngay_hieuluc <= '2026-09-09T23:59:59'
  ORDER BY bom.ngay_hieuluc DESC
)
SELECT
  p.ma_sanpham AS ma_cha,
  c.ma_sanpham AS ma_con,
  v.soluong AS dinhmuc,
  v.lavt,
  c.sanpham,
  c.ban_thanhpham,
  c.vattu,
  c.muangoai,
  ISNULL(c.nhacungung,'') AS nhacungung,
  ISNULL(c.phongbanId,'') AS phongbanId,
  b.ten_phienban,
  b.trangthai,
  b.hoatdong,
  CONVERT(varchar(19),b.ngay_hieuluc,120) AS bom_ngay_hieuluc,
  CONVERT(varchar(19),v.ngaytao,120) AS dong_bom_ngaytao
FROM b
JOIN parent p ON 1=1
JOIN md_sanpham_bom_vattu v ON v.md_sanpham_bom_id=b.md_sanpham_bom_id
JOIN md_sanpham c ON c.md_sanpham_id=v.md_sanpham_id
WHERE v.sanphamId=p.md_sanpham_id
ORDER BY c.ma_sanpham