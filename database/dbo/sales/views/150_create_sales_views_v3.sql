-- =====================================================================
-- 檔案：150_create_sales_views_v3.sql
-- 版本：Schema v3（正式整合版本）
-- 資料庫：CarERP（SQL Server）
-- 原始依據：智富車庫 ERP 原版 Schema + 既有銷售模組資料模型
-- 整合原則：保留既有業務流程，依 v3 模組路徑與共用資料邊界整理
-- 注意：本檔不是憑空建立；欄位與關聯均由既有 SQL 整合而來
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
--   1. View 只負責查詢與欄位映射，不應直接承擔主要寫入流程。
--   2. 新增、重新分配、完成追蹤與商機狀態變更，仍應由 Service 層
--      使用 Transaction 操作正式資料表。
--   3. vw_salesperson_performance 是彙總查詢示例；正式 API 若需依月份統計，
--      建議在 Repository 查詢中帶入起訖日期，而非寫死於 View。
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
    CAST('sales' AS VARCHAR(20))                AS [department],
    e.[employment_status]                      AS [employmentStatus],
    e.[employee_phone]                         AS [phone],
    e.[employee_email]                         AS [email],
    e.[hire_date]                              AS [hireDate],
    e.[birth_date]                             AS [birthDate],
    e.[avatar_url]                             AS [avatarUrl],
    e.[note]                                   AS [note],
    e.[terminated_at]                          AS [terminatedAt],
    s.[max_active_opportunities]               AS [maxActiveOpportunities],
    s.[accepting_assignments]                  AS [acceptingAssignments]
FROM [dbo].[salespersons] s
INNER JOIN [dbo].[employees] e
    ON e.[employee_id] = s.[employee_id]
INNER JOIN [dbo].[employee_positions] p
    ON p.[position_id] = e.[position_id];
GO

-- 客戶前端 DTO：輸出 customers.json 使用的欄位名稱。
CREATE OR ALTER VIEW [dbo].[vw_customers_frontend]
AS
SELECT
    c.[customer_id]                            AS [customerId],
    c.[customer_name]                          AS [name],
    c.[customer_phone]                         AS [phone],
    c.[customer_email]                         AS [email],
    c.[source_code]                            AS [customerSource],
    c.[budget_min]                             AS [budgetMin],
    c.[budget_max]                             AS [budgetMax],
    c.[preferred_brand]                        AS [preferredBrand],
    c.[preferred_model]                        AS [preferredModel],
    c.[customer_status_code]                   AS [customerStatus],
    c.[created_at]                             AS [createdAt],
    c.[updated_at]                             AS [updatedAt],
    c.[note]                                   AS [note]
FROM [dbo].[customers] c;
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
    o.[expected_amount]                        AS [expectedAmount],
    o.[quoted_amount]                          AS [quotedAmount],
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

-- 業務績效彙總示例：正式月份條件建議由 Repository 查詢參數控制。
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
        [salesperson_id],
        COUNT(*) AS [completed_order_count],
        SUM([total_amount]) AS [completed_order_amount]
    FROM [dbo].[orders]
    WHERE [order_status] = 'COMPLETED'
    GROUP BY [salesperson_id]
)
SELECT
    s.[salesperson_id],
    e.[employee_name],
    COALESCE(a.[current_customer_count], 0) AS [current_customer_count],
    COALESCE(o.[won_opportunity_count], 0) AS [won_opportunity_count],
    COALESCE(ord.[completed_order_count], 0) AS [completed_order_count],
    COALESCE(ord.[completed_order_amount], 0) AS [completed_order_amount]
FROM [dbo].[salespersons] s
INNER JOIN [dbo].[employees] e
    ON e.[employee_id] = s.[employee_id]
LEFT JOIN [assignment_summary] a
    ON a.[salesperson_id] = s.[salesperson_id]
LEFT JOIN [opportunity_summary] o
    ON o.[salesperson_id] = s.[salesperson_id]
LEFT JOIN [order_summary] ord
    ON ord.[salesperson_id] = s.[salesperson_id];
GO
