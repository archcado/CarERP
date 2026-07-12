-- =====================================================================
-- 檔案：930_seed_accounting_dictionaries_v3.sql
-- 版本：Schema v3（帳務、訂單、採購與驗證整合版本）
-- 資料庫：CarERP（SQL Server）
-- 原始依據：原版 Schema、既有銷售資料模型、帳務頁面與 JSON 欄位差異分析
-- 注意：本檔為既有資料模型的整合結果，不是憑空建立
-- =====================================================================

-- File: 930_seed_accounting_dictionaries_v3.sql
-- Version: v3
-- Module: seed/base
-- Purpose: Seed accounting statuses and entry types for CarERP v3.
-- Database: CarERP
-- Dependencies: accounting_statuses, accounting_entry_types
-- Depended by: accounting transaction workflows and reporting views
-- Execution order: 930
-- Production/demo classification: production

MERGE [dbo].[accounting_statuses] AS target
USING (
    VALUES
        ('DRAFT',          'SALES',    N'草稿',     CAST(10 AS SMALLINT)),
        ('PENDING_REVIEW', 'SALES',    N'待覆核',   CAST(20 AS SMALLINT)),
        ('CONFIRMED',      'SALES',    N'已確認',   CAST(30 AS SMALLINT)),
        ('VOIDED',         'SALES',    N'已作廢',   CAST(40 AS SMALLINT)),
        ('DRAFT',          'PURCHASE', N'草稿',     CAST(10 AS SMALLINT)),
        ('PENDING_REVIEW', 'PURCHASE', N'待覆核',   CAST(20 AS SMALLINT)),
        ('CONFIRMED',      'PURCHASE', N'已確認',   CAST(30 AS SMALLINT)),
        ('VOIDED',         'PURCHASE', N'已作廢',   CAST(40 AS SMALLINT))
) AS source ([status_code], [accounting_scope], [status_name], [sort_order])
ON target.[status_code] = source.[status_code]
AND target.[accounting_scope] = source.[accounting_scope]
WHEN MATCHED THEN
    UPDATE SET
        target.[status_name] = source.[status_name],
        target.[sort_order] = source.[sort_order],
        target.[is_active] = 1
WHEN NOT MATCHED THEN
    INSERT ([status_code], [accounting_scope], [status_name], [sort_order], [is_active], [created_at])
    VALUES (source.[status_code], source.[accounting_scope], source.[status_name], source.[sort_order], 1, SYSDATETIME());
GO

MERGE [dbo].[accounting_entry_types] AS target
USING (
    VALUES
        ('SALES_REVENUE',      'SALES',    N'銷售收入確認',     CAST(0 AS SMALLINT),  CAST(1 AS SMALLINT),  CAST(10 AS SMALLINT)),
        ('DEPOSIT_RECOGNITION','SALES',    N'訂金收入認列',     CAST(0 AS SMALLINT),  CAST(1 AS SMALLINT),  CAST(20 AS SMALLINT)),
        ('CASH_RECEIPT',       'SALES',    N'現金收款',         CAST(1 AS SMALLINT),  CAST(0 AS SMALLINT),  CAST(30 AS SMALLINT)),
        ('CASH_REFUND',        'SALES',    N'現金退款',         CAST(-1 AS SMALLINT), CAST(0 AS SMALLINT),  CAST(40 AS SMALLINT)),
        ('PAYMENT',            'PURCHASE', N'付款支出',         CAST(-1 AS SMALLINT), CAST(0 AS SMALLINT),  CAST(10 AS SMALLINT)),
        ('PAYMENT_REVERSAL',   'PURCHASE', N'付款沖回',         CAST(1 AS SMALLINT),  CAST(0 AS SMALLINT),  CAST(20 AS SMALLINT))
) AS source ([entry_type_code], [applies_to], [entry_type_name], [cash_effect], [revenue_effect], [sort_order])
ON target.[entry_type_code] = source.[entry_type_code]
AND target.[applies_to] = source.[applies_to]
WHEN MATCHED THEN
    UPDATE SET
        target.[entry_type_name] = source.[entry_type_name],
        target.[cash_effect] = source.[cash_effect],
        target.[revenue_effect] = source.[revenue_effect],
        target.[sort_order] = source.[sort_order],
        target.[is_active] = 1
WHEN NOT MATCHED THEN
    INSERT ([entry_type_code], [applies_to], [entry_type_name], [cash_effect], [revenue_effect], [sort_order], [is_active], [created_at])
    VALUES (source.[entry_type_code], source.[applies_to], source.[entry_type_name], source.[cash_effect], source.[revenue_effect], source.[sort_order], 1, SYSDATETIME());
GO