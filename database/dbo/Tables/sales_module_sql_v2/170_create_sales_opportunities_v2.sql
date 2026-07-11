/*
========================================================================
LEGACY SQL — 已停用，禁止用於正式部署

本檔為舊版 Schema（Sales Schema v2），僅供歷史比對與資料遷移分析。
正式資料庫請使用：

database/deployment/000_deploy_schema_v3.sql

禁止單獨執行本檔，避免與 Schema v3 建立同名資料表。
========================================================================
*/

-- ============================================================================
-- 瑼??迂嚗?70_create_sales_opportunities_v2.sql
-- 鞈?摨恬?SQL Server
-- 璅∠?嚗?桀?璈?瞍?
--
-- ?券?
--   靽?瘥?蝑頃頠?璈??輯齒璆剖????畾萸???隡圈?憿?
--   ?勗????鈭斗???瘚仃鞈???
--
-- ?垢撠?嚗?
--   personal-sales-funnel.js ??salesperson-customers.js 雿輻嚗?
--   stage?tatus?xpectedAmount?uotedAmount?robability??
--   expectedCloseDate?ompletedAt?ostAt?ostStage?ostReasonCode??
--
-- ??閮剛?嚗?
--   1. 銝雿恥?嗅?其???????蝑?璈?
--   2. ??撱箇????芰???殷??迨?祈”銝?瘙?order_id??
--   3. ???漱敺???orders.opportunity_id ???祈”??
--   4. stage_code 隞?”瘚?雿蔭嚗tatus_code 隞?”???臬隞脰?銝准?
--   5. lost_stage_code 靽???撖阡?瘚仃???挾嚗?瞍?瘚仃??雿輻??
--
-- ?訾???嚗?
--   customers
--   salespersons
--   sales_stages
--   opportunity_statuses
--   lost_reasons
-- ============================================================================

-- 撱箇??瑕?????蜓銵具?
CREATE TABLE [dbo].[sales_opportunities] (
    -- ?Ｙ? OPP001?PP002 蝑?璈誨蝣潦?
    [opportunity_seq]     INT            IDENTITY (1, 1) NOT NULL,
    [opportunity_id]      AS (
        CONVERT(
            VARCHAR(6),
            'OPP' + RIGHT('000' + CONVERT(VARCHAR(3), [opportunity_seq]), 3)
        )
    ) PERSISTED NOT NULL,

    -- ???撅砍恥?嗚颲行平?????畾菔????
    [customer_id]         VARCHAR(6)     NOT NULL,
    [salesperson_id]      VARCHAR(6)     NOT NULL,
    [stage_code]          VARCHAR(40)    NOT NULL
        CONSTRAINT [df_sales_opportunities_stage] DEFAULT ('assignedCustomer'),
    [status_code]         VARCHAR(20)    NOT NULL
        CONSTRAINT [df_sales_opportunities_status] DEFAULT ('open'),

    -- ??????隡唳?鈭方?閮?撖阡??漱??隞誑 orders.total_amount ?箸???
    [expected_amount]     DECIMAL(12, 2) NULL,
    [quoted_amount]       DECIMAL(12, 2) NULL,
    [probability]         DECIMAL(5, 2)  NOT NULL
        CONSTRAINT [df_sales_opportunities_probability] DEFAULT ((0.00)),
    [expected_close_date] DATE           NULL,

    -- 蝯?鞈?嚗?鈭扎?憭梯?????靘?status_code 憛怠神??
    [completed_at]        DATETIME2(0)   NULL,
    [lost_at]             DATETIME2(0)   NULL,
    [lost_stage_code]     VARCHAR(40)    NULL,
    [closed_at]           DATETIME2(0)   NULL,
    [lost_reason_code]    VARCHAR(30)    NULL,

    [note]                NVARCHAR(500)  NULL,
    [created_at]          DATETIME2(0)   NOT NULL
        CONSTRAINT [df_sales_opportunities_created_at] DEFAULT (SYSDATETIME()),
    [updated_at]          DATETIME2(0)   NOT NULL
        CONSTRAINT [df_sales_opportunities_updated_at] DEFAULT (SYSDATETIME()),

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
            ([expected_amount] IS NULL OR [expected_amount] >= 0)
            AND
            ([quoted_amount] IS NULL OR [quoted_amount] >= 0)
        ),

    -- 靘?璈???霅?鈭歹?瘚仃甈?嚗????貊??曄?鞈???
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
            )
        )
);
GO

-- ?舀?犖瞍???璆剖?????畾菜閰Ｕ?
CREATE INDEX [ix_sales_opportunities_owner_status_stage]
ON [dbo].[sales_opportunities] (
    [salesperson_id],
    [status_code],
    [stage_code]
);
GO

-- ?舀摰Ｘ撌乩??唳??貉府摰Ｘ??唳?銝餉?????
CREATE INDEX [ix_sales_opportunities_customer_created]
ON [dbo].[sales_opportunities] (
    [customer_id],
    [created_at] DESC
);
GO

-- ?舀??????鈭斗???????絞閮?
CREATE INDEX [ix_sales_opportunities_period]
ON [dbo].[sales_opportunities] (
    [created_at],
    [status_code],
    [completed_at]
);
GO
