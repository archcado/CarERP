-- =====================================================================
-- 檔案：010_create_employees_v3.sql
-- 版本：Schema v3（正式整合版本）
-- 資料庫：CarERP（SQL Server）
-- 原始依據：智富車庫 ERP 原版 Schema + 既有銷售模組資料模型
-- 整合原則：保留既有業務流程，依 v3 模組路徑與共用資料邊界整理
-- 注意：本檔不是憑空建立；欄位與關聯均由既有 SQL 整合而來
-- =====================================================================

USE [CarERP];
GO

SET NOCOUNT ON;
GO

IF OBJECT_ID(N'dbo.employee_positions', N'U') IS NULL
BEGIN
    THROW 50010, 'Missing dependency: dbo.employee_positions. Run 001_create_employee_positions_v3.sql first.', 1;
END;
GO

IF OBJECT_ID(N'dbo.employees', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[employees] (
        [employee_seq]      INT            IDENTITY (1, 1) NOT NULL,
        [employee_id]       AS (
            CONVERT(
                VARCHAR(6),
                'EMP' + RIGHT('000' + CONVERT(VARCHAR(3), [employee_seq]), 3)
            )
        ) PERSISTED NOT NULL,
        [employee_name]     NVARCHAR(50)   NOT NULL,
        [national_id]       CHAR(10)       NULL,
        [employee_phone]    VARCHAR(20)    NULL,
        [employee_email]    VARCHAR(100)   NULL,
        [position_id]       TINYINT        NOT NULL,
        [employment_status] VARCHAR(20)    NOT NULL
            CONSTRAINT [df_employees_employment_status] DEFAULT ('active'),
        [hire_date]         DATE           NULL,
        [birth_date]        DATE           NULL,
        [avatar_url]        VARCHAR(500)   NULL,
        [terminated_at]     DATETIME2(0)   NULL,
        [note]              NVARCHAR(500)  NULL,
        [created_at]        DATETIME2(0)   NOT NULL
            CONSTRAINT [df_employees_created_at] DEFAULT (SYSDATETIME()),
        [updated_at]        DATETIME2(0)   NOT NULL
            CONSTRAINT [df_employees_updated_at] DEFAULT (SYSDATETIME()),
        CONSTRAINT [pk_employees]
            PRIMARY KEY CLUSTERED ([employee_id] ASC),
        CONSTRAINT [fk_employees_position]
            FOREIGN KEY ([position_id])
            REFERENCES [dbo].[employee_positions] ([position_id]),
        CONSTRAINT [ck_employees_employment_status]
            CHECK ([employment_status] IN ('active', 'inactive')),
        CONSTRAINT [ck_employees_termination]
            CHECK (
                ([employment_status] = 'active' AND [terminated_at] IS NULL)
                OR
                ([employment_status] = 'inactive')
            )
    );
END;
GO

IF OBJECT_ID(N'dbo.employees', N'U') IS NOT NULL
AND (
    COL_LENGTH(N'dbo.employees', N'employee_id') IS NULL
    OR COL_LENGTH(N'dbo.employees', N'position_id') IS NULL
    OR COL_LENGTH(N'dbo.employees', N'employment_status') IS NULL
)
BEGIN
    THROW 50011, 'dbo.employees exists but required columns are missing.', 1;
END;
GO

IF OBJECT_ID(N'dbo.fk_employees_position', N'F') IS NULL
BEGIN
    ALTER TABLE [dbo].[employees] WITH CHECK
        ADD CONSTRAINT [fk_employees_position]
        FOREIGN KEY ([position_id])
        REFERENCES [dbo].[employee_positions] ([position_id]);
END;
GO

IF OBJECT_ID(N'dbo.ck_employees_employment_status', N'C') IS NULL
BEGIN
    ALTER TABLE [dbo].[employees] WITH CHECK
        ADD CONSTRAINT [ck_employees_employment_status]
        CHECK ([employment_status] IN ('active', 'inactive'));
END;
GO

IF OBJECT_ID(N'dbo.ck_employees_termination', N'C') IS NULL
BEGIN
    ALTER TABLE [dbo].[employees] WITH CHECK
        ADD CONSTRAINT [ck_employees_termination]
        CHECK (
            ([employment_status] = 'active' AND [terminated_at] IS NULL)
            OR
            ([employment_status] = 'inactive')
        );
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.employees')
      AND name = N'ux_employees_national_id'
)
BEGIN
    CREATE UNIQUE INDEX [ux_employees_national_id]
    ON [dbo].[employees] ([national_id])
    WHERE [national_id] IS NOT NULL;
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.employees')
      AND name = N'ux_employees_email'
)
BEGIN
    CREATE UNIQUE INDEX [ux_employees_email]
    ON [dbo].[employees] ([employee_email])
    WHERE [employee_email] IS NOT NULL;
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.employees')
      AND name = N'ix_employees_position_status'
)
BEGIN
    CREATE INDEX [ix_employees_position_status]
    ON [dbo].[employees] ([position_id], [employment_status]);
END;
GO
