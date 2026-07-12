-- =====================================================================
-- 檔案：050_create_customers_v3.sql
-- 版本：Schema v3（正式整合版本）
-- 資料庫：CarERP（SQL Server）
-- 原始依據：智富車庫 ERP 原版 Schema + 既有銷售模組資料模型
-- 整合原則：保留既有業務流程，依 v3 模組路徑與共用資料邊界整理
-- 注意：本檔不是憑空建立；欄位與關聯均由既有 SQL 整合而來
-- =====================================================================

-- ============================================================================
-- 檔案名稱：050_create_customers_v3.sql
-- 資料庫：SQL Server
-- 模組：客戶管理 CRM
--
-- 用途：
--   建立客戶主檔，保存客戶基本資料、來源、狀態、預算與偏好車型。
--
-- 前端對應：
--   customers.json、customer-distribute.js 與 salesperson-customers.js
--   使用 budgetMin、budgetMax、preferredBrand、preferredModel 等欄位。
--
-- 重要設計：
--   1. customer_id 使用 C001 格式，直接對應目前前端資料。
--   2. 本表不直接保存「目前負責業務」作為唯一權威來源。
--   3. 客戶目前負責業務應由 customer_assignments 中 is_current = 1 的
--      紀錄取得，才能保留重新分配歷史。
--   4. customer_status_code 與 sales opportunity 的 status_code 不同。
--
-- 相依關係：
--   customer_sources
--   customer_statuses
-- ============================================================================

-- 建立客戶主檔。
CREATE TABLE [dbo].[customers] (
    -- 產生前端使用的 C001、C002 等客戶代碼。
    [customer_seq]         INT            IDENTITY (1, 1) NOT NULL,
    [customer_id]          AS (
        CONVERT(
            VARCHAR(6),
            'C' + RIGHT('000' + CONVERT(VARCHAR(3), [customer_seq]), 3)
        )
    ) PERSISTED NOT NULL,

    -- 客戶聯絡資料。
    [customer_name]        NVARCHAR(100)  NOT NULL,
    [customer_phone]       VARCHAR(20)    NOT NULL,
    [customer_email]       VARCHAR(100)   NULL,

    -- 客戶主檔狀態與來源皆以字典外鍵管理。
    [customer_status_code] VARCHAR(30)    NOT NULL,
    [source_code]          VARCHAR(30)    NOT NULL,

    -- 業務需求分析與工作台使用的預算、偏好車型。
    [budget_min]           DECIMAL(12, 2) NULL,
    [budget_max]           DECIMAL(12, 2) NULL,
    [preferred_brand]      NVARCHAR(50)   NULL,
    [preferred_model]      NVARCHAR(100)  NULL,

    [note]                 NVARCHAR(500)  NULL,
    [created_at]           DATETIME2(0)   NOT NULL
        CONSTRAINT [df_customers_created_at] DEFAULT (SYSDATETIME()),
    [updated_at]           DATETIME2(0)   NOT NULL
        CONSTRAINT [df_customers_updated_at] DEFAULT (SYSDATETIME()),

    CONSTRAINT [pk_customers]
        PRIMARY KEY CLUSTERED ([customer_id] ASC),

    CONSTRAINT [fk_customers_status]
        FOREIGN KEY ([customer_status_code])
        REFERENCES [dbo].[customer_statuses] ([customer_status_code]),

    CONSTRAINT [fk_customers_source]
        FOREIGN KEY ([source_code])
        REFERENCES [dbo].[customer_sources] ([source_code]),

    CONSTRAINT [uq_customers_phone]
        UNIQUE NONCLUSTERED ([customer_phone] ASC),

    CONSTRAINT [ck_customers_budget]
        CHECK (
            ([budget_min] IS NULL OR [budget_min] >= 0)
            AND
            ([budget_max] IS NULL OR [budget_max] >= 0)
            AND
            (
                [budget_min] IS NULL
                OR [budget_max] IS NULL
                OR [budget_min] <= [budget_max]
            )
        )
);
GO

-- 支援依客戶狀態與建立時間查詢新客戶、有效客戶。
CREATE INDEX [ix_customers_status_created]
ON [dbo].[customers] ([customer_status_code], [created_at] DESC);
GO

-- 支援客戶來源統計與 BI 分析。
CREATE INDEX [ix_customers_source]
ON [dbo].[customers] ([source_code]);
GO
