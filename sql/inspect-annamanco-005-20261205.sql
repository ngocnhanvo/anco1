SELECT
    DB_NAME() AS database_name,
    (
        SELECT l.md_lenhsanxuat_id, l.sochungtu
        FROM md_lenhsanxuat l
        WHERE l.sochungtu = N'LSX/00729/26'
        FOR JSON PATH
    ) AS lsx_json,
    (
        SELECT
            sp.ma_sanpham,
            v.md_lenhsanxuat_tosx_vattu_id,
            v.soluong,
            v.sl_hanngach,
            v.sp1,
            v.sp2,
            v.sp3
        FROM md_lenhsanxuat_tosx_vattu v
        JOIN md_lenhsanxuat l ON l.md_lenhsanxuat_id = v.md_lenhsanxuat_id
        JOIN md_sanpham sp ON sp.md_sanpham_id = v.md_sanpham_id
        WHERE l.sochungtu = N'LSX/00729/26'
          AND sp.ma_sanpham IN (N'74-11003-03', N'001-006', N'003-043', N'900-101')
          AND ISNULL(v.sp1,N'') = N'74-11003-03-08'
          AND ISNULL(v.sp2,N'') = N'74-11003-03-08'
          AND ISNULL(v.sp3,N'') = N'74-11003-03-08'
        ORDER BY sp.ma_sanpham
        FOR JSON PATH
    ) AS vattu_json,
    (
        SELECT c.*
        FROM md_lenhsanxuat_tosx_cdh c
        WHERE c.lsxCT = N'LSX/00729/26'
        FOR JSON PATH
    ) AS cdh_json,
    (
        SELECT COLUMN_NAME, DATA_TYPE, IS_NULLABLE, ORDINAL_POSITION
        FROM INFORMATION_SCHEMA.COLUMNS
        WHERE TABLE_NAME = N'md_lenhsanxuat_tosx_vattu'
        ORDER BY ORDINAL_POSITION
        FOR JSON PATH
    ) AS vattu_schema_json,
    (
        SELECT COLUMN_NAME, DATA_TYPE, IS_NULLABLE, ORDINAL_POSITION
        FROM INFORMATION_SCHEMA.COLUMNS
        WHERE TABLE_NAME = N'md_lenhsanxuat_tosx_cdh'
        ORDER BY ORDINAL_POSITION
        FOR JSON PATH
    ) AS cdh_schema_json,
    (
        SELECT COLUMN_NAME, DATA_TYPE, IS_NULLABLE, ORDINAL_POSITION
        FROM INFORMATION_SCHEMA.COLUMNS
        WHERE TABLE_NAME = N'c_donmuahang_cdmh'
        ORDER BY ORDINAL_POSITION
        FOR JSON PATH
    ) AS cdmh_schema_json