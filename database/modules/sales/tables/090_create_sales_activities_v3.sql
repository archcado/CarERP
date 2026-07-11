-- =====================================================================
-- 檔案：090_create_sales_activities_v3.sql
-- 版本：Schema v3（正式整合版本）
-- 資料庫：CarERP（SQL Server）
-- 原始依據：智富車庫 ERP 原版 Schema + 既有銷售模組資料模型
-- 整合原則：保留既有業務流程，依 v3 模組路徑與共用資料邊界整理
-- 注意：本檔不是憑空建立；欄位與關聯均由既有 SQL 整合而來
-- =====================================================================

-- ============================================================================
-- 檔案名稱：090_create_sales_activities_v3.sql
-- 資料庫：SQL Server
-- 模組：客戶互動與活動紀錄
--
-- 用途：
--   保存已經發生的客戶互動，例如電話、訊息、到店、試乘、報價、
--   合約討論與一般追蹤。
--
-- 與 customer_follow_ups 的差異：
--   sales_activities 是「已發生的歷史紀錄」；
--   customer_follow_ups 是「預定或待完成的工作排程」。
--
-- 前端相容：
--   JSON 曾同時存在 activityDate／activityAt 與 description／summary。
--   資料庫只保留 activity_at 與 summary，前端相容 View 會輸出兩組別名，
--   避免重複儲存相同資料。
--
-- 相依關係：
--   customers
--   salespersons
--   sales_opportunities
--   activity_types
-- ============================================================================

-- 建立已發生的客戶互動歷史表。
CREATE TABLE [dbo].[sales_activities] (
    -- 產生 ACT0001、ACT0002 等活動代碼。
    [activity_seq]       INT            IDENTITY (1, 1) NOT NULL,
    [activity_id]        AS (
        CONVERT(
            VARCHAR(10),
            'ACT' + RIGHT('0000' + CONVERT(VARCHAR(4), [activity_seq]), 4)
        )
    ) PERSISTED NOT NULL,

    -- 每筆活動必須記錄客戶與執行業務，商機可視情況關聯。
    [customer_id]        VARCHAR(6)     NOT NULL,
    [salesperson_id]     VARCHAR(6)     NOT NULL,
    [opportunity_id]     VARCHAR(6)     NULL,
    [activity_type_code] VARCHAR(30)    NOT NULL,

    -- 活動實際發生時間、摘要與結果。
    [activity_at]        DATETIME2(0)   NOT NULL,
    [summary]            NVARCHAR(500)  NOT NULL,
    [result]             NVARCHAR(200)  NULL,
    [note]               NVARCHAR(500)  NULL,

    [created_at]         DATETIME2(0)   NOT NULL
        CONSTRAINT [df_sales_activities_created_at] DEFAULT (SYSDATETIME()),

    CONSTRAINT [pk_sales_activities]
        PRIMARY KEY CLUSTERED ([activity_id] ASC),

    CONSTRAINT [fk_sales_activities_customer]
        FOREIGN KEY ([customer_id])
        REFERENCES [dbo].[customers] ([customer_id]),

    CONSTRAINT [fk_sales_activities_salesperson]
        FOREIGN KEY ([salesperson_id])
        REFERENCES [dbo].[salespersons] ([salesperson_id]),

    CONSTRAINT [fk_sales_activities_opportunity]
        FOREIGN KEY ([opportunity_id])
        REFERENCES [dbo].[sales_opportunities] ([opportunity_id]),

    CONSTRAINT [fk_sales_activities_type]
        FOREIGN KEY ([activity_type_code])
        REFERENCES [dbo].[activity_types] ([activity_type_code])
);
GO

-- 支援取得客戶最近聯絡紀錄與互動歷史。
CREATE INDEX [ix_sales_activities_customer_time]
ON [dbo].[sales_activities] (
    [customer_id],
    [activity_at] DESC
);
GO

-- 支援查詢業務個人活動紀錄與工作量。
CREATE INDEX [ix_sales_activities_salesperson_time]
ON [dbo].[sales_activities] (
    [salesperson_id],
    [activity_at] DESC
);
GO

-- 只有有關聯商機的活動才納入此 filtered index。
CREATE INDEX [ix_sales_activities_opportunity]
ON [dbo].[sales_activities] ([opportunity_id])
WHERE [opportunity_id] IS NOT NULL;
GO
