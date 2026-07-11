-- ============================================================================
-- 檔案名稱：200_create_orders_v2.sql
-- 資料庫：SQL Server
-- 模組：銷售訂單
--
-- 用途：
--   建立成交訂單主檔，作為實際成交金額、承辦業務、成交車輛與交車狀態
--   的權威資料來源。
--
-- 本次業務模組必要調整：
--   1. 新增 opportunity_id，記錄訂單由哪一筆銷售商機轉換而來。
--   2. 新增 total_amount，供業務中心統計本月成交金額。
--   3. 增加 completed_at 與 cancelled_at，避免只靠狀態無法判斷發生時間。
--   4. 改用 filtered unique index，讓已取消訂單不會永久鎖住車輛。
--
-- 商業規則：
--   一筆商機最多轉換成一筆訂單。
--   同一輛車同一時間只能存在一筆未取消訂單。
--
-- 相依關係：
--   customers
--   vehicles
--   salespersons
--   sales_opportunities
-- ============================================================================

-- 建立銷售訂單主檔。
CREATE TABLE [dbo].[orders] (
    -- 產生 ORD001、ORD002 等訂單代碼。
    [order_seq]       INT             IDENTITY (1, 1) NOT NULL,
    [order_id]        AS (
        CONVERT(
            VARCHAR(6),
            'ORD' + RIGHT('000' + CONVERT(VARCHAR(3), [order_seq]), 3)
        )
    ) PERSISTED NOT NULL,

    -- 訂單的客戶、車輛、承辦業務與來源商機。
    [customer_id]     VARCHAR(6)      NOT NULL,
    [vehicle_id]      VARCHAR(6)      NOT NULL,
    [salesperson_id]  VARCHAR(6)      NOT NULL,
    [opportunity_id]  VARCHAR(6)      NULL,

    -- total_amount 是實際成交金額；deposit_amount 是已收訂金。
    [total_amount]    DECIMAL(12, 2)  NOT NULL,
    [deposit_amount]  DECIMAL(12, 2)  NOT NULL
        CONSTRAINT [df_orders_deposit_amount] DEFAULT ((0.00)),

    [payment_method]  VARCHAR(30)     NOT NULL,
    [order_status]    VARCHAR(20)     NOT NULL
        CONSTRAINT [df_orders_order_status] DEFAULT ('PENDING'),

    -- 訂單完成、取消與交車時間。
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

-- 一筆商機最多只能轉換成一筆正式訂單。
CREATE UNIQUE INDEX [ux_orders_opportunity]
ON [dbo].[orders] ([opportunity_id])
WHERE [opportunity_id] IS NOT NULL;
GO

-- 已取消訂單不應永久阻止該車輛重新建立訂單。
CREATE UNIQUE INDEX [ux_orders_vehicle_not_cancelled]
ON [dbo].[orders] ([vehicle_id])
WHERE [order_status] <> 'CANCELLED';
GO

-- 支援依業務與完成時間計算本月成交數及成交金額。
CREATE INDEX [ix_orders_salesperson_completed]
ON [dbo].[orders] (
    [salesperson_id],
    [order_status],
    [completed_at]
);
GO
