SELECT
    DB_NAME() AS database_name,
    (
        SELECT
            d.c_donmuahang_id,
            d.md_trangthai_id,
            d.sochungtu,
            d.so_donmuahang,
            d.phieunhapkho,
            d.donhang_thamchieu,
            d.sctdathang,
            d.sctkehoach,
            d.bosung,
            d.ngaydonhang,
            d.ngayxacnhan,
            d.ngayhieuluc,
            d.ngayketthuc,
            d.ngaycapnhat,
            d.hoatdong
        FROM c_donmuahang d
        WHERE d.c_donmuahang_id = N'851a8741b9ee4e9ab7c686c8046c64b8'
        FOR JSON PATH
    ) AS donmuahang_json,
    (
        SELECT
            cd.c_donmuahang_cdmh_id,
            cd.c_donmuahang_id,
            sp.ma_sanpham,
            cd.sl_dadat,
            cd.sl_dadat2,
            cd.sl_tonkho,
            cd.sl_hanngach,
            cd.saiso,
            cd.ngaycapnhat,
            cd.hoatdong
        FROM c_donmuahang_cdmh cd
        JOIN md_sanpham sp ON sp.md_sanpham_id = cd.md_sanpham_id
        WHERE cd.c_donmuahang_cdmh_id = N'90bca4f187eb4b4793fe4ef20f087086'
        FOR JSON PATH
    ) AS cdmh_json,
    (
        SELECT
            sp.ma_sanpham,
            v.md_lenhsanxuat_tosx_vattu_id,
            v.soluong,
            v.sl_hanngach,
            v.sl_giamhanngach,
            v.sp1,
            v.sp2,
            v.sp3,
            v.ngaycapnhat
        FROM md_lenhsanxuat_tosx_vattu v
        JOIN md_sanpham sp ON sp.md_sanpham_id = v.md_sanpham_id
        WHERE v.md_lenhsanxuat_tosx_vattu_id = N'cfca46311106442bbba2af572229bbd6'
        FOR JSON PATH
    ) AS vattu_target_json