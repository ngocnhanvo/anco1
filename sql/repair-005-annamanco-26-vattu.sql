/*
Repair data created for:
- Sales order: 005/ANNAMANCO-26
- Production order: LSX/00343/26
- Affected branch: 74-11003-03-08

Root cause was fixed in source commit b677aa6:
truVatTuSauKhiLayTon() must subtract only the current PVC quantity,
not the cumulative sl_layton1.

This script repairs ONLY the stale material requirement rows that were
already reduced before the source fix. It intentionally does NOT change
c_donmuahang_cdmh or purchase quantities.
*/
SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRANSACTION;

DECLARE @LSX nvarchar(50) = N'LSX/00343/26';
DECLARE @Branch nvarchar(100) = N'74-11003-03-08';
DECLARE @LsxId varchar(32);

SELECT @LsxId = md_lenhsanxuat_id
FROM md_lenhsanxuat
WHERE sochungtu = @LSX;

IF @LsxId IS NULL
    THROW 51000, 'Khong tim thay LSX/00343/26.', 1;

IF (SELECT COUNT(*) FROM md_lenhsanxuat WHERE sochungtu = @LSX) <> 1
    THROW 51001, 'LSX/00343/26 khong duy nhat.', 1;

DECLARE @Expected TABLE
(
    ma_sanpham nvarchar(100) NOT NULL PRIMARY KEY,
    before_qty decimal(28, 8) NOT NULL,
    after_qty decimal(28, 8) NOT NULL
);

INSERT INTO @Expected(ma_sanpham, before_qty, after_qty)
VALUES
    (N'74-11003-03', 23.00000000, 26.00000000),
    (N'001-006',      1.15000000,  1.30000000),
    (N'003-043',      1.15000000,  1.30000000),
    (N'900-101',      2.30000000,  2.60000000);

DECLARE @Target TABLE
(
    id varchar(32) NOT NULL PRIMARY KEY,
    ma_sanpham nvarchar(100) NOT NULL,
    qty decimal(28, 8) NULL,
    expected_before decimal(28, 8) NOT NULL,
    expected_after decimal(28, 8) NOT NULL
);

INSERT INTO @Target(id, ma_sanpham, qty, expected_before, expected_after)
SELECT
    v.md_lenhsanxuat_tosx_vattu_id,
    sp.ma_sanpham,
    v.soluong,
    e.before_qty,
    e.after_qty
FROM md_lenhsanxuat_tosx_vattu v
JOIN md_sanpham sp
    ON sp.md_sanpham_id = v.md_sanpham_id
JOIN @Expected e
    ON e.ma_sanpham = sp.ma_sanpham
WHERE v.md_lenhsanxuat_id = @LsxId
  AND ISNULL(v.sp1, N'') = @Branch
  AND ISNULL(v.sp2, N'') = @Branch
  AND ISNULL(v.sp3, N'') = @Branch;

-- Must resolve exactly one row for each of the 4 BOM material lines.
IF (SELECT COUNT(*) FROM @Target) <> 4
BEGIN
    SELECT * FROM @Target ORDER BY ma_sanpham;
    THROW 51002, 'Khong tim thay dung 4 dong vat tu cua nhanh 74-11003-03-08.', 1;
END;

IF EXISTS
(
    SELECT 1
    FROM @Expected e
    LEFT JOIN @Target t ON t.ma_sanpham = e.ma_sanpham
    WHERE t.id IS NULL
)
    THROW 51003, 'Thieu mot hoac nhieu dong BOM can sua.', 1;

-- Idempotent guard: accept only the known bad value or the already repaired value.
IF EXISTS
(
    SELECT 1
    FROM @Target
    WHERE qty IS NULL
       OR (ABS(qty - expected_before) > 0.00000001
           AND ABS(qty - expected_after) > 0.00000001)
)
BEGIN
    SELECT * FROM @Target ORDER BY ma_sanpham;
    THROW 51004, 'So luong hien tai khac gia tri da biet; dung lai de tranh sua nham.', 1;
END;

-- Before state for audit.
SELECT
    N'BEFORE' AS stage,
    t.ma_sanpham,
    t.qty AS soluong,
    t.expected_after AS soluong_can_co
FROM @Target t
ORDER BY t.ma_sanpham;

UPDATE v
SET v.soluong = e.after_qty,
    v.ngaycapnhat = GETDATE()
FROM md_lenhsanxuat_tosx_vattu v
JOIN md_sanpham sp
    ON sp.md_sanpham_id = v.md_sanpham_id
JOIN @Expected e
    ON e.ma_sanpham = sp.ma_sanpham
WHERE v.md_lenhsanxuat_id = @LsxId
  AND ISNULL(v.sp1, N'') = @Branch
  AND ISNULL(v.sp2, N'') = @Branch
  AND ISNULL(v.sp3, N'') = @Branch
  AND ABS(ISNULL(v.soluong, -999999999) - e.after_qty) > 0.00000001;

-- Verify exact repaired quantities.
IF EXISTS
(
    SELECT 1
    FROM md_lenhsanxuat_tosx_vattu v
    JOIN md_sanpham sp
        ON sp.md_sanpham_id = v.md_sanpham_id
    JOIN @Expected e
        ON e.ma_sanpham = sp.ma_sanpham
    WHERE v.md_lenhsanxuat_id = @LsxId
      AND ISNULL(v.sp1, N'') = @Branch
      AND ISNULL(v.sp2, N'') = @Branch
      AND ISNULL(v.sp3, N'') = @Branch
      AND ABS(ISNULL(v.soluong, -999999999) - e.after_qty) > 0.00000001
)
    THROW 51005, 'Xac minh sau UPDATE that bai.', 1;

SELECT
    N'AFTER' AS stage,
    sp.ma_sanpham,
    v.soluong,
    v.sl_hanngach AS da_nhan,
    v.soluong - ISNULL(v.sl_hanngach, 0) AS con_lai
FROM md_lenhsanxuat_tosx_vattu v
JOIN md_sanpham sp
    ON sp.md_sanpham_id = v.md_sanpham_id
JOIN @Expected e
    ON e.ma_sanpham = sp.ma_sanpham
WHERE v.md_lenhsanxuat_id = @LsxId
  AND ISNULL(v.sp1, N'') = @Branch
  AND ISNULL(v.sp2, N'') = @Branch
  AND ISNULL(v.sp3, N'') = @Branch
ORDER BY sp.ma_sanpham;

COMMIT TRANSACTION;
