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
-- 瑼??迂嚗?10_create_sales_frontend_views_v2.sql
-- 鞈?摨恬?SQL Server
-- 璅∠?嚗?蝡舐摰孵惜嚗閰?View
--
-- ?券?
--   撠??澈 snake_case 甈?頧??箇??蝡?JSON 雿輻??camelCase 甈?嚗?
--   霈?Spring Boot ?臭誑?湔?亥岷 View ?????雿遣蝡?DTO??
--
-- ??隤芣?嚗?
--   1. View ?芾?鞎祆閰Ｚ?甈???嚗???交?蜓閬神?交?蝔?
--   2. ?啣????啣????蕭頩方???????湛?隞???Service 撅?
--      雿輻 Transaction ??甇??鞈?銵具?
--   3. vw_salesperson_performance ?臬?蝮賣閰Ｙ內靘?甇?? API ?仿?靘?隞賜絞閮?
--      撱箄降??Repository ?亥岷銝剖葆?亥絲閮????撖急香??View??
--
-- ? View嚗?
--   vw_sales_employees_frontend
--   vw_customers_frontend
--   vw_customer_assignments_frontend
--   vw_sales_opportunities_frontend
--   vw_sales_activities_frontend
--   vw_customer_follow_ups_frontend
--   vw_salesperson_performance
-- ============================================================================

-- 璆剖?鈭箏?垢 DTO嚗??salespersons?mployees ?雿?蝔晞?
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

-- 摰Ｘ?垢 DTO嚗撓??customers.json 雿輻??雿?蝔晞?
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

-- 摰Ｘ???垢 DTO嚗alesperson_id 撠?????employeeId??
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

-- ?瑕???垢 DTO嚗alesperson_id 撠?????ownerEmployeeId??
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

-- 瘣餃??垢 DTO嚗?銝鞈?甈?頛詨???詨捆?亙? activityDate嚗ctivityAt??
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

-- 餈質馱???垢 DTO嚗撓?箄?鈭??極雿?桀?雿輻??雿?蝔晞?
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

-- 璆剖?蝮暹?敶蜇蝷箔?嚗迤撘?隞賣?隞嗅遣霅啁 Repository ?亥岷??批??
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
