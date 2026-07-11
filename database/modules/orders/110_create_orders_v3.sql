-- =====================================================================
-- 檔案：110_create_orders_v3.sql
-- 版本：Schema v3（帳務、訂單、採購與驗證整合版本）
-- 資料庫：CarERP（SQL Server）
-- 原始依據：原版 Schema、既有銷售資料模型、帳務頁面與 JSON 欄位差異分析
-- 注意：本檔為既有資料模型的整合結果，不是憑空建立
-- =====================================================================

-- File: 110_create_orders_v3.sql
-- Version: v3
-- Module: orders
-- Purpose: Define v3 order lifecycle with opportunity back-reference and clean-schema constraints.
-- Database: CarERP
-- Dependencies: customers, vehicles, salespersons, sales_opportunities
-- Depended by: accounting_sales, documents, fulfillment workflows
-- Execution order: 110
-- Production/demo classification: production

CREATE TABLE [dbo].[orders] (
    [order_seq] BIGINT IDENTITY(1,1) NOT NULL,
    [order_id] AS (
        CONVERT(
            VARCHAR(12),
            'ORD' + RIGHT(REPLICATE('0', 9) + CONVERT(VARCHAR(19), [order_seq]), 9)
        )
    ) PERSISTED NOT NULL,
    [customer_id] VARCHAR(6) NOT NULL,
    [vehicle_id] VARCHAR(6) NOT NULL,
    [salesperson_id] VARCHAR(6) NOT NULL,
    [opportunity_id] VARCHAR(6) NULL,
    [total_amount] DECIMAL(14,2) NOT NULL,
    [deposit_amount] DECIMAL(14,2) NOT NULL
        CONSTRAINT [df_orders_deposit_amount] DEFAULT ((0.00)),
    [payment_method_code] VARCHAR(30) NULL,
    [order_status] VARCHAR(30) NOT NULL
        CONSTRAINT [df_orders_order_status] DEFAULT ('DRAFT'),
    [order_date] DATE NOT NULL
        CONSTRAINT [df_orders_order_date] DEFAULT (CONVERT(DATE, SYSDATETIME())),
    [delivery_date] DATE NULL,
    [completed_at] DATETIME2(0) NULL,
    [cancelled_at] DATETIME2(0) NULL,
    [cancellation_reason] NVARCHAR(300) NULL,
    [note] NVARCHAR(500) NULL,
    [created_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_orders_created_at] DEFAULT (SYSDATETIME()),
    [updated_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_orders_updated_at] DEFAULT (SYSDATETIME()),
    CONSTRAINT [pk_orders]
        PRIMARY KEY CLUSTERED ([order_id] ASC),
    CONSTRAINT [ck_orders_total_amount]
        CHECK ([total_amount] >= 0),
    CONSTRAINT [ck_orders_deposit_amount]
        CHECK ([deposit_amount] >= 0 AND [deposit_amount] <= [total_amount]),
    CONSTRAINT [ck_orders_order_status]
        CHECK ([order_status] IN ('DRAFT', 'CONFIRMED', 'COMPLETED', 'CANCELLED')),
    CONSTRAINT [ck_orders_lifecycle]
        CHECK (
            ([order_status] IN ('DRAFT', 'CONFIRMED')
                AND [completed_at] IS NULL
                AND [cancelled_at] IS NULL
                AND [cancellation_reason] IS NULL)
            OR ([order_status] = 'COMPLETED'
                AND [completed_at] IS NOT NULL
                AND [cancelled_at] IS NULL
                AND [cancellation_reason] IS NULL)
            OR ([order_status] = 'CANCELLED'
                AND [completed_at] IS NULL
                AND [cancelled_at] IS NOT NULL)
        ),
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
        REFERENCES [dbo].[sales_opportunities] ([opportunity_id])
);
GO

CREATE UNIQUE INDEX [ux_orders_opportunity_id_active]
ON [dbo].[orders] ([opportunity_id])
WHERE [opportunity_id] IS NOT NULL;
GO

CREATE UNIQUE INDEX [ux_orders_vehicle_id_not_cancelled]
ON [dbo].[orders] ([vehicle_id])
WHERE [order_status] <> 'CANCELLED';
GO

CREATE INDEX [ix_orders_salesperson_status_order_date]
ON [dbo].[orders] ([salesperson_id], [order_status], [order_date]);
GO