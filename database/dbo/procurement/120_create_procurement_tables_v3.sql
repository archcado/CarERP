-- =====================================================================
-- 檔案：120_create_procurement_tables_v3.sql
-- 版本：Schema v3（帳務、訂單、採購與驗證整合版本）
-- 資料庫：CarERP（SQL Server）
-- 原始依據：原版 Schema、既有銷售資料模型、帳務頁面與 JSON 欄位差異分析
-- 注意：本檔為既有資料模型的整合結果，不是憑空建立
-- =====================================================================

-- File: 120_create_procurement_tables_v3.sql
-- Version: v3
-- Module: procurement
-- Purpose: Define v3 procurement and vehicle maintenance tables for clean-schema deployment.
-- Database: CarERP
-- Dependencies: employees, vehicles
-- Depended by: accounting_purchases, documents, inventory preparation workflows
-- Execution order: 120
-- Production/demo classification: production

CREATE TABLE [dbo].[procurements] (
    [procurement_seq] BIGINT IDENTITY(1,1) NOT NULL,
    [procurement_id] AS (
        CONVERT(
            VARCHAR(12),
            'PUR' + RIGHT(
                REPLICATE('0', 9) + CONVERT(VARCHAR(19), [procurement_seq]),
                9
            )
        )
    ) PERSISTED NOT NULL,

    [vehicle_id] VARCHAR(6) NOT NULL,
    [procurement_date] DATE NOT NULL,

    -- 新台幣金額統一使用 DECIMAL(12,0)，不保留小數。
    [purchase_price] DECIMAL(12,0) NOT NULL,

    [buyer_employee_id] VARCHAR(6) NOT NULL,
    [seller_type] VARCHAR(20) NULL,
    [seller_name] NVARCHAR(100) NOT NULL,
    [seller_id_number] VARCHAR(20) NULL,
    [acquisition_source_code] VARCHAR(30) NULL,

    [is_trade_in] BIT NOT NULL
        CONSTRAINT [df_procurements_is_trade_in]
            DEFAULT ((0)),

    [trade_in_amount] DECIMAL(12,0) NOT NULL
        CONSTRAINT [df_procurements_trade_in_amount]
            DEFAULT ((0)),

    [procurement_status] VARCHAR(30) NOT NULL
        CONSTRAINT [df_procurements_status]
            DEFAULT ('DRAFT'),

    [approved_by_employee_id] VARCHAR(6) NULL,
    [approved_at] DATETIME2(0) NULL,
    [completed_at] DATETIME2(0) NULL,
    [note] NVARCHAR(500) NULL,

    [created_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_procurements_created_at]
            DEFAULT (SYSDATETIME()),

    [updated_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_procurements_updated_at]
            DEFAULT (SYSDATETIME()),

    CONSTRAINT [pk_procurements]
        PRIMARY KEY CLUSTERED ([procurement_id] ASC),

    CONSTRAINT [uq_procurements_vehicle_id]
        UNIQUE NONCLUSTERED ([vehicle_id] ASC),

    CONSTRAINT [ck_procurements_purchase_price]
        CHECK ([purchase_price] >= 0),

    CONSTRAINT [ck_procurements_trade_in_amount]
        CHECK (
            [trade_in_amount] >= 0
            AND (
                (
                    [is_trade_in] = 0
                    AND [trade_in_amount] = 0
                )
                OR [is_trade_in] = 1
            )
        ),

    CONSTRAINT [ck_procurements_status]
        CHECK (
            [procurement_status] IN (
                'DRAFT',
                'PENDING_REVIEW',
                'APPROVED',
                'COMPLETED',
                'REJECTED'
            )
        ),

    CONSTRAINT [ck_procurements_approval_lifecycle]
        CHECK (
            (
                [procurement_status] IN (
                    'DRAFT',
                    'PENDING_REVIEW',
                    'REJECTED'
                )
                AND [approved_by_employee_id] IS NULL
                AND [approved_at] IS NULL
            )
            OR
            (
                [procurement_status] IN (
                    'APPROVED',
                    'COMPLETED'
                )
                AND [approved_by_employee_id] IS NOT NULL
                AND [approved_at] IS NOT NULL
            )
        ),

    CONSTRAINT [ck_procurements_completed_at]
        CHECK (
            (
                [procurement_status] = 'COMPLETED'
                AND [completed_at] IS NOT NULL
            )
            OR
            (
                [procurement_status] <> 'COMPLETED'
                AND [completed_at] IS NULL
            )
        ),

    CONSTRAINT [fk_procurements_vehicle]
        FOREIGN KEY ([vehicle_id])
        REFERENCES [dbo].[vehicles] ([vehicle_id]),

    CONSTRAINT [fk_procurements_buyer_employee]
        FOREIGN KEY ([buyer_employee_id])
        REFERENCES [dbo].[employees] ([employee_id]),

    CONSTRAINT [fk_procurements_approved_by_employee]
        FOREIGN KEY ([approved_by_employee_id])
        REFERENCES [dbo].[employees] ([employee_id])
);
GO

CREATE INDEX [ix_procurements_status_date]
ON [dbo].[procurements] (
    [procurement_status],
    [procurement_date]
);
GO

CREATE TABLE [dbo].[vehicle_maintenance] (
    [maintenance_seq] BIGINT IDENTITY(1,1) NOT NULL,
    [maintenance_id] AS (
        CONVERT(
            VARCHAR(12),
            'MNT' + RIGHT(
                REPLICATE('0', 9) + CONVERT(VARCHAR(19), [maintenance_seq]),
                9
            )
        )
    ) PERSISTED NOT NULL,

    [vehicle_id] VARCHAR(6) NOT NULL,
    [vendor_name] NVARCHAR(100) NULL,
    [item_description] NVARCHAR(500) NOT NULL,

    -- 整備成本以新台幣元儲存，不保留小數。
    [cost] DECIMAL(12,0) NOT NULL
        CONSTRAINT [df_vehicle_maintenance_cost]
            DEFAULT ((0)),

    [start_date] DATE NOT NULL,
    [completion_date] DATE NULL,

    [maintenance_status] VARCHAR(30) NOT NULL
        CONSTRAINT [df_vehicle_maintenance_status]
            DEFAULT ('PENDING'),

    [created_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_vehicle_maintenance_created_at]
            DEFAULT (SYSDATETIME()),

    [updated_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_vehicle_maintenance_updated_at]
            DEFAULT (SYSDATETIME()),

    CONSTRAINT [pk_vehicle_maintenance]
        PRIMARY KEY CLUSTERED ([maintenance_id] ASC),

    CONSTRAINT [ck_vehicle_maintenance_cost]
        CHECK ([cost] >= 0),

    CONSTRAINT [ck_vehicle_maintenance_status]
        CHECK (
            [maintenance_status] IN (
                'PENDING',
                'IN_PROGRESS',
                'COMPLETED',
                'CANCELLED'
            )
        ),

    CONSTRAINT [ck_vehicle_maintenance_completion_date]
        CHECK (
            (
                [maintenance_status] = 'COMPLETED'
                AND [completion_date] IS NOT NULL
            )
            OR
            (
                [maintenance_status] <> 'COMPLETED'
                AND [completion_date] IS NULL
            )
        ),

    CONSTRAINT [fk_vehicle_maintenance_vehicle]
        FOREIGN KEY ([vehicle_id])
        REFERENCES [dbo].[vehicles] ([vehicle_id])
);
GO

CREATE INDEX [ix_vehicle_maintenance_vehicle_status]
ON [dbo].[vehicle_maintenance] (
    [vehicle_id],
    [maintenance_status],
    [start_date]
);
GO