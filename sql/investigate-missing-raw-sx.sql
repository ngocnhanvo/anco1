WITH target_lsx AS (
    SELECT l.md_lenhsanxuat_id,l.sochungtu
    FROM md_lenhsanxuat l
    JOIN c_kehoachdathang kh ON kh.c_kehoachdathang_id=l.c_kehoachdathang_id
    JOIN c_danhsachdathang d ON d.c_danhsachdathang_id=kh.c_danhsachdathang_id
    WHERE d.so_po='005/ANNAMANCO-26' AND l.sochungtu='LSX/00343/26'
),
target_products AS (
    SELECT md_sanpham_id,ma_sanpham
    FROM md_sanpham
    WHERE ma_sanpham IN ('74-11003-03-07','74-11003-03-08','74-11003-03')
),
cdh AS (
    SELECT
      'CDH' AS row_type,
      p.ma_sanpham AS item,
      CAST(c.sl_dat AS decimal(18,4)) AS n1,
      CAST(c.sl_giamhanngach AS decimal(18,4)) AS n2,
      CAST(c.sl_chiato AS decimal(18,4)) AS n3,
      CAST(c.sl_chiato2 AS decimal(18,4)) AS n4,
      CAST(c.sl_layton AS decimal(18,4)) AS n5,
      CAST(c.sl_nkton AS decimal(18,4)) AS n6,
      CAST(c.sl_nhapkho AS decimal(18,4)) AS n7,
      CAST(c.sl_dahoanthanh AS decimal(18,4)) AS n8,
      c.md_lenhsanxuat_tosx_id AS s1,
      c.macuoi AS s2,
      c.mathaydoi AS s3,
      CAST(NULL AS varchar(100)) AS s4
    FROM md_lenhsanxuat_tosx_cdh c
    JOIN target_lsx l ON l.md_lenhsanxuat_id=c.md_lenhsanxuat_id
    JOIN md_sanpham p ON p.md_sanpham_id=c.md_sanpham_id
    WHERE p.ma_sanpham IN ('74-11003-03-07','74-11003-03-08')
),
vattu AS (
    SELECT
      'VATTU' AS row_type,
      p.ma_sanpham AS item,
      CAST(v.soluong AS decimal(18,4)) AS n1,
      CAST(v.sl_giamhanngach AS decimal(18,4)) AS n2,
      CAST(v.sl_hanngach AS decimal(18,4)) AS n3,
      CAST(v.sl_backup AS decimal(18,4)) AS n4,
      CAST(v.sl_backup2 AS decimal(18,4)) AS n5,
      CAST(NULL AS decimal(18,4)) AS n6,
      CAST(NULL AS decimal(18,4)) AS n7,
      CAST(NULL AS decimal(18,4)) AS n8,
      v.md_lenhsanxuat_tosx_id AS s1,
      v.sp1 AS s2,
      v.sp2 AS s3,
      v.sp3 AS s4
    FROM md_lenhsanxuat_tosx_vattu v
    JOIN target_lsx l ON l.md_lenhsanxuat_id=v.md_lenhsanxuat_id
    JOIN md_sanpham p ON p.md_sanpham_id=v.md_sanpham_id
    WHERE v.sp1 IN ('74-11003-03-07','74-11003-03-08')
),
backup AS (
    SELECT
      'BACKUP' AS row_type,
      p.ma_sanpham AS item,
      CAST(b.soluong AS decimal(18,4)) AS n1,
      CAST(NULL AS decimal(18,4)) AS n2,
      CAST(NULL AS decimal(18,4)) AS n3,
      CAST(NULL AS decimal(18,4)) AS n4,
      CAST(NULL AS decimal(18,4)) AS n5,
      CAST(NULL AS decimal(18,4)) AS n6,
      CAST(NULL AS decimal(18,4)) AS n7,
      CAST(NULL AS decimal(18,4)) AS n8,
      b.md_lenhsanxuat_tosx_id AS s1,
      b.sp1 AS s2,
      b.sp2 AS s3,
      b.sp3 AS s4
    FROM md_lenhsanxuat_tosx_vattuBackup b
    JOIN target_lsx l ON l.md_lenhsanxuat_id=b.md_lenhsanxuat_id
    JOIN md_sanpham p ON p.md_sanpham_id=b.vt
    WHERE b.sp1 IN ('74-11003-03-07','74-11003-03-08')
),
dkl AS (
    SELECT
      'DKLHTTP' AS row_type,
      p.ma_sanpham AS item,
      CAST(x.sl_lsx AS decimal(18,4)) AS n1,
      CAST(x.sl_tonkho AS decimal(18,4)) AS n2,
      CAST(x.sl_layton AS decimal(18,4)) AS n3,
      CAST(x.sl_layton1 AS decimal(18,4)) AS n4,
      CAST(NULL AS decimal(18,4)) AS n5,
      CAST(NULL AS decimal(18,4)) AS n6,
      CAST(NULL AS decimal(18,4)) AS n7,
      CAST(NULL AS decimal(18,4)) AS n8,
      x.md_lenhsanxuat_tosx_id AS s1,
      x.macuoi AS s2,
      CAST(NULL AS varchar(100)) AS s3,
      CAST(NULL AS varchar(100)) AS s4
    FROM md_lenhsanxuat_tosx_dklhttp x
    JOIN md_lenhsanxuat_tosx t ON t.md_lenhsanxuat_tosx_id=x.md_lenhsanxuat_tosx_id
    JOIN target_lsx l ON l.md_lenhsanxuat_id=t.md_lenhsanxuat_id
    JOIN md_sanpham p ON p.md_sanpham_id=x.md_sanpham_id
    WHERE p.ma_sanpham IN ('74-11003-03-07','74-11003-03-08')
),
move4 AS (
    SELECT
      'MOVE' AS row_type,
      p.ma_sanpham AS item,
      CAST(cd.soluong_muonchuyen AS decimal(18,4)) AS n1,
      CAST(cd.soluong_dichchuyen AS decimal(18,4)) AS n2,
      CAST(cd.soluong_dachuyen AS decimal(18,4)) AS n3,
      CAST(cd.sl_tonkhoDK AS decimal(18,4)) AS n4,
      CAST(cd.sl_tonkhoTK AS decimal(18,4)) AS n5,
      CAST(NULL AS decimal(18,4)) AS n6,
      CAST(NULL AS decimal(18,4)) AS n7,
      CAST(NULL AS decimal(18,4)) AS n8,
      v.sochungtu AS s1,
      v.md_trangthai_id AS s2,
      v.chungtu_lenhsx AS s3,
      CASE WHEN ISNULL(v.laytonTP,0)=1 THEN 'laytonTP' ELSE '' END AS s4
    FROM md_vanchuyennoibo v
    JOIN md_vanchuyennoibo_cdvc cd ON cd.md_vanchuyennoibo_id=v.md_vanchuyennoibo_id
    JOIN md_sanpham p ON p.md_sanpham_id=cd.md_sanpham_id
    WHERE v.donhang_thamchieu='005/ANNAMANCO-26'
      AND p.ma_sanpham IN ('74-11003-03-07','74-11003-03-08')
)
SELECT row_type,item,n1,n2,n3,n4,n5,n6,n7,n8,s1,s2,s3,s4 FROM cdh
UNION ALL SELECT row_type,item,n1,n2,n3,n4,n5,n6,n7,n8,s1,s2,s3,s4 FROM vattu
UNION ALL SELECT row_type,item,n1,n2,n3,n4,n5,n6,n7,n8,s1,s2,s3,s4 FROM backup
UNION ALL SELECT row_type,item,n1,n2,n3,n4,n5,n6,n7,n8,s1,s2,s3,s4 FROM dkl
UNION ALL SELECT row_type,item,n1,n2,n3,n4,n5,n6,n7,n8,s1,s2,s3,s4 FROM move4
ORDER BY row_type,item,s1