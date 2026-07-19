-- =====================================================================
-- 檔案：130_create_accounting_tables_v3.sql
-- 版本：Schema v3（帳務、訂單、採購與驗證整合版本）
-- 資料庫：CarERP（SQL Server）
-- 原始依據：原版 Schema、既有銷售資料模型、帳務頁面與 JSON 欄位差異分析
-- 注意：本檔為既有資料模型的整合結果，不是憑空建立
-- =====================================================================

-- File: 130_create_accounting_tables_v3.sql
-- Version: v3
-- Module: accounting
-- Purpose: Define accounting dictionaries, ledgers, and commission tables for CarERP v3.
-- Database: CarERP
-- Dependencies: user_accounts, employees, orders, procurements, vehicle_maintenance, salespersons
-- Depended by: accounting views and finance workflows
-- Execution order: 130
-- Production/demo classification: production
-- Notes: Cross-table status-specific review rules stay in Service logic where SQL Server CHECK constraints cannot reference lookup row content.

CREATE TABLE [dbo].[accounting_statuses] (
    [accounting_status_id] TINYINT IDENTITY(1,1) NOT NULL,
    [status_code] VARCHAR(30) NOT NULL,
    [accounting_scope] VARCHAR(20) NOT NULL,
    [status_name] NVARCHAR(50) NOT NULL,
    [sort_order] SMALLINT NOT NULL
        CONSTRAINT [df_accounting_statuses_sort_order] DEFAULT ((0)),
    [is_active] BIT NOT NULL
        CONSTRAINT [df_accounting_statuses_is_active] DEFAULT ((1)),
    [created_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_accounting_statuses_created_at] DEFAULT (SYSDATETIME()),

    CONSTRAINT [pk_accounting_statuses]
        PRIMARY KEY CLUSTERED ([accounting_status_id] ASC),

    CONSTRAINT [ck_accounting_statuses_scope]
        CHECK ([accounting_scope] IN ('SALES', 'PURCHASE')),

    CONSTRAINT [uq_accounting_statuses_code_scope]
        UNIQUE NONCLUSTERED (
            [status_code] ASC,
            [accounting_scope] ASC
        ),

    CONSTRAINT [uq_accounting_statuses_id_scope]
        UNIQUE NONCLUSTERED (
            [accounting_status_id] ASC,
            [accounting_scope] ASC
        )
);
GO

CREATE TABLE [dbo].[accounting_entry_types] (
    [entry_type_code] VARCHAR(40) NOT NULL,
    [applies_to] VARCHAR(20) NOT NULL,
    [entry_type_name] NVARCHAR(80) NOT NULL,
    [cash_effect] SMALLINT NOT NULL,
    [revenue_effect] SMALLINT NOT NULL,
    [sort_order] SMALLINT NOT NULL
        CONSTRAINT [df_accounting_entry_types_sort_order] DEFAULT ((0)),
    [is_active] BIT NOT NULL
        CONSTRAINT [df_accounting_entry_types_is_active] DEFAULT ((1)),
    [created_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_accounting_entry_types_created_at] DEFAULT (SYSDATETIME()),

    CONSTRAINT [pk_accounting_entry_types]
        PRIMARY KEY CLUSTERED (
            [entry_type_code] ASC,
            [applies_to] ASC
        ),

    CONSTRAINT [ck_accounting_entry_types_applies_to]
        CHECK ([applies_to] IN ('SALES', 'PURCHASE')),

    CONSTRAINT [ck_accounting_entry_types_cash_effect]
        CHECK ([cash_effect] IN (-1, 0, 1)),

    CONSTRAINT [ck_accounting_entry_types_revenue_effect]
        CHECK ([revenue_effect] IN (-1, 0, 1))
);
GO

CREATE TABLE [dbo].[accounting_sales] (
    [accounting_sales_pk] BIGINT IDENTITY(1,1) NOT NULL,
    [accounting_sales_id] AS (
        CONVERT(
            VARCHAR(12),
            'ACS' + RIGHT(
                REPLICATE('0', 9)
                + CONVERT(VARCHAR(19), [accounting_sales_pk]),
                9
            )
        )
    ) PERSISTED NOT NULL,

    [order_id] VARCHAR(12) NOT NULL,
    [accounting_scope] VARCHAR(20) NOT NULL
        CONSTRAINT [df_accounting_sales_scope] DEFAULT ('SALES'),
    [source_type] VARCHAR(30) NOT NULL,
    [accounting_status_id] TINYINT NOT NULL,
    [transaction_date] DATE NOT NULL,
    [handled_by_employee_id] VARCHAR(6) NOT NULL,
    [reviewed_by_employee_id] VARCHAR(6) NULL,
    [reviewed_at] DATETIME2(0) NULL,
    [reason] NVARCHAR(300) NULL,
    [note] NVARCHAR(500) NULL,
    [invoice_number] VARCHAR(40) NULL,
    [billing_date] DATE NULL,
    [due_date] DATE NULL,
    [created_by_user_id] BIGINT NOT NULL,
    [created_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_accounting_sales_created_at] DEFAULT (SYSDATETIME()),
    [updated_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_accounting_sales_updated_at] DEFAULT (SYSDATETIME()),

    CONSTRAINT [pk_accounting_sales]
        PRIMARY KEY CLUSTERED ([accounting_sales_pk] ASC),

    CONSTRAINT [uq_accounting_sales_id]
        UNIQUE NONCLUSTERED ([accounting_sales_id] ASC),

    CONSTRAINT [uq_accounting_sales_order_id]
        UNIQUE NONCLUSTERED ([order_id] ASC),

    CONSTRAINT [ck_accounting_sales_scope]
        CHECK ([accounting_scope] = 'SALES'),

    CONSTRAINT [ck_accounting_sales_source_type]
        CHECK (
            [source_type] IN (
                'VEHICLE_SALE',
                'CANCELLED_ORDER_DEPOSIT'
            )
        ),

    CONSTRAINT [ck_accounting_sales_review_pair]
        CHECK (
            (
                [reviewed_by_employee_id] IS NULL
                AND [reviewed_at] IS NULL
            )
            OR
            (
                [reviewed_by_employee_id] IS NOT NULL
                AND [reviewed_at] IS NOT NULL
            )
        ),

    CONSTRAINT [fk_accounting_sales_order]
        FOREIGN KEY ([order_id])
        REFERENCES [dbo].[orders] ([order_id]),

    CONSTRAINT [fk_accounting_sales_status]
        FOREIGN KEY (
            [accounting_status_id],
            [accounting_scope]
        )
        REFERENCES [dbo].[accounting_statuses] (
            [accounting_status_id],
            [accounting_scope]
        ),

    CONSTRAINT [fk_accounting_sales_handled_by_employee]
        FOREIGN KEY ([handled_by_employee_id])
        REFERENCES [dbo].[employees] ([employee_id]),

    CONSTRAINT [fk_accounting_sales_reviewed_by_employee]
        FOREIGN KEY ([reviewed_by_employee_id])
        REFERENCES [dbo].[employees] ([employee_id]),

    CONSTRAINT [fk_accounting_sales_created_by_user]
        FOREIGN KEY ([created_by_user_id])
        REFERENCES [dbo].[user_accounts] ([user_id])
);
GO

CREATE INDEX [ix_accounting_sales_status_date]
ON [dbo].[accounting_sales] (
    [accounting_status_id],
    [transaction_date]
);
GO

CREATE TABLE [dbo].[accounting_sales_entries] (
    [sales_entry_id] BIGINT IDENTITY(1,1) NOT NULL,
    [accounting_sales_pk] BIGINT NOT NULL,
    [entry_scope] VARCHAR(20) NOT NULL
        CONSTRAINT [df_accounting_sales_entries_scope] DEFAULT ('SALES'),
    [entry_type_code] VARCHAR(40) NOT NULL,
    [entry_date] DATE NOT NULL,

    -- 新台幣金額以元儲存，不保留小數。
    [amount] DECIMAL(12,0) NOT NULL,

    [payment_method_code] VARCHAR(30) NULL,
    [reference_no] VARCHAR(100) NULL,
    [is_voided] BIT NOT NULL
        CONSTRAINT [df_accounting_sales_entries_is_voided] DEFAULT ((0)),
    [voided_by_user_id] BIGINT NULL,
    [voided_at] DATETIME2(0) NULL,
    [void_reason] NVARCHAR(200) NULL,
    [note] NVARCHAR(500) NULL,
    [created_by_user_id] BIGINT NOT NULL,
    [created_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_accounting_sales_entries_created_at] DEFAULT (SYSDATETIME()),

    CONSTRAINT [pk_accounting_sales_entries]
        PRIMARY KEY CLUSTERED ([sales_entry_id] ASC),

    CONSTRAINT [ck_accounting_sales_entries_scope]
        CHECK ([entry_scope] = 'SALES'),

    CONSTRAINT [ck_accounting_sales_entries_amount]
        CHECK ([amount] > 0),

    CONSTRAINT [ck_accounting_sales_entries_void_lifecycle]
        CHECK (
            (
                [is_voided] = 0
                AND [voided_by_user_id] IS NULL
                AND [voided_at] IS NULL
                AND [void_reason] IS NULL
            )
            OR
            (
                [is_voided] = 1
                AND [voided_by_user_id] IS NOT NULL
                AND [voided_at] IS NOT NULL
                AND [void_reason] IS NOT NULL
            )
        ),

    CONSTRAINT [fk_accounting_sales_entries_sales]
        FOREIGN KEY ([accounting_sales_pk])
        REFERENCES [dbo].[accounting_sales] ([accounting_sales_pk]),

    CONSTRAINT [fk_accounting_sales_entries_entry_type]
        FOREIGN KEY (
            [entry_type_code],
            [entry_scope]
        )
        REFERENCES [dbo].[accounting_entry_types] (
            [entry_type_code],
            [applies_to]
        ),

    CONSTRAINT [fk_accounting_sales_entries_created_by_user]
        FOREIGN KEY ([created_by_user_id])
        REFERENCES [dbo].[user_accounts] ([user_id]),

    CONSTRAINT [fk_accounting_sales_entries_voided_by_user]
        FOREIGN KEY ([voided_by_user_id])
        REFERENCES [dbo].[user_accounts] ([user_id])
);
GO

CREATE INDEX [ix_accounting_sales_entries_sales_date]
ON [dbo].[accounting_sales_entries] (
    [accounting_sales_pk],
    [entry_date],
    [sales_entry_id]
);
GO

CREATE UNIQUE INDEX [ux_accounting_sales_entries_revenue_active]
ON [dbo].[accounting_sales_entries] ([accounting_sales_pk])
WHERE [entry_type_code] = 'SALES_REVENUE'
  AND [entry_scope] = 'SALES'
  AND [is_voided] = 0;
GO

CREATE TABLE [dbo].[accounting_purchases] (
    [accounting_purchase_pk] BIGINT IDENTITY(1,1) NOT NULL,
    [accounting_purchase_id] AS (
        CONVERT(
            VARCHAR(12),
            'ACP' + RIGHT(
                REPLICATE('0', 9)
                + CONVERT(VARCHAR(19), [accounting_purchase_pk]),
                9
            )
        )
    ) PERSISTED NOT NULL,

    [accounting_scope] VARCHAR(20) NOT NULL
        CONSTRAINT [df_accounting_purchases_scope] DEFAULT ('PURCHASE'),
    [source_type] VARCHAR(30) NOT NULL,
    [procurement_id] VARCHAR(12) NULL,
    [maintenance_id] VARCHAR(12) NULL,
    [accounting_status_id] TINYINT NOT NULL,
    [transaction_date] DATE NOT NULL,
    [handled_by_employee_id] VARCHAR(6) NOT NULL,
    [reviewed_by_employee_id] VARCHAR(6) NULL,
    [reviewed_at] DATETIME2(0) NULL,
    [billing_date] DATE NULL,
    [due_date] DATE NULL,
    [note] NVARCHAR(500) NULL,
    [created_by_user_id] BIGINT NOT NULL,
    [created_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_accounting_purchases_created_at] DEFAULT (SYSDATETIME()),
    [updated_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_accounting_purchases_updated_at] DEFAULT (SYSDATETIME()),

    CONSTRAINT [pk_accounting_purchases]
        PRIMARY KEY CLUSTERED ([accounting_purchase_pk] ASC),

    CONSTRAINT [uq_accounting_purchases_id]
        UNIQUE NONCLUSTERED ([accounting_purchase_id] ASC),

    CONSTRAINT [ck_accounting_purchases_scope]
        CHECK ([accounting_scope] = 'PURCHASE'),

    CONSTRAINT [ck_accounting_purchases_source_type]
        CHECK (
            [source_type] IN (
                'PROCUREMENT',
                'MAINTENANCE'
            )
        ),

    CONSTRAINT [ck_accounting_purchases_source_link]
        CHECK (
            (
                [source_type] = 'PROCUREMENT'
                AND [procurement_id] IS NOT NULL
                AND [maintenance_id] IS NULL
            )
            OR
            (
                [source_type] = 'MAINTENANCE'
                AND [maintenance_id] IS NOT NULL
                AND [procurement_id] IS NULL
            )
        ),

    CONSTRAINT [ck_accounting_purchases_review_pair]
        CHECK (
            (
                [reviewed_by_employee_id] IS NULL
                AND [reviewed_at] IS NULL
            )
            OR
            (
                [reviewed_by_employee_id] IS NOT NULL
                AND [reviewed_at] IS NOT NULL
            )
        ),

    CONSTRAINT [fk_accounting_purchases_status]
        FOREIGN KEY (
            [accounting_status_id],
            [accounting_scope]
        )
        REFERENCES [dbo].[accounting_statuses] (
            [accounting_status_id],
            [accounting_scope]
        ),

    CONSTRAINT [fk_accounting_purchases_procurement]
        FOREIGN KEY ([procurement_id])
        REFERENCES [dbo].[procurements] ([procurement_id]),

    CONSTRAINT [fk_accounting_purchases_maintenance]
        FOREIGN KEY ([maintenance_id])
        REFERENCES [dbo].[vehicle_maintenance] ([maintenance_id]),

    CONSTRAINT [fk_accounting_purchases_handled_by_employee]
        FOREIGN KEY ([handled_by_employee_id])
        REFERENCES [dbo].[employees] ([employee_id]),

    CONSTRAINT [fk_accounting_purchases_reviewed_by_employee]
        FOREIGN KEY ([reviewed_by_employee_id])
        REFERENCES [dbo].[employees] ([employee_id]),

    CONSTRAINT [fk_accounting_purchases_created_by_user]
        FOREIGN KEY ([created_by_user_id])
        REFERENCES [dbo].[user_accounts] ([user_id])
);
GO

CREATE UNIQUE INDEX [ux_accounting_purchases_procurement_id]
ON [dbo].[accounting_purchases] ([procurement_id])
WHERE [procurement_id] IS NOT NULL;
GO

CREATE UNIQUE INDEX [ux_accounting_purchases_maintenance_id]
ON [dbo].[accounting_purchases] ([maintenance_id])
WHERE [maintenance_id] IS NOT NULL;
GO

CREATE INDEX [ix_accounting_purchases_status_date]
ON [dbo].[accounting_purchases] (
    [accounting_status_id],
    [transaction_date]
);
GO

CREATE TABLE [dbo].[accounting_purchase_entries] (
    [purchase_entry_id] BIGINT IDENTITY(1,1) NOT NULL,
    [accounting_purchase_pk] BIGINT NOT NULL,
    [entry_scope] VARCHAR(20) NOT NULL
        CONSTRAINT [df_accounting_purchase_entries_scope] DEFAULT ('PURCHASE'),
    [entry_type_code] VARCHAR(40) NOT NULL,
    [entry_date] DATE NOT NULL,

    -- 新台幣金額以元儲存，不保留小數。
    [amount] DECIMAL(12,0) NOT NULL,

    [payment_method_code] VARCHAR(30) NULL,
    [reference_no] VARCHAR(100) NULL,
    [is_voided] BIT NOT NULL
        CONSTRAINT [df_accounting_purchase_entries_is_voided] DEFAULT ((0)),
    [voided_by_user_id] BIGINT NULL,
    [voided_at] DATETIME2(0) NULL,
    [void_reason] NVARCHAR(200) NULL,
    [note] NVARCHAR(500) NULL,
    [created_by_user_id] BIGINT NOT NULL,
    [created_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_accounting_purchase_entries_created_at] DEFAULT (SYSDATETIME()),

    CONSTRAINT [pk_accounting_purchase_entries]
        PRIMARY KEY CLUSTERED ([purchase_entry_id] ASC),

    CONSTRAINT [ck_accounting_purchase_entries_scope]
        CHECK ([entry_scope] = 'PURCHASE'),

    CONSTRAINT [ck_accounting_purchase_entries_amount]
        CHECK ([amount] > 0),

    CONSTRAINT [ck_accounting_purchase_entries_void_lifecycle]
        CHECK (
            (
                [is_voided] = 0
                AND [voided_by_user_id] IS NULL
                AND [voided_at] IS NULL
                AND [void_reason] IS NULL
            )
            OR
            (
                [is_voided] = 1
                AND [voided_by_user_id] IS NOT NULL
                AND [voided_at] IS NOT NULL
                AND [void_reason] IS NOT NULL
            )
        ),

    CONSTRAINT [fk_accounting_purchase_entries_purchase]
        FOREIGN KEY ([accounting_purchase_pk])
        REFERENCES [dbo].[accounting_purchases] ([accounting_purchase_pk]),

    CONSTRAINT [fk_accounting_purchase_entries_entry_type]
        FOREIGN KEY (
            [entry_type_code],
            [entry_scope]
        )
        REFERENCES [dbo].[accounting_entry_types] (
            [entry_type_code],
            [applies_to]
        ),

    CONSTRAINT [fk_accounting_purchase_entries_created_by_user]
        FOREIGN KEY ([created_by_user_id])
        REFERENCES [dbo].[user_accounts] ([user_id]),

    CONSTRAINT [fk_accounting_purchase_entries_voided_by_user]
        FOREIGN KEY ([voided_by_user_id])
        REFERENCES [dbo].[user_accounts] ([user_id])
);
GO

CREATE INDEX [ix_accounting_purchase_entries_purchase_date]
ON [dbo].[accounting_purchase_entries] (
    [accounting_purchase_pk],
    [entry_date],
    [purchase_entry_id]
);
GO

CREATE TABLE [dbo].[sales_commissions] (
    [commission_id] BIGINT IDENTITY(1,1) NOT NULL,
    [accounting_sales_pk] BIGINT NOT NULL,
    [salesperson_id] VARCHAR(6) NOT NULL,

    -- 新台幣佣金以元儲存，不保留小數。
    [commission_amount] DECIMAL(12,0) NOT NULL,

    [commission_status] VARCHAR(30) NOT NULL
        CONSTRAINT [df_sales_commissions_status] DEFAULT ('PENDING'),
    [is_voided] BIT NOT NULL
        CONSTRAINT [df_sales_commissions_is_voided] DEFAULT ((0)),
    [voided_by_user_id] BIGINT NULL,
    [voided_at] DATETIME2(0) NULL,
    [void_reason] NVARCHAR(200) NULL,
    [calculated_at] DATE NOT NULL,
    [approved_by_employee_id] VARCHAR(6) NULL,
    [approved_at] DATETIME2(0) NULL,
    [paid_at] DATETIME2(0) NULL,
    [note] NVARCHAR(500) NULL,
    [created_by_user_id] BIGINT NOT NULL,
    [created_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_sales_commissions_created_at] DEFAULT (SYSDATETIME()),
    [updated_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_sales_commissions_updated_at] DEFAULT (SYSDATETIME()),

    CONSTRAINT [pk_sales_commissions]
        PRIMARY KEY CLUSTERED ([commission_id] ASC),

    CONSTRAINT [ck_sales_commissions_amount]
        CHECK ([commission_amount] >= 0),

    CONSTRAINT [ck_sales_commissions_status]
        CHECK (
            [commission_status] IN (
                'PENDING',
                'APPROVED',
                'PAYABLE',
                'PAID'
            )
        ),

    CONSTRAINT [ck_sales_commissions_approval_lifecycle]
        CHECK (
            (
                [commission_status] = 'PENDING'
                AND [approved_by_employee_id] IS NULL
                AND [approved_at] IS NULL
                AND [paid_at] IS NULL
            )
            OR
            (
                [commission_status] IN ('APPROVED', 'PAYABLE')
                AND [approved_by_employee_id] IS NOT NULL
                AND [approved_at] IS NOT NULL
                AND [paid_at] IS NULL
            )
            OR
            (
                [commission_status] = 'PAID'
                AND [approved_by_employee_id] IS NOT NULL
                AND [approved_at] IS NOT NULL
                AND [paid_at] IS NOT NULL
            )
        ),

    CONSTRAINT [ck_sales_commissions_void_lifecycle]
        CHECK (
            (
                [is_voided] = 0
                AND [voided_by_user_id] IS NULL
                AND [voided_at] IS NULL
                AND [void_reason] IS NULL
            )
            OR
            (
                [is_voided] = 1
                AND [voided_by_user_id] IS NOT NULL
                AND [voided_at] IS NOT NULL
                AND [void_reason] IS NOT NULL
            )
        ),

    CONSTRAINT [fk_sales_commissions_accounting_sales]
        FOREIGN KEY ([accounting_sales_pk])
        REFERENCES [dbo].[accounting_sales] ([accounting_sales_pk]),

    CONSTRAINT [fk_sales_commissions_salesperson]
        FOREIGN KEY ([salesperson_id])
        REFERENCES [dbo].[salespersons] ([salesperson_id]),

    CONSTRAINT [fk_sales_commissions_approved_by_employee]
        FOREIGN KEY ([approved_by_employee_id])
        REFERENCES [dbo].[employees] ([employee_id]),

    CONSTRAINT [fk_sales_commissions_created_by_user]
        FOREIGN KEY ([created_by_user_id])
        REFERENCES [dbo].[user_accounts] ([user_id]),

    CONSTRAINT [fk_sales_commissions_voided_by_user]
        FOREIGN KEY ([voided_by_user_id])
        REFERENCES [dbo].[user_accounts] ([user_id])
);
GO

CREATE UNIQUE INDEX [ux_sales_commissions_active_salesperson]
ON [dbo].[sales_commissions] (
    [accounting_sales_pk],
    [salesperson_id]
)
WHERE [is_voided] = 0;
GO

CREATE INDEX [ix_sales_commissions_status]
ON [dbo].[sales_commissions] (
    [commission_status],
    [calculated_at]
);
GO