-- =====================================================================
-- 檔案：040_create_salespersons_v3.sql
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

IF OBJECT_ID(N'dbo.employees', N'U') IS NULL
BEGIN
    THROW 50020, 'Missing dependency: dbo.employees. Run 010_create_employees_v3.sql first.', 1;
END;
GO

IF OBJECT_ID(N'dbo.salespersons', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[salespersons] (
        [salesperson_seq]          INT           IDENTITY (1, 1) NOT NULL,
        [salesperson_id]           AS (
            CONVERT(
                VARCHAR(6),
                'S' + RIGHT('000' + CONVERT(VARCHAR(3), [salesperson_seq]), 3)
            )
        ) PERSISTED NOT NULL,
        [employee_id]              VARCHAR(6)    NOT NULL,
        [max_active_opportunities] INT           NULL,
        [accepting_assignments]    BIT           NOT NULL
            CONSTRAINT [df_salespersons_accepting_assignments] DEFAULT ((1)),
        [note]                     NVARCHAR(500) NULL,
        [created_at]               DATETIME2(0)  NOT NULL
            CONSTRAINT [df_salespersons_created_at] DEFAULT (SYSDATETIME()),
        [updated_at]               DATETIME2(0)  NOT NULL
            CONSTRAINT [df_salespersons_updated_at] DEFAULT (SYSDATETIME()),
        CONSTRAINT [pk_salespersons]
            PRIMARY KEY CLUSTERED ([salesperson_id] ASC),
        CONSTRAINT [fk_salespersons_employee]
            FOREIGN KEY ([employee_id])
            REFERENCES [dbo].[employees] ([employee_id]),
        CONSTRAINT [uq_salespersons_employee]
            UNIQUE NONCLUSTERED ([employee_id] ASC),
        CONSTRAINT [ck_salespersons_max_active_opportunities]
            CHECK (
                [max_active_opportunities] IS NULL
                OR [max_active_opportunities] >= 0
            )
    );
END;
GO

IF OBJECT_ID(N'dbo.salespersons', N'U') IS NOT NULL
AND (
    COL_LENGTH(N'dbo.salespersons', N'salesperson_id') IS NULL
    OR COL_LENGTH(N'dbo.salespersons', N'employee_id') IS NULL
)
BEGIN
    THROW 50021, 'dbo.salespersons exists but required columns are missing.', 1;
END;
GO

IF OBJECT_ID(N'dbo.fk_salespersons_employee', N'F') IS NULL
BEGIN
    ALTER TABLE [dbo].[salespersons] WITH CHECK
        ADD CONSTRAINT [fk_salespersons_employee]
        FOREIGN KEY ([employee_id])
        REFERENCES [dbo].[employees] ([employee_id]);
END;
GO

IF OBJECT_ID(N'dbo.ck_salespersons_max_active_opportunities', N'C') IS NULL
BEGIN
    ALTER TABLE [dbo].[salespersons] WITH CHECK
        ADD CONSTRAINT [ck_salespersons_max_active_opportunities]
        CHECK (
            [max_active_opportunities] IS NULL
            OR [max_active_opportunities] >= 0
        );
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.salespersons')
      AND name = N'uq_salespersons_employee'
)
BEGIN
    CREATE UNIQUE INDEX [uq_salespersons_employee]
    ON [dbo].[salespersons] ([employee_id]);
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.salespersons')
      AND name = N'ix_salespersons_assignment_availability'
)
BEGIN
    CREATE INDEX [ix_salespersons_assignment_availability]
    ON [dbo].[salespersons] ([accepting_assignments], [salesperson_id]);
END;
GO
