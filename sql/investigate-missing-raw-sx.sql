WITH p AS (
  SELECT md_sanpham_id,ma_sanpham
  FROM md_sanpham
  WHERE ma_sanpham IN ('74-11003-03-08','74-11003-03')
),
v AS (
  SELECT *
  FROM md_vanchuyennoibo
  WHERE sochungtu IN ('PVC/01152/26','PVC/01153/26')
),
rows AS (
  SELECT
    'PVC' AS row_type,
    x.sochungtu AS ref,
    CAST(NULL AS varchar(100)) AS item,
    CAST(NULL AS decimal(18,4)) AS qty,
    x.md_trangthai_id AS state,
    CONVERT(varchar(19),x.ngaytao,120) AS dt1,
    CONVERT(varchar(19),x.ngayxacnhan,120) AS dt2,
    CONVERT(varchar(19),x.ngayhieuluc,120) AS dt3,
    CONVERT(varchar(19),x.ngaycapnhat,120) AS dt4,
    x.nguoitao AS u1,
    x.nguoicapnhat AS u2,
    CAST(x.laytonTP AS varchar(10)) AS extra1,
    x.c_doichieuhangton_id AS extra2
  FROM v x
  UNION ALL
  SELECT
    'PVC_DETAIL',x.sochungtu,p.ma_sanpham,
    CAST(cd.soluong_dichchuyen AS decimal(18,4)),
    CAST(NULL AS varchar(100)),
    CONVERT(varchar(19),cd.ngaytao,120),
    CONVERT(varchar(19),cd.ngaycapnhat,120),
    CAST(NULL AS varchar(19)),
    CAST(NULL AS varchar(19)),
    cd.nguoitao,cd.nguoicapnhat,
    CAST(cd.soluong_dachuyen AS varchar(100)),
    cd.tukho
  FROM v x
  JOIN md_vanchuyennoibo_cdvc cd ON cd.md_vanchuyennoibo_id=x.md_vanchuyennoibo_id
  JOIN p ON p.md_sanpham_id=cd.md_sanpham_id
  WHERE p.ma_sanpham='74-11003-03-08'
  UNION ALL
  SELECT
    'KHO_GD',g.dongvanchuyen,p.ma_sanpham,
    CAST(g.soluong_dichchuyen AS decimal(18,4)),
    g.kieuchuyen,
    CONVERT(varchar(19),g.ngaytao,120),
    CONVERT(varchar(19),g.ngaycapnhat,120),
    CONVERT(varchar(19),g.ngaychuyen,120),
    CAST(NULL AS varchar(19)),
    g.nguoitao,g.nguoicapnhat,
    CAST(g.sanxuat AS varchar(100)),
    g.md_kho_id
  FROM md_kho_giaodich g
  JOIN p ON p.md_sanpham_id=g.md_sanpham_id
  WHERE g.dongvanchuyen IN ('PVC/01152/26','PVC/01153/26')
    AND p.ma_sanpham='74-11003-03-08'
  UNION ALL
  SELECT
    'RAW_VATTU','LSX/00343/26',p.ma_sanpham,
    CAST(x.soluong AS decimal(18,4)),
    CAST(x.hoatdong AS varchar(100)),
    CONVERT(varchar(19),x.ngaytao,120),
    CONVERT(varchar(19),x.ngaycapnhat,120),
    CAST(NULL AS varchar(19)),
    CAST(NULL AS varchar(19)),
    x.nguoitao,x.nguoicapnhat,
    x.sp1,
    x.md_lenhsanxuat_tosx_id
  FROM md_lenhsanxuat_tosx_vattu x
  JOIN p ON p.md_sanpham_id=x.md_sanpham_id
  JOIN md_lenhsanxuat l ON l.md_lenhsanxuat_id=x.md_lenhsanxuat_id
  WHERE l.sochungtu='LSX/00343/26'
    AND p.ma_sanpham='74-11003-03'
    AND x.sp1='74-11003-03-08'
)
SELECT row_type,ref,item,qty,state,dt1,dt2,dt3,dt4,u1,u2,extra1,extra2
FROM rows
ORDER BY ref,row_type,dt1,item