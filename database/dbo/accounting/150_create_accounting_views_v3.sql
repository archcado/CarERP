-- =====================================================================
-- 檔案：150_create_accounting_views_v3.sql
-- 版本：Schema v3（帳務、訂單、採購與驗證整合版本）
-- 資料庫：CarERP（SQL Server）
-- 原始依據：原版 Schema、既有銷售資料模型、帳務頁面與 JSON 欄位差異分析
-- 注意：本檔為既有資料模型的整合結果，不是憑空建立
-- =====================================================================

-- File: 150_create_accounting_views_v3.sql
-- Version: v3
-- Module: accounting/views
-- Purpose: Define v3 accounting summary and ledger views with aggregate-first joins.
-- Database: CarERP
-- Dependencies: accounting tables, orders, procurements, vehicle_maintenance, customers, vehicles, salespersons, employees
-- Depended by: accounting dashboards, finance exports, reporting queries
-- Execution order: 150
-- Production/demo classification: production

CREATE OR ALTER VIEW [dbo].[vw_sales_accounting_summary_v3]
AS
WITH [entry_summary] AS (
    SELECT
        ase.[accounting_sales_pk],

        CAST(
            SUM(
                CASE
                    WHEN ase.[is_voided] = 0
                        THEN ase.[amount] * aet.[revenue_effect]
                    ELSE 0
                END
            )
            AS DECIMAL(12,0)
        ) AS [recognized_revenue],

        CAST(
            SUM(
                CASE
                    WHEN ase.[is_voided] = 0
                         AND aet.[cash_effect] = 1
                        THEN ase.[amount]
                    ELSE 0
                END
            )
            AS DECIMAL(12,0)
        ) AS [total_cash_receipts],

        CAST(
            SUM(
                CASE
                    WHEN ase.[is_voided] = 0
                         AND aet.[cash_effect] = -1
                        THEN ase.[amount]
                    ELSE 0
                END
            )
            AS DECIMAL(12,0)
        ) AS [total_cash_refunds],

        CAST(
            SUM(
                CASE
                    WHEN ase.[is_voided] = 0
                        THEN ase.[amount] * aet.[cash_effect]
                    ELSE 0
                END
            )
            AS DECIMAL(12,0)
        ) AS [net_cash_received]

    FROM [dbo].[accounting_sales_entries] ase
    INNER JOIN [dbo].[accounting_entry_types] aet
        ON aet.[entry_type_code] = ase.[entry_type_code]
       AND aet.[applies_to] = ase.[entry_scope]
    GROUP BY ase.[accounting_sales_pk]
),
[maintenance_summary] AS (
    SELECT
        vm.[vehicle_id],

        CAST(
            SUM(
                CASE
                    WHEN vm.[maintenance_status] <> 'CANCELLED'
                        THEN vm.[cost]
                    ELSE 0
                END
            )
            AS DECIMAL(12,0)
        ) AS [preparation_cost]

    FROM [dbo].[vehicle_maintenance] vm
    GROUP BY vm.[vehicle_id]
),
[commission_summary] AS (
    SELECT
        sc.[accounting_sales_pk],

        CAST(
            SUM(
                CASE
                    WHEN sc.[is_voided] = 0
                        THEN sc.[commission_amount]
                    ELSE 0
                END
            )
            AS DECIMAL(12,0)
        ) AS [commission_amount]

    FROM [dbo].[sales_commissions] sc
    GROUP BY sc.[accounting_sales_pk]
),
[sales_base] AS (
    SELECT
        acs.[accounting_sales_pk],
        acs.[accounting_sales_id],
        acs.[order_id],
        o.[total_amount] AS [order_total_amount],

        CASE UPPER(LTRIM(RTRIM(o.[payment_method])))
            WHEN 'CASH' THEN 'CASH'
            WHEN 'LOAN' THEN 'LOAN'
            WHEN 'BANK_LOAN' THEN 'LOAN'
            WHEN 'CREDIT' THEN 'CREDIT'
            WHEN 'LEASE' THEN 'CREDIT'
            ELSE UPPER(LTRIM(RTRIM(o.[payment_method])))
        END AS [order_payment_method_code],

        acs.[source_type],
        ast.[status_code] AS [accounting_status],
        acs.[transaction_date],
        o.[customer_id],
        c.[customer_name],
        o.[vehicle_id],
        v.[license_plate] AS [plate],
        v.[brand],
        v.[model_name] AS [model],
        v.[manufacture_year] AS [year],
        v.[color],
        o.[salesperson_id],
        sp_emp.[employee_name] AS [salesperson_name],
        acs.[handled_by_employee_id],
        handled_emp.[employee_name] AS [handled_by_employee_name],
        acs.[reviewed_by_employee_id],
        reviewed_emp.[employee_name] AS [reviewed_by_employee_name],

        COALESCE(es.[recognized_revenue], 0)
            AS [recognized_revenue],

        COALESCE(es.[total_cash_receipts], 0)
            AS [total_cash_receipts],

        COALESCE(es.[total_cash_refunds], 0)
            AS [total_cash_refunds],

        COALESCE(es.[net_cash_received], 0)
            AS [net_cash_received],

        COALESCE(p.[purchase_price], 0)
            AS [acquisition_cost],

        COALESCE(ms.[preparation_cost], 0)
            AS [preparation_cost],

        COALESCE(cs.[commission_amount], 0)
            AS [commission_amount]

    FROM [dbo].[accounting_sales] acs

    INNER JOIN [dbo].[accounting_statuses] ast
        ON ast.[accounting_status_id] = acs.[accounting_status_id]
       AND ast.[accounting_scope] = acs.[accounting_scope]

    INNER JOIN [dbo].[orders] o
        ON o.[order_id] = acs.[order_id]

    INNER JOIN [dbo].[customers] c
        ON c.[customer_id] = o.[customer_id]

    INNER JOIN [dbo].[vehicles] v
        ON v.[vehicle_id] = o.[vehicle_id]

    INNER JOIN [dbo].[salespersons] sp
        ON sp.[salesperson_id] = o.[salesperson_id]

    INNER JOIN [dbo].[employees] sp_emp
        ON sp_emp.[employee_id] = sp.[employee_id]

    INNER JOIN [dbo].[employees] handled_emp
        ON handled_emp.[employee_id] = acs.[handled_by_employee_id]

    LEFT JOIN [dbo].[employees] reviewed_emp
        ON reviewed_emp.[employee_id] = acs.[reviewed_by_employee_id]

    LEFT JOIN [dbo].[procurements] p
        ON p.[vehicle_id] = o.[vehicle_id]

    LEFT JOIN [entry_summary] es
        ON es.[accounting_sales_pk] = acs.[accounting_sales_pk]

    LEFT JOIN [maintenance_summary] ms
        ON ms.[vehicle_id] = o.[vehicle_id]

    LEFT JOIN [commission_summary] cs
        ON cs.[accounting_sales_pk] = acs.[accounting_sales_pk]
)
SELECT
    sb.[accounting_sales_id],
    sb.[order_id],
    sb.[source_type],
    sb.[accounting_status],
    sb.[transaction_date],
    sb.[customer_id],
    sb.[customer_name],
    sb.[vehicle_id],
    sb.[plate],
    sb.[brand],
    sb.[model],
    sb.[year],
    sb.[color],
    sb.[salesperson_id],
    sb.[salesperson_name],
    sb.[handled_by_employee_id],
    sb.[handled_by_employee_name],
    sb.[reviewed_by_employee_id],
    sb.[reviewed_by_employee_name],

    CAST(
        sb.[recognized_revenue]
        AS DECIMAL(12,0)
    ) AS [recognized_revenue],

    CAST(
        sb.[total_cash_receipts]
        AS DECIMAL(12,0)
    ) AS [total_cash_receipts],

    CAST(
        sb.[total_cash_refunds]
        AS DECIMAL(12,0)
    ) AS [total_cash_refunds],

    CAST(
        sb.[net_cash_received]
        AS DECIMAL(12,0)
    ) AS [net_cash_received],

    CAST(
        sb.[acquisition_cost]
        AS DECIMAL(12,0)
    ) AS [acquisition_cost],

    CAST(
        sb.[preparation_cost]
        AS DECIMAL(12,0)
    ) AS [preparation_cost],

    CAST(
        sb.[commission_amount]
        AS DECIMAL(12,0)
    ) AS [commission_amount],

    CAST(
        sb.[recognized_revenue]
        - sb.[acquisition_cost]
        - sb.[preparation_cost]
        AS DECIMAL(12,0)
    ) AS [gross_profit],

    CAST(
        CASE
            WHEN sb.[recognized_revenue] = 0 THEN 0
            ELSE (
                (
                    sb.[recognized_revenue]
                    - sb.[acquisition_cost]
                    - sb.[preparation_cost]
                )
                / NULLIF(sb.[recognized_revenue], 0)
            ) * 100
        END
        AS DECIMAL(9,4)
    ) AS [gross_margin_rate],

    CAST(
        sb.[recognized_revenue]
        - sb.[acquisition_cost]
        - sb.[preparation_cost]
        - sb.[commission_amount]
        AS DECIMAL(12,0)
    ) AS [contribution_profit],

    CASE
        WHEN sb.[recognized_revenue] = 0
             AND sb.[total_cash_receipts] = 0
             AND sb.[total_cash_refunds] = 0
            THEN 'NOT_APPLICABLE'

        WHEN sb.[total_cash_receipts] > 0
             AND sb.[net_cash_received] <= 0
             AND sb.[recognized_revenue] = 0
            THEN 'REFUNDED'

        WHEN sb.[net_cash_received] = 0
             AND sb.[recognized_revenue] > 0
            THEN 'UNPAID'

        WHEN sb.[net_cash_received] > 0
             AND sb.[net_cash_received] < sb.[recognized_revenue]
            THEN 'PARTIAL'

        WHEN sb.[net_cash_received] = sb.[recognized_revenue]
             AND sb.[recognized_revenue] > 0
            THEN 'PAID'

        WHEN sb.[net_cash_received] > sb.[recognized_revenue]
            THEN 'OVERPAID'

        ELSE 'NOT_APPLICABLE'
    END AS [payment_status],

    CAST(
        sb.[order_total_amount]
        AS DECIMAL(12,0)
    ) AS [order_total_amount],

    sb.[order_payment_method_code] AS [order_payment_method_code]

FROM [sales_base] sb;
GO

CREATE OR ALTER VIEW [dbo].[vw_sales_accounting_ledger_v3]
AS
WITH [ledger_rows] AS (
    SELECT
        acs.[accounting_sales_pk],
        acs.[accounting_sales_id],
        acs.[order_id],
        ase.[sales_entry_id],
        ase.[entry_date],
        ase.[entry_type_code],
        aet.[entry_type_name],
        ase.[amount],
        ase.[payment_method_code],
        ase.[reference_no],
        ase.[is_voided],
        ase.[voided_by_user_id],
        ase.[voided_at],
        ase.[void_reason],
        ase.[created_by_user_id],
        ase.[created_at],

        CAST(
            CASE
                WHEN ase.[is_voided] = 1 THEN 0
                ELSE ase.[amount] * aet.[cash_effect]
            END
            AS DECIMAL(12,0)
        ) AS [cash_delta],

        CAST(
            CASE
                WHEN ase.[is_voided] = 1 THEN 0
                ELSE ase.[amount] * aet.[revenue_effect]
            END
            AS DECIMAL(12,0)
        ) AS [revenue_delta]

    FROM [dbo].[accounting_sales_entries] ase

    INNER JOIN [dbo].[accounting_sales] acs
        ON acs.[accounting_sales_pk] = ase.[accounting_sales_pk]

    INNER JOIN [dbo].[accounting_entry_types] aet
        ON aet.[entry_type_code] = ase.[entry_type_code]
       AND aet.[applies_to] = ase.[entry_scope]
)
SELECT
    lr.[accounting_sales_id],
    lr.[order_id],
    lr.[sales_entry_id],
    lr.[entry_date],
    lr.[entry_type_code],
    lr.[entry_type_name],

    CAST(
        lr.[amount]
        AS DECIMAL(12,0)
    ) AS [amount],

    lr.[payment_method_code],
    lr.[reference_no],
    lr.[is_voided],
    lr.[voided_by_user_id],
    lr.[voided_at],
    lr.[void_reason],
    lr.[created_by_user_id],
    lr.[created_at],
    lr.[cash_delta],
    lr.[revenue_delta],

    CAST(
        SUM(lr.[cash_delta]) OVER (
            PARTITION BY lr.[accounting_sales_pk]
            ORDER BY lr.[entry_date], lr.[sales_entry_id]
            ROWS UNBOUNDED PRECEDING
        )
        AS DECIMAL(12,0)
    ) AS [running_net_cash_received],

    CAST(
        SUM(lr.[revenue_delta]) OVER (
            PARTITION BY lr.[accounting_sales_pk]
            ORDER BY lr.[entry_date], lr.[sales_entry_id]
            ROWS UNBOUNDED PRECEDING
        )
        AS DECIMAL(12,0)
    ) AS [running_recognized_revenue]

FROM [ledger_rows] lr;
GO

CREATE OR ALTER VIEW [dbo].[vw_purchase_accounting_summary_v3]
AS
WITH [entry_summary] AS (
    SELECT
        ape.[accounting_purchase_pk],

        CAST(
            SUM(
                CASE
                    WHEN ape.[is_voided] = 0
                         AND aet.[cash_effect] = -1
                        THEN ape.[amount]
                    ELSE 0
                END
            )
            AS DECIMAL(12,0)
        ) AS [total_payments],

        CAST(
            SUM(
                CASE
                    WHEN ape.[is_voided] = 0
                         AND aet.[cash_effect] = 1
                        THEN ape.[amount]
                    ELSE 0
                END
            )
            AS DECIMAL(12,0)
        ) AS [total_payment_reversals],

        CAST(
            SUM(
                CASE
                    WHEN ape.[is_voided] = 0
                        THEN ape.[amount] * (-1 * aet.[cash_effect])
                    ELSE 0
                END
            )
            AS DECIMAL(12,0)
        ) AS [net_cash_paid]

    FROM [dbo].[accounting_purchase_entries] ape

    INNER JOIN [dbo].[accounting_entry_types] aet
        ON aet.[entry_type_code] = ape.[entry_type_code]
       AND aet.[applies_to] = ape.[entry_scope]

    GROUP BY ape.[accounting_purchase_pk]
),
[purchase_base] AS (
    SELECT
        acp.[accounting_purchase_pk],
        acp.[accounting_purchase_id],
        acp.[source_type],
        ast.[status_code] AS [accounting_status],
        acp.[transaction_date],
        acp.[procurement_id],
        acp.[maintenance_id],
        COALESCE(p.[vehicle_id], vm.[vehicle_id]) AS [vehicle_id],
        v.[license_plate] AS [plate],
        v.[brand],
        v.[model_name] AS [model],
        v.[manufacture_year] AS [year],
        v.[color],
        acp.[handled_by_employee_id],
        handled_emp.[employee_name] AS [handled_by_employee_name],
        acp.[reviewed_by_employee_id],
        reviewed_emp.[employee_name] AS [reviewed_by_employee_name],
        acp.[billing_date],
        acp.[due_date],

        CASE
            WHEN acp.[source_type] = 'PROCUREMENT'
                THEN COALESCE(p.[purchase_price], 0)
            WHEN acp.[source_type] = 'MAINTENANCE'
                THEN COALESCE(vm.[cost], 0)
            ELSE 0
        END AS [payable_amount],

        COALESCE(es.[total_payments], 0)
            AS [total_payments],

        COALESCE(es.[total_payment_reversals], 0)
            AS [total_payment_reversals],

        COALESCE(es.[net_cash_paid], 0)
            AS [net_cash_paid]

    FROM [dbo].[accounting_purchases] acp

    INNER JOIN [dbo].[accounting_statuses] ast
        ON ast.[accounting_status_id] = acp.[accounting_status_id]
       AND ast.[accounting_scope] = acp.[accounting_scope]

    INNER JOIN [dbo].[employees] handled_emp
        ON handled_emp.[employee_id] = acp.[handled_by_employee_id]

    LEFT JOIN [dbo].[employees] reviewed_emp
        ON reviewed_emp.[employee_id] = acp.[reviewed_by_employee_id]

    LEFT JOIN [dbo].[procurements] p
        ON p.[procurement_id] = acp.[procurement_id]

    LEFT JOIN [dbo].[vehicle_maintenance] vm
        ON vm.[maintenance_id] = acp.[maintenance_id]

    LEFT JOIN [dbo].[vehicles] v
        ON v.[vehicle_id] = COALESCE(
            p.[vehicle_id],
            vm.[vehicle_id]
        )

    LEFT JOIN [entry_summary] es
        ON es.[accounting_purchase_pk] = acp.[accounting_purchase_pk]
)
SELECT
    pb.[accounting_purchase_id],
    pb.[source_type],
    pb.[accounting_status],
    pb.[transaction_date],
    pb.[procurement_id],
    pb.[maintenance_id],
    pb.[vehicle_id],
    pb.[plate],
    pb.[brand],
    pb.[model],
    pb.[year],
    pb.[color],
    pb.[handled_by_employee_id],
    pb.[handled_by_employee_name],
    pb.[reviewed_by_employee_id],
    pb.[reviewed_by_employee_name],
    pb.[billing_date],
    pb.[due_date],

    CAST(
        pb.[payable_amount]
        AS DECIMAL(12,0)
    ) AS [payable_amount],

    CAST(
        pb.[total_payments]
        AS DECIMAL(12,0)
    ) AS [total_payments],

    CAST(
        pb.[total_payment_reversals]
        AS DECIMAL(12,0)
    ) AS [total_payment_reversals],

    CAST(
        pb.[net_cash_paid]
        AS DECIMAL(12,0)
    ) AS [net_cash_paid],

    CASE
        WHEN pb.[payable_amount] = 0
             AND pb.[total_payments] = 0
             AND pb.[total_payment_reversals] = 0
            THEN 'NOT_APPLICABLE'

        WHEN pb.[total_payments] > 0
             AND pb.[net_cash_paid] <= 0
             AND pb.[payable_amount] = 0
            THEN 'REFUNDED'

        WHEN pb.[net_cash_paid] = 0
             AND pb.[payable_amount] > 0
            THEN 'UNPAID'

        WHEN pb.[net_cash_paid] > 0
             AND pb.[net_cash_paid] < pb.[payable_amount]
            THEN 'PARTIAL'

        WHEN pb.[net_cash_paid] = pb.[payable_amount]
             AND pb.[payable_amount] > 0
            THEN 'PAID'

        WHEN pb.[net_cash_paid] > pb.[payable_amount]
            THEN 'OVERPAID'

        ELSE 'NOT_APPLICABLE'
    END AS [payment_status]

FROM [purchase_base] pb;
GO