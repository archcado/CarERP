-- =====================================================================
-- 檔案：140_create_sales_opportunities.sql
-- 版本：V6 相容版本
-- 資料庫：CarERP（SQL Server）
--
-- 說明：
--   此檔已與 080_create_sales_opportunities_v3.sql 及
--   000_rebuild_carerp_schema_v6.sql 的正式資料結構對齊。
--
-- 執行特性：
--   1. sales_opportunities 不存在時才建立資料表。
--   2. 索引不存在時才建立索引。
--   3. 可避免與 080 正式建表腳本重複執行時發生物件衝突。
-- =====================================================================

SET NOCOUNT ON;
SET XACT_ABORT ON;
GO

IF OBJECT_ID(N'dbo.sales_opportunities', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[sales_opportunities] (
        -- 產生 OPP001、OPP002 等商機編號。
        [opportunity_seq] INT IDENTITY (1, 1) NOT NULL,

        [opportunity_id] AS (
            CONVERT(
                VARCHAR(6),
                'OPP' + RIGHT(
                    '000' + CONVERT(VARCHAR(3), [opportunity_seq]),
                    3
                )
            )
        ) PERSISTED NOT NULL,

        -- 商機所屬客戶與承辦業務。
        [customer_id] VARCHAR(6) NOT NULL,
        [salesperson_id] VARCHAR(6) NOT NULL,

        -- 銷售漏斗階段與商機狀態。
        [stage_code] VARCHAR(40) NOT NULL
            CONSTRAINT [df_sales_opportunities_stage]
                DEFAULT ('assignedCustomer'),

        [status_code] VARCHAR(20) NOT NULL
            CONSTRAINT [df_sales_opportunities_status]
                DEFAULT ('open'),

        -- 新台幣金額以元儲存，不保留小數。
        [expected_amount] DECIMAL(12,0) NULL,
        [quoted_amount] DECIMAL(12,0) NULL,

        -- probability 是百分比，不屬於金額。
        [probability] DECIMAL(5,2) NOT NULL
            CONSTRAINT [df_sales_opportunities_probability]
                DEFAULT ((0.00)),

        [expected_close_date] DATE NULL,

        -- 結案資訊。
        [completed_at] DATETIME2(0) NULL,
        [lost_at] DATETIME2(0) NULL,
        [lost_stage_code] VARCHAR(40) NULL,
        [closed_at] DATETIME2(0) NULL,
        [lost_reason_code] VARCHAR(30) NULL,

        [note] NVARCHAR(500) NULL,

        [created_at] DATETIME2(0) NOT NULL
            CONSTRAINT [df_sales_opportunities_created_at]
                DEFAULT (SYSDATETIME()),

        [updated_at] DATETIME2(0) NOT NULL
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
            CHECK (
                [probability] BETWEEN 0 AND 100
            ),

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

        -- 防止商機狀態與結案欄位互相矛盾。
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
END;
GO

-- 支援依業務、商機狀態與漏斗階段查詢。
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE [object_id] = OBJECT_ID(N'dbo.sales_opportunities')
      AND [name] = N'ix_sales_opportunities_owner_status_stage'
)
BEGIN
    CREATE INDEX [ix_sales_opportunities_owner_status_stage]
    ON [dbo].[sales_opportunities] (
        [salesperson_id],
        [status_code],
        [stage_code]
    );
END;
GO

-- 支援客戶工作台查詢客戶最近建立的商機。
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE [object_id] = OBJECT_ID(N'dbo.sales_opportunities')
      AND [name] = N'ix_sales_opportunities_customer_created'
)
BEGIN
    CREATE INDEX [ix_sales_opportunities_customer_created]
    ON [dbo].[sales_opportunities] (
        [customer_id],
        [created_at] DESC
    );
END;
GO

-- 支援指定期間的成交數、漏斗轉換率與業績統計。
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE [object_id] = OBJECT_ID(N'dbo.sales_opportunities')
      AND [name] = N'ix_sales_opportunities_period'
)
BEGIN
    CREATE INDEX [ix_sales_opportunities_period]
    ON [dbo].[sales_opportunities] (
        [created_at],
        [status_code],
        [completed_at]
    );
END;
GO
