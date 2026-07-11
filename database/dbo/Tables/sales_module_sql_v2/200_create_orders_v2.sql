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
-- 瑼??迂嚗?00_create_orders_v2.sql
-- 鞈?摨恬?SQL Server
-- 璅∠?嚗?株???
--
-- ?券?
--   撱箇??漱閮銝餅?嚗??箏祕??鈭日?憿颲行平??鈭方?頛?鈭方????
--   ??憡???皞?
--
-- ?祆活璆剖?璅∠?敹?隤踵嚗?
--   1. ?啣? opportunity_id嚗????桃?芯?蝑?桀?璈?????
--   2. ?啣? total_amount嚗?璆剖?銝剖?蝯梯??祆??漱????
--   3. 憓? completed_at ??cancelled_at嚗????瘜?瑞????
--   4. ?寧 filtered unique index嚗?撌脣?瘨??桐??偶銋?雿?頛?
--
-- ?平閬?嚗?
--   銝蝑?璈?憭???銝蝑??柴?
--   ??頛??????芾摮銝蝑??閮??
--
-- ?訾???嚗?
--   customers
--   vehicles
--   salespersons
--   sales_opportunities
-- ============================================================================

-- 撱箇??瑕閮銝餅???
CREATE TABLE [dbo].[orders] (
    -- ?Ｙ? ORD001?RD002 蝑??桐誨蝣潦?
    [order_seq]       INT             IDENTITY (1, 1) NOT NULL,
    [order_id]        AS (
        CONVERT(
            VARCHAR(6),
            'ORD' + RIGHT('000' + CONVERT(VARCHAR(3), [order_seq]), 3)
        )
    ) PERSISTED NOT NULL,

    -- 閮?恥?嗚?頛颲行平??靘?????
    [customer_id]     VARCHAR(6)      NOT NULL,
    [vehicle_id]      VARCHAR(6)      NOT NULL,
    [salesperson_id]  VARCHAR(6)      NOT NULL,
    [opportunity_id]  VARCHAR(6)      NULL,

    -- total_amount ?臬祕??鈭日?憿?deposit_amount ?臬歇?嗉???
    [total_amount]    DECIMAL(12, 2)  NOT NULL,
    [deposit_amount]  DECIMAL(12, 2)  NOT NULL
        CONSTRAINT [df_orders_deposit_amount] DEFAULT ((0.00)),

    [payment_method]  VARCHAR(30)     NOT NULL,
    [order_status]    VARCHAR(20)     NOT NULL
        CONSTRAINT [df_orders_order_status] DEFAULT ('PENDING'),

    -- 閮摰???瘨?鈭方?????
    [delivery_date]   DATE            NULL,
    [completed_at]    DATETIME2(0)    NULL,
    [cancelled_at]    DATETIME2(0)    NULL,

    [note]            NVARCHAR(500)   NULL,
    [created_at]      DATETIME2(0)    NOT NULL
        CONSTRAINT [df_orders_created_at] DEFAULT (SYSDATETIME()),
    [updated_at]      DATETIME2(0)    NOT NULL
        CONSTRAINT [df_orders_updated_at] DEFAULT (SYSDATETIME()),

    CONSTRAINT [pk_orders]
        PRIMARY KEY CLUSTERED ([order_id] ASC),

    CONSTRAINT [fk_orders_customer]
        FOREIGN KEY ([customer_id])
        REFERENCES [dbo].[customers] ([customer_id]),

    CONSTRAINT [fk_orders_vehicle]
        FOREIGN KEY ([vehicle_id])
        REFERENCES [dbo].[vehicles] ([vehicle_id]),

    CONSTRAINT [fk_orders_salesperson]
        FOREIGN KEY ([salesperson_id])
        REFERENCES [dbo].[salespersons] ([salesperson_id]),

    CONSTRAINT [fk_orders_opportunity]
        FOREIGN KEY ([opportunity_id])
        REFERENCES [dbo].[sales_opportunities] ([opportunity_id]),

    CONSTRAINT [ck_orders_amounts]
        CHECK (
            [total_amount] >= 0
            AND [deposit_amount] >= 0
            AND [deposit_amount] <= [total_amount]
        ),

    CONSTRAINT [ck_orders_status]
        CHECK (
            [order_status] IN (
                'PENDING',
                'PROCESSING',
                'COMPLETED',
                'CANCELLED'
            )
        ),

    CONSTRAINT [ck_orders_lifecycle]
        CHECK (
            (
                [order_status] IN ('PENDING', 'PROCESSING')
                AND [completed_at] IS NULL
                AND [cancelled_at] IS NULL
            )
            OR
            (
                [order_status] = 'COMPLETED'
                AND [completed_at] IS NOT NULL
                AND [cancelled_at] IS NULL
            )
            OR
            (
                [order_status] = 'CANCELLED'
                AND [cancelled_at] IS NOT NULL
                AND [completed_at] IS NULL
            )
        )
);
GO

-- 銝蝑?璈?憭?質???銝蝑迤撘??柴?
CREATE UNIQUE INDEX [ux_orders_opportunity]
ON [dbo].[orders] ([opportunity_id])
WHERE [opportunity_id] IS NOT NULL;
GO

-- 撌脣?瘨??桐??偶銋甇Ｚ府頠??撱箇?閮??
CREATE UNIQUE INDEX [ux_orders_vehicle_not_cancelled]
ON [dbo].[orders] ([vehicle_id])
WHERE [order_status] <> 'CANCELLED';
GO

-- ?舀靘平??摰???閮??祆??漱?詨??漱????
CREATE INDEX [ix_orders_salesperson_completed]
ON [dbo].[orders] (
    [salesperson_id],
    [order_status],
    [completed_at]
);
GO
