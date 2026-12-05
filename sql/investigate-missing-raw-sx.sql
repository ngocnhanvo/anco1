WITH sp AS (
  SELECT *
  FROM md_sanpham
  WHERE ma_sanpham IN ('74-11003-03','001-006','003-043','900-101')
),
bom AS (
  SELECT
    b.md_sanpham_bom_id,
    p.ma_sanpham AS ma_cha,
    b.ten_phienban,
    b.trangthai,
    b.hoatdong,
    b.ngay_hieuluc,
    b.ngaytao,
    b.ngaycapnhat
  FROM md_sanpham_bom b
  JOIN md_sanpham p ON p.md_sanpham_id=b.md_sanpham_id
  WHERE p.ma_sanpham='74-11003-03'
),
bomvt AS (
  SELECT
    'BOMVT' AS row_type,
    b.ma_cha AS item,
    child.ma_sanpham AS child_item,
    CAST(v.soluong AS varchar(100)) AS c1,
    CAST(v.lavt AS varchar(100)) AS c2,
    CAST(v.hoatdong AS varchar(100)) AS c3,
    b.ten_phienban AS c4,
    b.trangthai AS c5,
    CONVERT(varchar(19),b.ngay_hieuluc,120) AS c6,
    v.md_sanpham_bom_vattu_id AS c7,
    b.md_sanpham_bom_id AS c8
  FROM bom b
  JOIN md_sanpham_bom_vattu v ON v.md_sanpham_bom_id=b.md_sanpham_bom_id
  JOIN md_sanpham child ON child.md_sanpham_id=v.md_sanpham_id
),
master AS (
  SELECT
    'PRODUCT' AS row_type,
    s.ma_sanpham AS item,
    CAST(NULL AS varchar(100)) AS child_item,
    CAST(s.sanpham AS varchar(100)) AS c1,
    CAST(s.ban_thanhpham AS varchar(100)) AS c2,
    CAST(s.vattu AS varchar(100)) AS c3,
    CAST(s.muangoai AS varchar(100)) AS c4,
    ISNULL(s.nhacungung,'') AS c5,
    ISNULL(s.phongbanId,'') AS c6,
    ISNULL(s.md_phanxuong_id,'') AS c7,
    ISNULL(s.md_to_id,'') AS c8
  FROM sp s
)
SELECT row_type,item,child_item,c1,c2,c3,c4,c5,c6,c7,c8 FROM master
UNION ALL
SELECT row_type,item,child_item,c1,c2,c3,c4,c5,c6,c7,c8 FROM bomvt
ORDER BY row_type,item,child_item