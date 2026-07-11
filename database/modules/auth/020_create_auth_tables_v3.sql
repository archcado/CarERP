-- =====================================================================
-- 檔案：020_create_auth_tables_v3.sql
-- 版本：Schema v3（帳務、訂單、採購與驗證整合版本）
-- 資料庫：CarERP（SQL Server）
-- 原始依據：原版 Schema、既有銷售資料模型、帳務頁面與 JSON 欄位差異分析
-- 注意：本檔為既有資料模型的整合結果，不是憑空建立
-- =====================================================================

-- File: 020_create_auth_tables_v3.sql
-- Version: v3
-- Module: auth
-- Purpose: Define authorization roles and application user accounts for CarERP v3.
-- Database: CarERP
-- Dependencies: employees
-- Depended by: accounting, user-management, authentication, authorization
-- Execution order: 020
-- Production/demo classification: production

CREATE TABLE [dbo].[roles] (
    [role_id] TINYINT IDENTITY(1,1) NOT NULL,
    [role_code] VARCHAR(30) NOT NULL,
    [role_name] NVARCHAR(50) NOT NULL,
    [description] NVARCHAR(200) NULL,
    [is_active] BIT NOT NULL
        CONSTRAINT [df_roles_is_active] DEFAULT ((1)),
    [created_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_roles_created_at] DEFAULT (SYSDATETIME()),
    [updated_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_roles_updated_at] DEFAULT (SYSDATETIME()),
    CONSTRAINT [pk_roles]
        PRIMARY KEY CLUSTERED ([role_id] ASC),
    CONSTRAINT [uq_roles_role_code]
        UNIQUE NONCLUSTERED ([role_code] ASC)
);
GO

CREATE TABLE [dbo].[user_accounts] (
    [user_id] BIGINT IDENTITY(1,1) NOT NULL,
    [employee_id] VARCHAR(6) NOT NULL,
    [role_id] TINYINT NOT NULL,
    [login_account] VARCHAR(50) NOT NULL,
    [password_hash] VARCHAR(255) NOT NULL,
    [account_status] VARCHAR(20) NOT NULL
        CONSTRAINT [df_user_accounts_account_status] DEFAULT ('ACTIVE'),
    [last_login_at] DATETIME2(0) NULL,
    [password_changed_at] DATETIME2(0) NULL,
    [created_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_user_accounts_created_at] DEFAULT (SYSDATETIME()),
    [updated_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_user_accounts_updated_at] DEFAULT (SYSDATETIME()),
    CONSTRAINT [pk_user_accounts]
        PRIMARY KEY CLUSTERED ([user_id] ASC),
    CONSTRAINT [uq_user_accounts_employee_id]
        UNIQUE NONCLUSTERED ([employee_id] ASC),
    CONSTRAINT [uq_user_accounts_login_account]
        UNIQUE NONCLUSTERED ([login_account] ASC),
    CONSTRAINT [ck_user_accounts_account_status]
        CHECK ([account_status] IN ('ACTIVE', 'LOCKED', 'DISABLED')),
    CONSTRAINT [fk_user_accounts_employee]
        FOREIGN KEY ([employee_id])
        REFERENCES [dbo].[employees] ([employee_id]),
    CONSTRAINT [fk_user_accounts_role]
        FOREIGN KEY ([role_id])
        REFERENCES [dbo].[roles] ([role_id])
);
GO

CREATE INDEX [ix_user_accounts_role_status]
ON [dbo].[user_accounts] ([role_id], [account_status]);
GO