-- =====================================================================
-- 檔案：002_create_customer_statuses_v3.sql
-- 版本：Schema v3（正式整合版本）
-- 資料庫：CarERP（SQL Server）
-- 原始依據：智富車庫 ERP 原版 Schema + 既有銷售模組資料模型
-- 整合原則：保留既有業務流程，依 v3 模組路徑與共用資料邊界整理
-- 注意：本檔不是憑空建立；欄位與關聯均由既有 SQL 整合而來
-- =====================================================================

USE [CarERP];
GO

CREATE TABLE [dbo].[customer_statuses] (
    [customer_status_id] TINYINT IDENTITY(1,1) NOT NULL,
    [customer_status_code] VARCHAR(30) NOT NULL,
    [customer_status_name] NVARCHAR(50) NOT NULL,
    [sort_order] SMALLINT NOT NULL CONSTRAINT [df_customer_statuses_sort_order] DEFAULT (0),
    [is_active] BIT NOT NULL CONSTRAINT [df_customer_statuses_is_active] DEFAULT (1),
    CONSTRAINT [pk_customer_statuses] PRIMARY KEY CLUSTERED ([customer_status_id]),
    CONSTRAINT [uq_customer_statuses_code] UNIQUE ([customer_status_code]),
    CONSTRAINT [uq_customer_statuses_name] UNIQUE ([customer_status_name])
);
GO

MERGE [dbo].[customer_statuses] AS target
USING (VALUES
    ('NEW', N'新客戶', 10),
    ('FOLLOWING', N'追蹤中', 20),
    ('QUALIFIED', N'有效客戶', 30),
    ('CONVERTED', N'已成交', 40),
    ('INACTIVE', N'暫停追蹤', 90)
) AS source ([customer_status_code], [customer_status_name], [sort_order])
ON target.[customer_status_code] = source.[customer_status_code]
WHEN MATCHED THEN UPDATE SET
    [customer_status_name] = source.[customer_status_name],
    [sort_order] = source.[sort_order],
    [is_active] = 1
WHEN NOT MATCHED THEN INSERT
    ([customer_status_code], [customer_status_name], [sort_order])
    VALUES (source.[customer_status_code], source.[customer_status_name], source.[sort_order]);
GO
