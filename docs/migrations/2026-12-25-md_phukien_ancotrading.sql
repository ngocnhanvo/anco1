-- ANCO1 additive accessory mirror migration; only execute in the explicitly reviewed test DB.
-- Replace <SET_TEST_DATABASE> with the confirmed test database name before execution.
-- No data is inserted, deleted, or updated; no voucher is activated.
SET NOCOUNT ON;
SET XACT_ABORT ON;
DECLARE @ExpectedDatabase sysname = N'<SET_TEST_DATABASE>';
IF DB_NAME() <> @ExpectedDatabase OR @ExpectedDatabase = N'<SET_TEST_DATABASE>'
    THROW 51000, 'Expected test database not selected.', 1;
IF OBJECT_ID(N'dbo.md_chungloai_ancotrading', N'U') IS NULL
   OR OBJECT_ID(N'dbo.md_mausac_ancotrading', N'U') IS NULL
   OR OBJECT_ID(N'dbo.md_phieuthongtinsanpham_log_ancotrading', N'U') IS NULL
    THROW 51001, 'ANCO1 mirror identity not confirmed.', 1;

DECLARE @Expected TABLE (column_id int, column_name sysname, type_name sysname, max_length smallint, is_nullable bit);
INSERT INTO @Expected VALUES
    (1, N'md_phukien_ancotrading_id', N'nvarchar', 64, 0),
    (2, N'md_phukien_id', N'nvarchar', 64, 0),
    (3, N'md_chungloai_id', N'nvarchar', 64, 1),
    (4, N'md_detai_id', N'nvarchar', 64, 1),
    (5, N'code_pk', N'nvarchar', 64, 1),
    (6, N'code_cl', N'nvarchar', 64, 1),
    (7, N'code_dt', N'nvarchar', 64, 1),
    (8, N'tv_ngan', N'nvarchar', 510, 1),
    (9, N'ta_ngan', N'nvarchar', 510, 1),
    (10, N'tv_dai', N'nvarchar', 510, 1),
    (11, N'ta_dai', N'nvarchar', 510, 1),
    (12, N'ngaytao', N'datetime', 8, 1),
    (13, N'nguoitao', N'nvarchar', 64, 1),
    (14, N'ngaycapnhat', N'datetime', 8, 1),
    (15, N'nguoicapnhat', N'nvarchar', 64, 1),
    (16, N'mota', N'nvarchar', 510, 1),
    (17, N'hoatdong', N'bit', 1, 1),
    (18, N'trangthai', N'nvarchar', -1, 1);

BEGIN TRY
    BEGIN TRANSACTION;
    IF OBJECT_ID(N'dbo.md_phukien_ancotrading', N'U') IS NULL
    BEGIN
        IF HAS_PERMS_BY_NAME(DB_NAME(), N'DATABASE', N'CREATE TABLE') <> 1
           OR HAS_PERMS_BY_NAME(N'dbo', N'SCHEMA', N'ALTER') <> 1
            THROW 51002, 'Authorized CREATE TABLE and ALTER dbo permission required.', 1;
        CREATE TABLE dbo.md_phukien_ancotrading (
    [md_phukien_ancotrading_id] nvarchar(32) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
    [md_phukien_id] nvarchar(32) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
    [md_chungloai_id] nvarchar(32) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
    [md_detai_id] nvarchar(32) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
    [code_pk] nvarchar(32) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
    [code_cl] nvarchar(32) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
    [code_dt] nvarchar(32) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
    [tv_ngan] nvarchar(255) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
    [ta_ngan] nvarchar(255) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
    [tv_dai] nvarchar(255) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
    [ta_dai] nvarchar(255) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
    [ngaytao] datetime NULL,
    [nguoitao] nvarchar(32) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
    [ngaycapnhat] datetime NULL,
    [nguoicapnhat] nvarchar(32) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
    [mota] nvarchar(255) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
    [hoatdong] bit NULL,
    [trangthai] nvarchar(max) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
    CONSTRAINT pk_md_phukien_ancotrading PRIMARY KEY CLUSTERED (md_phukien_ancotrading_id)
        );
    END;
    DECLARE @Actual TABLE (column_id int, column_name sysname, type_name sysname, max_length smallint, is_nullable bit);
    INSERT INTO @Actual
    SELECT c.column_id,c.name,t.name,c.max_length,c.is_nullable
    FROM sys.columns c JOIN sys.types t ON t.user_type_id=c.user_type_id
    WHERE c.object_id=OBJECT_ID(N'dbo.md_phukien_ancotrading',N'U');
    IF EXISTS (SELECT * FROM @Expected EXCEPT SELECT * FROM @Actual)
       OR EXISTS (SELECT * FROM @Actual EXCEPT SELECT * FROM @Expected)
        THROW 51003, 'Schema does not match all 18 expected source/mirror columns.', 1;
    IF NOT EXISTS (
        SELECT 1 FROM sys.indexes i JOIN sys.index_columns ic ON i.object_id=ic.object_id AND i.index_id=ic.index_id
        JOIN sys.columns c ON c.object_id=ic.object_id AND c.column_id=ic.column_id
        WHERE i.object_id=OBJECT_ID(N'dbo.md_phukien_ancotrading',N'U') AND i.is_primary_key=1
          AND i.type=1 AND i.name=N'pk_md_phukien_ancotrading' AND ic.key_ordinal=1
          AND c.name=N'md_phukien_ancotrading_id'
          AND NOT EXISTS (SELECT 1 FROM sys.index_columns z WHERE z.object_id=i.object_id AND z.index_id=i.index_id AND z.key_ordinal>1)
    ) THROW 51004, 'Primary key mismatch.', 1;
    COMMIT TRANSACTION;
    SELECT N'PASS: md_phukien_ancotrading' AS result,COUNT(*) AS column_count FROM @Actual;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
