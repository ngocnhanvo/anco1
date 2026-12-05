SELECT
    DB_NAME() AS database_name,
    (
        SELECT d.sochungtu, d.donhang_thamchieu, d.md_trangthai_id, d.ngaycapnhat
        FROM c_donmuahang d
        WHERE d.c_donmuahang_id = N'851a8741b9ee4e9ab7c686c8046c64b8'
        FOR JSON PATH
    ) AS donmuahang_json,
    (
        SELECT sp.ma_sanpham, cd.sl_dadat, cd.sl_hanngach,
               cd.sl_dadat - ISNULL(cd.sl_hanngach,0) AS sl_con_thieu,
               cd.ngaycapnhat
        FROM c_donmuahang_cdmh cd
        JOIN md_sanpham sp ON sp.md_sanpham_id = cd.md_sanpham_id
        WHERE cd.c_donmuahang_cdmh_id = N'90bca4f187eb4b4793fe4ef20f087086'
        FOR JSON PATH
    ) AS cdmh_json,
    (
        SELECT sp.ma_sanpham, v.soluong, v.sl_hanngach,
               v.soluong - ISNULL(v.sl_hanngach,0) AS chua_cap_hanngach,
               v.sp1, v.sp2, v.sp3
        FROM md_lenhsanxuat_tosx_vattu v
        JOIN md_sanpham sp ON sp.md_sanpham_id = v.md_sanpham_id
        WHERE v.md_lenhsanxuat_tosx_vattu_id = N'cfca46311106442bbba2af572229bbd6'
        FOR JSON PATH
    ) AS vattu_json,
    (
        SELECT COUNT(*) AS pending_count
        FROM md_nhapkho_ncc n
        WHERE n.c_donmuahang_id LIKE N'%851a8741b9ee4e9ab7c686c8046c64b8%'
          AND ISNULL(n.trangthai,N'') <> N'HIEULUC'
        FOR JSON PATH
    ) AS pending_count_json,
    (
        SELECT TOP (20) n.*
        FROM md_nhapkho_ncc n
        WHERE n.c_donmuahang_id LIKE N'%851a8741b9ee4e9ab7c686c8046c64b8%'
          AND ISNULL(n.trangthai,N'') <> N'HIEULUC'
        ORDER BY n.ngaycapnhat DESC
        FOR JSON PATH
    ) AS pending_rows_json