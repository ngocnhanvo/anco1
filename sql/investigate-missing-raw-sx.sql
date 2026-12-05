WITH kh AS (
  SELECT k.c_kehoachdathang_id,k.c_nhucauvattu_id
  FROM c_kehoachdathang k
  JOIN c_danhsachdathang d ON d.c_danhsachdathang_id=k.c_danhsachdathang_id
  WHERE d.so_po='005/ANNAMANCO-26'
),
p AS (
  SELECT md_sanpham_id,ma_sanpham
  FROM md_sanpham
  WHERE ma_sanpham='74-11003-03'
),
nc AS (
  SELECT DISTINCT n.c_nhucauvattu_id,n.ten_nhucau,n.c_yeucaumuavt_id,n.datinh_nhucau
  FROM c_nhucauvattu n
  JOIN c_nhucauvattu_dhpx x ON x.c_nhucauvattu_id=n.c_nhucauvattu_id
  JOIN kh ON kh.c_kehoachdathang_id=x.c_kehoachdathang_id
),
r AS (
  SELECT
    'NCVT' AS row_type,
    n.ten_nhucau AS ref1,
    CAST(y.soluong AS decimal(18,4)) AS n1,
    CAST(y.sl_duyetmua AS decimal(18,4)) AS n2,
    CAST(NULL AS decimal(18,4)) AS n3,
    CAST(NULL AS decimal(18,4)) AS n4,
    n.c_nhucauvattu_id AS s1,
    ISNULL(n.c_yeucaumuavt_id,'') AS s2,
    CAST(n.datinh_nhucau AS varchar(50)) AS s3
  FROM nc n
  JOIN c_nhucauvattu_ycmvt y ON y.c_nhucauvattu_id=n.c_nhucauvattu_id
  JOIN p ON p.md_sanpham_id=y.md_sanpham_id

  UNION ALL

  SELECT
    'YCMVT',
    y.sochungtu,
    CAST(c.soluong_yeucau AS decimal(18,4)),
    CAST(NULL AS decimal(18,4)),
    CAST(NULL AS decimal(18,4)),
    CAST(NULL AS decimal(18,4)),
    y.c_yeucaumuavt_id,
    ISNULL(y.c_kehoachmuavt_id,''),
    y.md_trangthai_id
  FROM c_yeucaumuavt y
  JOIN nc n ON n.c_nhucauvattu_id=y.c_nhucauvattu_id
  JOIN c_yeucaumuavt_cdh c ON c.c_yeucaumuavt_id=y.c_yeucaumuavt_id
  JOIN p ON p.md_sanpham_id=c.md_sanpham_id

  UNION ALL

  SELECT
    'KHMVT',
    k.sochungtu,
    CAST(c.sl_can AS decimal(18,4)),
    CAST(c.sl_denghi AS decimal(18,4)),
    CAST(c.sl_duyet AS decimal(18,4)),
    CAST(c.sl_duyet2 AS decimal(18,4)),
    k.c_kehoachmuavt_id,
    CAST(c.sl_conlai AS varchar(100)),
    k.md_trangthai_id
  FROM c_kehoachmuavt k
  JOIN c_kehoachmuavt_cdh c ON c.c_kehoachmuavt_id=k.c_kehoachmuavt_id
  JOIN p ON p.md_sanpham_id=c.md_sanpham_id
  WHERE EXISTS (
    SELECT 1 FROM c_yeucaumuavt y
    JOIN nc n ON n.c_nhucauvattu_id=y.c_nhucauvattu_id
    WHERE y.c_kehoachmuavt_id LIKE '%' + k.sochungtu + '%'
       OR y.c_kehoachmuavt_id LIKE '%' + k.c_kehoachmuavt_id + '%'
  )

  UNION ALL

  SELECT
    'DMH',
    d.sochungtu,
    CAST(c.sl_dadat AS decimal(18,4)),
    CAST(c.sl_dadat2 AS decimal(18,4)),
    CAST(c.sl_hanngach AS decimal(18,4)),
    CAST(c.sl_tonkho AS decimal(18,4)),
    d.c_donmuahang_id,
    ISNULL(d.c_kehoachmuavt_id,''),
    d.md_trangthai_id
  FROM c_donmuahang d
  JOIN c_donmuahang_cdmh c ON c.c_donmuahang_id=d.c_donmuahang_id
  JOIN p ON p.md_sanpham_id=c.md_sanpham_id
  WHERE EXISTS (
    SELECT 1 FROM c_kehoachmuavt k
    JOIN c_kehoachmuavt_cdh kc ON kc.c_kehoachmuavt_id=k.c_kehoachmuavt_id
    JOIN p p2 ON p2.md_sanpham_id=kc.md_sanpham_id
    WHERE d.c_kehoachmuavt_id=k.c_kehoachmuavt_id
  )
)
SELECT row_type,ref1,n1,n2,n3,n4,s1,s2,s3
FROM r
ORDER BY row_type,ref1