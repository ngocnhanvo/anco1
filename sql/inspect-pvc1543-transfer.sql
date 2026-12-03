WITH voucher AS (
    SELECT v.md_vanchuyennoibo_id, v.md_trangthai_id, v.denkho
    FROM dbo.md_vanchuyennoibo v
    JOIN dbo.md_kho s ON s.md_kho_id=v.tukho
    JOIN dbo.md_kho d ON d.md_kho_id=v.denkho
    WHERE v.sochungtu=N'PVC/01543/26'
      AND s.ten_kho=N'KHO TP THEO LSX' AND d.ten_kho=N'KHO TP THEO PO'
)
SELECT (SELECT COUNT(*) FROM voucher) AS voucher_count,
       CASE WHEN (SELECT COUNT(*) FROM voucher)=1 THEN
         (SELECT MAX(CASE WHEN md_trangthai_id IN ('SOANTHAO','DANHAN','HIEULUC') THEN md_trangthai_id ELSE 'OTHER' END) FROM voucher)
       ELSE 'UNVERIFIED' END AS voucher_state,
       (SELECT COUNT(*) FROM dbo.md_vanchuyennoibo_cdvc c JOIN voucher v ON v.md_vanchuyennoibo_id=c.md_vanchuyennoibo_id) AS detail_count,
       (SELECT COALESCE(SUM(c.soluong_muonchuyen),0) FROM dbo.md_vanchuyennoibo_cdvc c JOIN voucher v ON v.md_vanchuyennoibo_id=c.md_vanchuyennoibo_id) AS requested,
       (SELECT COALESCE(SUM(c.soluong_dichchuyen),0) FROM dbo.md_vanchuyennoibo_cdvc c JOIN voucher v ON v.md_vanchuyennoibo_id=c.md_vanchuyennoibo_id) AS actual,
       (SELECT COALESCE(SUM(c.soluong_dachuyen),0) FROM dbo.md_vanchuyennoibo_cdvc c JOIN voucher v ON v.md_vanchuyennoibo_id=c.md_vanchuyennoibo_id) AS transferred,
       (SELECT COUNT(*) FROM dbo.md_kho_giaodich gd JOIN voucher v ON gd.md_kho_id=v.denkho WHERE gd.dongnhapxuat=N'PVC/01543/26') AS receiving_count,
       (SELECT COALESCE(SUM(gd.soluong_dichchuyen),0) FROM dbo.md_kho_giaodich gd JOIN voucher v ON gd.md_kho_id=v.denkho WHERE gd.dongnhapxuat=N'PVC/01543/26') AS receiving_quantity
-- verification rerun after UI HIEULUC 2026-12-03T02:34Z
