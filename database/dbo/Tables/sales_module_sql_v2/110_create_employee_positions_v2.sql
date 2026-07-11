/*
========================================================================
LEGACY SQL — 已停用，禁止用於正式部署

本檔為舊版 Schema（Sales Schema v2），僅供歷史比對與資料遷移分析。
正式資料庫請使用：

database/deployment/000_deploy_schema_v3.sql

禁止單獨執行本檔，避免與 Schema v3 建立同名資料表。
========================================================================
*/

USE [CarERP];
GO

SET NOCOUNT ON;
GO

IF OBJECT_ID(N'dbo.employee_positions', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[employee_positions] (
        [position_id]   TINYINT        IDENTITY (1, 1) NOT NULL,
        [position_code] VARCHAR(20)    NOT NULL,
        [position_name] NVARCHAR(50)   NOT NULL,
        [description]   NVARCHAR(200)  NULL,
        [is_active]     BIT            NOT NULL
            CONSTRAINT [df_employee_positions_is_active] DEFAULT ((1)),
        [created_at]    DATETIME2(0)   NOT NULL
            CONSTRAINT [df_employee_positions_created_at] DEFAULT (SYSDATETIME()),
        [updated_at]    DATETIME2(0)   NOT NULL
            CONSTRAINT [df_employee_positions_updated_at] DEFAULT (SYSDATETIME()),
        CONSTRAINT [pk_employee_positions]
            PRIMARY KEY CLUSTERED ([position_id] ASC)
    );
END;
GO

IF COL_LENGTH(N'dbo.employee_positions', N'position_code') IS NULL
BEGIN
    ALTER TABLE [dbo].[employee_positions] ADD [position_code] VARCHAR(20) NULL;
    UPDATE [dbo].[employee_positions]
    SET [position_code] = UPPER(REPLACE(CONVERT(VARCHAR(20), [position_name]), N' ', N'_'))
    WHERE [position_code] IS NULL;
    UPDATE [dbo].[employee_positions]
    SET [position_code] = CONCAT('POS', RIGHT('000' + CONVERT(VARCHAR(3), [position_id]), 3))
    WHERE [position_code] IS NULL OR LTRIM(RTRIM([position_code])) = '';
    ALTER TABLE [dbo].[employee_positions] ALTER COLUMN [position_code] VARCHAR(20) NOT NULL;
END;
GO

IF COL_LENGTH(N'dbo.employee_positions', N'position_name') IS NULL
BEGIN
    ALTER TABLE [dbo].[employee_positions] ADD [position_name] NVARCHAR(50) NULL;
END;
GO

IF COL_LENGTH(N'dbo.employee_positions', N'description') IS NULL
BEGIN
    ALTER TABLE [dbo].[employee_positions] ADD [description] NVARCHAR(200) NULL;
END;
GO

IF COL_LENGTH(N'dbo.employee_positions', N'is_active') IS NULL
BEGIN
    ALTER TABLE [dbo].[employee_positions] ADD [is_active] BIT NOT NULL
        CONSTRAINT [df_employee_positions_is_active] DEFAULT ((1)) WITH VALUES;
END;
GO

IF COL_LENGTH(N'dbo.employee_positions', N'created_at') IS NULL
BEGIN
    ALTER TABLE [dbo].[employee_positions] ADD [created_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_employee_positions_created_at] DEFAULT (SYSDATETIME()) WITH VALUES;
END;
GO

IF COL_LENGTH(N'dbo.employee_positions', N'updated_at') IS NULL
BEGIN
    ALTER TABLE [dbo].[employee_positions] ADD [updated_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_employee_positions_updated_at] DEFAULT (SYSDATETIME()) WITH VALUES;
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.employee_positions')
      AND name = N'ux_employee_positions_code'
)
BEGIN
    CREATE UNIQUE INDEX [ux_employee_positions_code]
    ON [dbo].[employee_positions] ([position_code]);
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.employee_positions')
      AND name = N'ux_employee_positions_name'
)
BEGIN
    CREATE UNIQUE INDEX [ux_employee_positions_name]
    ON [dbo].[employee_positions] ([position_name]);
END;
GO

MERGE [dbo].[employee_positions] AS target
USING (
    VALUES
        (CAST('ADMIN' AS VARCHAR(20)), CAST(N'ADMIN' AS NVARCHAR(50)), CAST(N'蝟餌絞蝞∠?鈭箏' AS NVARCHAR(200))),
        (CAST('SALES' AS VARCHAR(20)), CAST(N'SALES' AS NVARCHAR(50)), CAST(N'璆剖?鈭箏' AS NVARCHAR(200))),
        (CAST('FINANCE' AS VARCHAR(20)), CAST(N'FINANCE' AS NVARCHAR(50)), CAST(N'鞎∪?鈭箏' AS NVARCHAR(200)))
) AS src ([position_code], [position_name], [description])
ON target.[position_code] = src.[position_code]
WHEN MATCHED THEN
    UPDATE SET
        target.[position_name] = src.[position_name],
        target.[description] = src.[description],
        target.[is_active] = 1,
        target.[updated_at] = SYSDATETIME()
WHEN NOT MATCHED THEN
    INSERT ([position_code], [position_name], [description], [is_active], [created_at], [updated_at])
    VALUES (src.[position_code], src.[position_name], src.[description], 1, SYSDATETIME(), SYSDATETIME());
GO
