-- =====================================================================
-- 檔案：080_create_sales_opportunities_v3.sql
-- 版本：Schema v3（正式整合版本）
-- 資料庫：CarERP（SQL Server）
-- 原始依據：智富車庫 ERP 原版 Schema + 既有銷售模組資料模型
-- 整合原則：保留既有業務流程，依 v3 模組路徑與共用資料邊界整理
-- 注意：本檔不是憑空建立；欄位與關聯均由既有 SQL 整合而來
-- =====================================================================

-- ============================================================================
-- 檔案名稱：080_create_sales_opportunities_v3.sql
-- 資料庫：SQL Server
-- 模組：銷售商機與漏斗
--
-- 用途：
--   保存每一筆購車商機的承辦業務、目前階段、狀態、預估金額、
--   報價金額、成交時間與流失資訊。
--
-- 前端對應：
--   personal-sales-funnel.js 與 salesperson-customers.js 使用：
--   stage、status、expectedAmount、quotedAmount、probability、
--   expectedCloseDate、completedAt、lostAt、lostStage、lostReasonCode。
--
-- 重要設計：
--   1. 一位客戶可在不同時間擁有多筆商機。
--   2. 商機建立時尚未產生訂單，因此本表不要求 order_id。
--   3. 商機成交後，由 orders.opportunity_id 回指本表。
--   4. stage_code 代表流程位置；status_code 代表商機是否仍進行中。
--   5. lost_stage_code 保存商機實際流失時的階段，供漏斗流失分析使用。
--
-- 相依關係：
--   customers
--   salespersons
--   sales_stages
--   opportunity_statuses
--   lost_reasons
-- ============================================================================

-- 建立銷售商機與漏斗主表。
CREATE TABLE [dbo].[sales_opportunities] (
    -- 產生 OPP001、OPP002 等商機代碼。
    [opportunity_seq]     INT            IDENTITY (1, 1) NOT NULL,
    [opportunity_id]      AS (
        CONVERT(
            VARCHAR(6),
            'OPP' + RIGHT('000' + CONVERT(VARCHAR(3), [opportunity_seq]), 3)
        )
    ) PERSISTED NOT NULL,

    -- 商機所屬客戶、承辦業務、目前漏斗階段與狀態。
    [customer_id]         VARCHAR(6)     NOT NULL,
    [salesperson_id]      VARCHAR(6)     NOT NULL,
    [stage_code]          VARCHAR(40)    NOT NULL
        CONSTRAINT [df_sales_opportunities_stage]
            DEFAULT ('assignedCustomer'),
    [status_code]         VARCHAR(20)    NOT NULL
        CONSTRAINT [df_sales_opportunities_status]
            DEFAULT ('open'),

    -- 新台幣金額統一使用 DECIMAL(12,0)，不保留小數。
    -- 實際成交金額仍以 orders.total_amount 為準。
    [expected_amount]     DECIMAL(12, 0) NULL,
    [quoted_amount]       DECIMAL(12, 0) NULL,

    -- probability 為百分比，不屬於金額，因此保留兩位小數。
    [probability]         DECIMAL(5, 2)  NOT NULL
        CONSTRAINT [df_sales_opportunities_probability]
            DEFAULT ((0.00)),
    [expected_close_date] DATE           NULL,

    -- 結案資訊：成交、流失與關閉時間依 status_code 填寫。
    [completed_at]        DATETIME2(0)   NULL,
    [lost_at]             DATETIME2(0)   NULL,
    [lost_stage_code]     VARCHAR(40)    NULL,
    [closed_at]           DATETIME2(0)   NULL,
    [lost_reason_code]    VARCHAR(30)    NULL,

    [note]                NVARCHAR(500)  NULL,
    [created_at]          DATETIME2(0)   NOT NULL
        CONSTRAINT [df_sales_opportunities_created_at]
            DEFAULT (SYSDATETIME()),
    [updated_at]          DATETIME2(0)   NOT NULL
        CONSTRAINT [df_sales_opportunities_updated_at]
            DEFAULT (SYSDATETIME()),

    CONSTRAINT [pk_sales_opportunities]
        PRIMARY KEY CLUSTERED ([opportunity_id] ASC),

    CONSTRAINT [fk_sales_opportunities_customer]
        FOREIGN KEY ([customer_id])
        REFERENCES [dbo].[customers] ([customer_id]),

    CONSTRAINT [fk_sales_opportunities_salesperson]
        FOREIGN KEY ([salesperson_id])
        REFERENCES [dbo].[salespersons] ([salesperson_id]),

    CONSTRAINT [fk_sales_opportunities_stage]
        FOREIGN KEY ([stage_code])
        REFERENCES [dbo].[sales_stages] ([stage_code]),

    CONSTRAINT [fk_sales_opportunities_status]
        FOREIGN KEY ([status_code])
        REFERENCES [dbo].[opportunity_statuses] ([status_code]),

    CONSTRAINT [fk_sales_opportunities_lost_stage]
        FOREIGN KEY ([lost_stage_code])
        REFERENCES [dbo].[sales_stages] ([stage_code]),

    CONSTRAINT [fk_sales_opportunities_lost_reason]
        FOREIGN KEY ([lost_reason_code])
        REFERENCES [dbo].[lost_reasons] ([lost_reason_code]),

    CONSTRAINT [ck_sales_opportunities_probability]
        CHECK ([probability] BETWEEN 0 AND 100),

    CONSTRAINT [ck_sales_opportunities_amounts]
        CHECK (
            (
                [expected_amount] IS NULL
                OR [expected_amount] >= 0
            )
            AND
            (
                [quoted_amount] IS NULL
                OR [quoted_amount] >= 0
            )
        ),

    -- 依商機狀態驗證成交／流失欄位，避免產生互相矛盾的資料。
    CONSTRAINT [ck_sales_opportunities_lifecycle]
        CHECK (
            (
                [status_code] = 'open'
                AND [closed_at] IS NULL
                AND [completed_at] IS NULL
                AND [lost_at] IS NULL
                AND [lost_stage_code] IS NULL
                AND [lost_reason_code] IS NULL
            )
            OR
            (
                [status_code] = 'won'
                AND [stage_code] = 'dealCompleted'
                AND [completed_at] IS NOT NULL
                AND [closed_at] IS NOT NULL
                AND [lost_at] IS NULL
                AND [lost_stage_code] IS NULL
                AND [lost_reason_code] IS NULL
            )
            OR
            (
                [status_code] = 'lost'
                AND [lost_at] IS NOT NULL
                AND [closed_at] IS NOT NULL
                AND [lost_stage_code] IS NOT NULL
                AND [lost_reason_code] IS NOT NULL
                AND [completed_at] IS NULL
            )
            OR
            (
                [status_code] = 'cancelled'
                AND [closed_at] IS NOT NULL
                AND [completed_at] IS NULL
                AND [lost_at] IS NULL
                AND [lost_stage_code] IS NULL
                AND [lost_reason_code] IS NULL
            )
        )
);
GO

-- 支援個人漏斗及依業務、狀態、階段查詢。
CREATE INDEX [ix_sales_opportunities_owner_status_stage]
ON [dbo].[sales_opportunities] (
    [salesperson_id],
    [status_code],
    [stage_code]
);
GO

-- 支援客戶工作台挑選該客戶最新或主要商機。
CREATE INDEX [ix_sales_opportunities_customer_created]
ON [dbo].[sales_opportunities] (
    [customer_id],
    [created_at] DESC
);
GO

-- 支援指定期間的成交數、轉換率及漏斗統計。
CREATE INDEX [ix_sales_opportunities_period]
ON [dbo].[sales_opportunities] (
    [created_at],
    [status_code],
    [completed_at]
);
GO
