SELECT
    DB_NAME() AS database_name,
    (
        SELECT
            sp.ma_sanpham,
            v.md_lenhsanxuat_tosx_vattu_id,
            v.md_lenhsanxuat_id,
            v.soluong,
            v.sl_hanngach,
            v.sl_giamhanngach,
            v.sp1,
            v.sp2,
            v.sp3,
            v.ngaycapnhat
        FROM md_lenhsanxuat_tosx_vattu v
        JOIN md_sanpham sp ON sp.md_sanpham_id = v.md_sanpham_id
        WHERE v.md_lenhsanxuat_id = N'6f1d3000b24a47f4b133245870597fcf'
          AND sp.ma_sanpham IN (N'74-11003-03', N'001-006', N'003-043', N'900-101')
          AND ISNULL(v.sp1,N'') = N'74-11003-03-08'
          AND ISNULL(v.sp2,N'') = N'74-11003-03-08'
          AND ISNULL(v.sp3,N'') = N'74-11003-03-08'
        ORDER BY sp.ma_sanpham
        FOR JSON PATH
    ) AS vattu_json,
    (
        SELECT TOP (50)
            cd.c_donmuahang_cdmh_id,
            cd.c_donmuahang_id,
            sp.ma_sanpham,
            cd.sl_dadat,
            cd.sl_dadat2,
            cd.sl_tonkho,
            cd.sl_hanngach,
            cd.saiso,
            cd.ngay_hethan,
            cd.ngaytao,
            cd.ngaycapnhat,
            cd.mota,
            cd.hoatdong
        FROM c_donmuahang_cdmh cd
        JOIN md_sanpham sp ON sp.md_sanpham_id = cd.md_sanpham_id
        WHERE sp.ma_sanpham = N'74-11003-03'
        ORDER BY ISNULL(cd.ngaycapnhat, cd.ngaytao) DESC
        FOR JSON PATH
    ) AS cdmh_candidates_json,
    (
        SELECT COLUMN_NAME, DATA_TYPE, IS_NULLABLE, ORDINAL_POSITION
        FROM INFORMATION_SCHEMA.COLUMNS
        WHERE TABLE_NAME = N'c_donmuahang'
        ORDER BY ORDINAL_POSITION
        FOR JSON PATH
    ) AS donmuahang_schema_json