-- =====================================================================
-- 檔案：150_create_sales_views_v3.sql
-- 版本：Schema v3（V6 對齊版本）
-- 資料庫：CarERP（SQL Server）
-- 原始依據：智富車庫 ERP 原版 Schema + V6 正式資料模型
-- 整合原則：與 000_rebuild_carerp_schema_v6.sql 的 View 定義一致
-- 注意：vw_salesperson_performance 依賴 vw_sales_accounting_summary_v3，
--       因此必須先建立 accounting/150_create_accounting_views_v3.sql
-- =====================================================================

-- ============================================================================
-- 檔案名稱：150_create_sales_views_v3.sql
-- 資料庫：SQL Server
-- 模組：前端相容層／查詢 View
--
-- 用途：
--   將資料庫 snake_case 欄位轉換為目前前端 JSON 使用的 camelCase 欄位，
--   讓 Spring Boot 可以直接查詢 View 或參考相同欄位建立 DTO。
--
-- 重要說明：
--   1. View 只負責查詢與欄位映射，不直接承擔主要寫入流程。
--   2. 新增、重新分配、完成追蹤與商機狀態變更，仍由 Service 層
--      使用 Transaction 操作正式資料表。
--   3. vw_salesperson_performance 為彙總查詢示例。
--   4. 所有新台幣金額輸出統一為 DECIMAL(12,0)。
--   5. 業務成交金額以帳務認列收入 recognized_revenue 為準。
--
-- 包含 View：
--   vw_sales_employees_frontend
--   vw_customers_frontend
--   vw_customer_assignments_frontend
--   vw_sales_opportunities_frontend
--   vw_sales_activities_frontend
--   vw_customer_follow_ups_frontend
--   vw_salesperson_performance
-- ============================================================================

-- 業務人員前端 DTO：整合 salespersons、employees 與職位名稱。
CREATE OR ALTER VIEW [dbo].[vw_sales_employees_frontend]
AS
SELECT
    s.[salesperson_id]                         AS [employeeId],
    s.[salesperson_id]                         AS [employeeCode],
    e.[employee_name]                          AS [name],
    p.[position_name]                          AS [jobTitle],
    CAST('sales' AS VARCHAR(20))               AS [department],
    e.[employment_status]                      AS [employmentStatus],
    e.[employee_phone]                         AS [phone],
    e.[employee_email]                         AS [email],

    -- 目前 employees 沒有以下正式欄位，先輸出 NULL 維持前端 DTO 相容。
    CAST(NULL AS DATE)                         AS [hireDate],
    CAST(NULL AS DATE)                         AS [birthDate],
    CAST(NULL AS VARCHAR(500))                 AS [avatarUrl],

    e.[note]                                   AS [note],
    CAST(NULL AS DATETIME)                     AS [terminatedAt],
    s.[max_active_opportunities]               AS [maxActiveOpportunities],
    s.[accepting_assignments]                  AS [acceptingAssignments]
FROM [dbo].[salespersons] s
INNER JOIN [dbo].[employees] e
    ON e.[employee_id] = s.[employee_id]
INNER JOIN [dbo].[employee_positions] p
    ON p.[position_id] = e.[position_id];
GO

-- 客戶前端 DTO：依 V6 正式 customers 欄位與字典關聯輸出。
CREATE OR ALTER VIEW [dbo].[vw_customers_frontend]
AS
SELECT
    c.[customer_id]                            AS [customerId],
    c.[customer_name]                          AS [name],
    c.[customer_phone]                         AS [phone],
    c.[customer_email]                         AS [email],
    cs.[source_name]                           AS [customerSource],
    c.[customer_budget_min]                    AS [budgetMin],
    c.[customer_budget_max]                    AS [budgetMax],

    -- V6 目前沒有獨立 preferred_brand 欄位。
    CAST(NULL AS VARCHAR(50))                  AS [preferredBrand],

    c.[customer_preferred_model]               AS [preferredModel],
    cst.[status_name]                          AS [customerStatus],
    c.[customer_created_at]                    AS [createdAt],
    c.[updated_at]                             AS [updatedAt],
    c.[customer_note]                          AS [note]
FROM [dbo].[customers] c
INNER JOIN [dbo].[customer_sources] cs
    ON cs.[source_id] = c.[source_id]
INNER JOIN [dbo].[customer_statuses] cst
    ON cst.[customer_status_id] = c.[customer_status_id];
GO

-- 客戶分配前端 DTO：salesperson_id 對外映射為 employeeId。
CREATE OR ALTER VIEW [dbo].[vw_customer_assignments_frontend]
AS
SELECT
    a.[assignment_id]                          AS [assignmentId],
    a.[salesperson_id]                         AS [employeeId],
    a.[customer_id]                            AS [customerId],
    a.[assigned_at]                            AS [assignedAt],
    a.[is_current]                             AS [isCurrent],
    a.[note]                                   AS [note],
    a.[assignment_source_code]                 AS [assignmentSource],
    a.[unassigned_at]                          AS [unassignedAt]
FROM [dbo].[customer_assignments] a;
GO

-- 銷售商機前端 DTO：salesperson_id 對外映射為 ownerEmployeeId。
CREATE OR ALTER VIEW [dbo].[vw_sales_opportunities_frontend]
AS
SELECT
    o.[opportunity_id]                         AS [opportunityId],
    o.[customer_id]                            AS [customerId],
    o.[salesperson_id]                         AS [ownerEmployeeId],
    o.[stage_code]                             AS [stage],
    o.[status_code]                            AS [status],

    -- 商機預估與報價金額皆繼承 DECIMAL(12,0)。
    o.[expected_amount]                        AS [expectedAmount],
    o.[quoted_amount]                          AS [quotedAmount],

    -- probability 為百分比，不屬於金額。
    o.[probability]                            AS [probability],

    o.[created_at]                             AS [createdAt],
    o.[expected_close_date]                    AS [expectedCloseDate],
    o.[completed_at]                           AS [completedAt],
    o.[lost_at]                                AS [lostAt],
    o.[lost_stage_code]                        AS [lostStage],
    o.[closed_at]                              AS [closedAt],
    o.[lost_reason_code]                       AS [lostReasonCode],
    o.[note]                                   AS [note]
FROM [dbo].[sales_opportunities] o;
GO

-- 活動前端 DTO：同一資料欄位輸出舊版相容別名 activityDate／activityAt。
CREATE OR ALTER VIEW [dbo].[vw_sales_activities_frontend]
AS
SELECT
    a.[activity_id]                            AS [activityId],
    a.[customer_id]                            AS [customerId],
    a.[salesperson_id]                         AS [employeeId],
    a.[opportunity_id]                         AS [opportunityId],
    a.[activity_type_code]                     AS [activityType],
    a.[summary]                                AS [description],
    a.[activity_at]                            AS [activityDate],
    a.[result]                                 AS [result],
    a.[note]                                   AS [note],
    a.[activity_at]                            AS [activityAt],
    a.[summary]                                AS [summary],

    -- 下次追蹤時間由 customer_follow_ups 管理。
    CAST(NULL AS DATETIME2(0))                 AS [nextFollowUpAt]
FROM [dbo].[sales_activities] a;
GO

-- 追蹤排程前端 DTO：輸出行事曆與工作台目前使用的欄位名稱。
CREATE OR ALTER VIEW [dbo].[vw_customer_follow_ups_frontend]
AS
SELECT
    f.[follow_up_id]                           AS [followUpId],
    f.[customer_id]                            AS [customerId],
    f.[opportunity_id]                         AS [opportunityId],
    f.[salesperson_id]                         AS [employeeId],
    f.[scheduled_at]                           AS [scheduledAt],
    f.[follow_up_type_code]                    AS [followUpType],
    f.[purpose]                                AS [purpose],
    f.[priority_code]                          AS [priority],
    f.[status_code]                            AS [status],
    f.[completed_at]                           AS [completedAt],
    f.[cancelled_at]                           AS [cancelledAt],
    f.[result]                                 AS [result],
    f.[completion_summary]                     AS [completionSummary],
    f.[note]                                   AS [note],
    f.[created_at]                             AS [createdAt],
    f.[updated_at]                             AS [updatedAt]
FROM [dbo].[customer_follow_ups] f;
GO

-- 業務績效彙總示例。
--
-- completed_order_amount 使用帳務認列收入，而不是直接使用訂單合約金額。
-- 原因：
--   orders.total_amount 表示正式合約成交價；
--   recognized_revenue 表示帳務已認列的實際銷售收入。
CREATE OR ALTER VIEW [dbo].[vw_salesperson_performance]
AS
WITH [assignment_summary] AS (
    SELECT
        [salesperson_id],
        COUNT(*) AS [current_customer_count]
    FROM [dbo].[customer_assignments]
    WHERE [is_current] = 1
    GROUP BY [salesperson_id]
),
[opportunity_summary] AS (
    SELECT
        [salesperson_id],
        COUNT(*) AS [won_opportunity_count]
    FROM [dbo].[sales_opportunities]
    WHERE [status_code] = 'won'
    GROUP BY [salesperson_id]
),
[order_summary] AS (
    SELECT
        o.[salesperson_id],
        COUNT(*) AS [completed_order_count],

        -- SQL Server 的 SUM(DECIMAL) 會擴大精度，
        -- 因此明確轉回全系統統一的 DECIMAL(12,0)。
        CAST(
            SUM(
                COALESCE(
                    accounting_summary.[recognized_revenue],
                    0
                )
            )
            AS DECIMAL(12,0)
        ) AS [completed_order_amount]

    FROM [dbo].[orders] o
    LEFT JOIN [dbo].[vw_sales_accounting_summary_v3] accounting_summary
        ON accounting_summary.[order_id] = o.[order_id]
    WHERE o.[order_status] = 'COMPLETED'
    GROUP BY o.[salesperson_id]
)
SELECT
    s.[salesperson_id],
    e.[employee_name],
    COALESCE(
        assignment_row.[current_customer_count],
        0
    ) AS [current_customer_count],
    COALESCE(
        opportunity_row.[won_opportunity_count],
        0
    ) AS [won_opportunity_count],
    COALESCE(
        order_row.[completed_order_count],
        0
    ) AS [completed_order_count],
    CAST(
        COALESCE(
            order_row.[completed_order_amount],
            0
        )
        AS DECIMAL(12,0)
    ) AS [completed_order_amount]
FROM [dbo].[salespersons] s
INNER JOIN [dbo].[employees] e
    ON e.[employee_id] = s.[employee_id]
LEFT JOIN [assignment_summary] assignment_row
    ON assignment_row.[salesperson_id] = s.[salesperson_id]
LEFT JOIN [opportunity_summary] opportunity_row
    ON opportunity_row.[salesperson_id] = s.[salesperson_id]
LEFT JOIN [order_summary] order_row
    ON order_row.[salesperson_id] = s.[salesperson_id];
GO