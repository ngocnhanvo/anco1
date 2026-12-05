SELECT
    DB_NAME() AS database_name,
    (
        SELECT d.sochungtu, d.donhang_thamchieu, d.md_trangthai_id, d.ngaycapnhat
        FROM c_donmuahang d
        WHERE d.c_donmuahang_id = N'851a8741b9ee4e9ab7c686c8046c64b8'
        FOR JSON PATH
    ) AS donmuahang_json,
    (
        SELECT sp.ma_sanpham, cd.sl_dadat, cd.sl_hanngach, cd.ngaycapnhat
        FROM c_donmuahang_cdmh cd
        JOIN md_sanpham sp ON sp.md_sanpham_id = cd.md_sanpham_id
        WHERE cd.c_donmuahang_cdmh_id = N'90bca4f187eb4b4793fe4ef20f087086'
        FOR JSON PATH
    ) AS cdmh_json,
    (
        SELECT sp.ma_sanpham, v.soluong, v.sl_hanngach,
               v.soluong - ISNULL(v.sl_hanngach,0) AS con_thieu_hanngach,
               v.sp1, v.sp2, v.sp3, v.ngaycapnhat
        FROM md_lenhsanxuat_tosx_vattu v
        JOIN md_sanpham sp ON sp.md_sanpham_id = v.md_sanpham_id
        WHERE v.md_lenhsanxuat_tosx_vattu_id = N'cfca46311106442bbba2af572229bbd6'
        FOR JSON PATH
    ) AS vattu_json,
    (
        SELECT c.lsxCT, c.lsxTen, c.sp1, c.sl_dat, c.sl_chiato, c.sl_dahoanthanh, c.sl_nhapkho
        FROM md_lenhsanxuat_tosx_cdh c
        WHERE c.md_lenhsanxuat_tosx_cdh_id = N'0de884f1d829477f9c6960d39e3c28c7'
        FOR JSON PATH
    ) AS cdh_json