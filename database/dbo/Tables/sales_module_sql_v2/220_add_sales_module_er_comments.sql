/*
========================================================================
LEGACY SQL — 已停用，禁止用於正式部署

本檔為舊版 Schema（Sales Schema v2），僅供歷史比對與資料遷移分析。
正式資料庫請使用：

database/deployment/000_deploy_schema_v3.sql

禁止單獨執行本檔，避免與 Schema v3 建立同名資料表。
========================================================================
*/

-- File: 220_add_sales_module_er_comments.sql
-- SQL Server
-- Purpose:
--   Add/update Chinese MS_Description metadata for the complete sales module.
--   This script does not rebuild or alter table structures.
--   It is safe to run repeatedly.

USE [CarERP_SALES_TEST_03];
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;
SET QUOTED_IDENTIFIER ON;
GO

BEGIN TRANSACTION;

DECLARE @object_descriptions TABLE (
    [object_type] VARCHAR(10) NOT NULL,
    [object_name] SYSNAME NOT NULL,
    [column_name] SYSNAME NULL,
    [description] NVARCHAR(4000) NOT NULL
);

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
('TABLE', N'customer_sources', NULL, N'客戶來源字典表，保存客戶從網站、LINE、Facebook、門市等管道進入系統的來源代碼。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
    ('TABLE', N'customer_sources', N'source_code', N'客戶來源代碼，例如 website、line、facebook，供前端與 API 使用。'),
    ('TABLE', N'customer_sources', N'source_name', N'客戶來源中文名稱。'),
    ('TABLE', N'customer_sources', N'description', N'客戶來源的補充說明。'),
    ('TABLE', N'customer_sources', N'sort_order', N'前端下拉選單與報表顯示排序。'),
    ('TABLE', N'customer_sources', N'is_active', N'是否啟用此來源；1 為啟用，0 為停用。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
('TABLE', N'customer_statuses', NULL, N'客戶狀態字典表，描述客戶主檔目前的經營狀態。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
    ('TABLE', N'customer_statuses', N'customer_status_code', N'客戶狀態代碼，例如 active、won、lost、dormant、inactive。'),
    ('TABLE', N'customer_statuses', N'customer_status_name', N'客戶狀態中文名稱。'),
    ('TABLE', N'customer_statuses', N'description', N'客戶狀態的補充說明。'),
    ('TABLE', N'customer_statuses', N'sort_order', N'狀態顯示排序。'),
    ('TABLE', N'customer_statuses', N'is_active', N'是否啟用此客戶狀態。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
('TABLE', N'employees', NULL, N'員工主檔，保存全公司員工共同資料；業務專屬設定另存於 salespersons。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
    ('TABLE', N'employees', N'employee_seq', N'員工內部流水號，用於產生 employee_id。'),
    ('TABLE', N'employees', N'employee_id', N'員工編號，計算欄位，格式如 EMP001。'),
    ('TABLE', N'employees', N'employee_name', N'員工姓名。'),
    ('TABLE', N'employees', N'national_id', N'員工身分證字號；有值時不得重複。'),
    ('TABLE', N'employees', N'employee_phone', N'員工聯絡電話。'),
    ('TABLE', N'employees', N'employee_email', N'員工電子郵件；有值時不得重複。'),
    ('TABLE', N'employees', N'position_id', N'員工職位 ID，對應 employee_positions.position_id。'),
    ('TABLE', N'employees', N'employment_status', N'任職狀態；active 為在職，inactive 為停用或離職。'),
    ('TABLE', N'employees', N'hire_date', N'到職日期。'),
    ('TABLE', N'employees', N'birth_date', N'出生日期。'),
    ('TABLE', N'employees', N'avatar_url', N'員工頭像圖片路徑或網址。'),
    ('TABLE', N'employees', N'terminated_at', N'停用或離職時間。'),
    ('TABLE', N'employees', N'note', N'員工相關備註。'),
    ('TABLE', N'employees', N'created_at', N'資料建立時間。'),
    ('TABLE', N'employees', N'updated_at', N'最後更新時間；更新時需由後端主動寫入。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
('TABLE', N'salespersons', NULL, N'業務人員延伸資料表，保存業務資格、派案狀態與商機負載設定。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
    ('TABLE', N'salespersons', N'salesperson_seq', N'業務人員內部流水號，用於產生 salesperson_id。'),
    ('TABLE', N'salespersons', N'salesperson_id', N'業務人員編號，計算欄位，格式如 S001，供前端 employeeId 使用。'),
    ('TABLE', N'salespersons', N'employee_id', N'對應 employees.employee_id 的員工主檔編號。'),
    ('TABLE', N'salespersons', N'max_active_opportunities', N'允許同時負責的最大進行中商機數；NULL 表示未設定上限。'),
    ('TABLE', N'salespersons', N'accepting_assignments', N'是否接受新的客戶分配；1 為接受，0 為暫停。'),
    ('TABLE', N'salespersons', N'note', N'業務人員相關管理備註。'),
    ('TABLE', N'salespersons', N'created_at', N'資料建立時間。'),
    ('TABLE', N'salespersons', N'updated_at', N'最後更新時間。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
('TABLE', N'customers', NULL, N'客戶主檔，保存基本資料、來源、狀態、預算與偏好車型。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
    ('TABLE', N'customers', N'customer_seq', N'客戶內部流水號，用於產生 customer_id。'),
    ('TABLE', N'customers', N'customer_id', N'客戶編號，計算欄位，格式如 C001。'),
    ('TABLE', N'customers', N'customer_name', N'客戶姓名。'),
    ('TABLE', N'customers', N'customer_phone', N'客戶主要聯絡電話，不得重複。'),
    ('TABLE', N'customers', N'customer_email', N'客戶電子郵件。'),
    ('TABLE', N'customers', N'customer_status_code', N'客戶主檔狀態代碼，對應 customer_statuses。'),
    ('TABLE', N'customers', N'source_code', N'客戶來源代碼，對應 customer_sources。'),
    ('TABLE', N'customers', N'budget_min', N'客戶預算下限。'),
    ('TABLE', N'customers', N'budget_max', N'客戶預算上限。'),
    ('TABLE', N'customers', N'preferred_brand', N'客戶偏好汽車品牌。'),
    ('TABLE', N'customers', N'preferred_model', N'客戶偏好車型。'),
    ('TABLE', N'customers', N'note', N'客戶相關備註。'),
    ('TABLE', N'customers', N'created_at', N'客戶資料建立時間。'),
    ('TABLE', N'customers', N'updated_at', N'客戶資料最後更新時間。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
('TABLE', N'sales_stages', NULL, N'銷售漏斗階段字典表，定義從客戶分配到交易完成的六個階段。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
    ('TABLE', N'sales_stages', N'stage_code', N'銷售階段代碼，例如 assignedCustomer、quotationSent。'),
    ('TABLE', N'sales_stages', N'stage_name', N'銷售階段中文名稱。'),
    ('TABLE', N'sales_stages', N'sort_order', N'漏斗階段順序。'),
    ('TABLE', N'sales_stages', N'is_active', N'是否啟用此銷售階段。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
('TABLE', N'opportunity_statuses', NULL, N'銷售商機狀態字典表，描述商機為進行中、成交、流失或取消。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
    ('TABLE', N'opportunity_statuses', N'status_code', N'商機狀態代碼，例如 open、won、lost、cancelled。'),
    ('TABLE', N'opportunity_statuses', N'status_name', N'商機狀態中文名稱。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
('TABLE', N'activity_types', NULL, N'業務活動類型字典表，供銷售活動與追蹤工作共用。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
    ('TABLE', N'activity_types', N'activity_type_code', N'活動類型代碼，例如 phoneCall、testDrive、quotation。'),
    ('TABLE', N'activity_types', N'activity_type_name', N'活動類型中文名稱。'),
    ('TABLE', N'activity_types', N'is_active', N'是否啟用此活動類型。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
('TABLE', N'assignment_sources', NULL, N'客戶分配來源字典表，記錄客戶分配由主管、系統或人工調整產生。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
    ('TABLE', N'assignment_sources', N'assignment_source_code', N'分配來源代碼，例如 manager、autoLoadBalance。'),
    ('TABLE', N'assignment_sources', N'assignment_source_name', N'分配來源中文名稱。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
('TABLE', N'lost_reasons', NULL, N'商機流失原因字典表，供漏斗與流失分析使用。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
    ('TABLE', N'lost_reasons', N'lost_reason_code', N'商機流失原因代碼。'),
    ('TABLE', N'lost_reasons', N'lost_reason_name', N'商機流失原因中文名稱。'),
    ('TABLE', N'lost_reasons', N'is_active', N'是否啟用此流失原因。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
('TABLE', N'follow_up_statuses', NULL, N'客戶追蹤工作狀態字典表。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
    ('TABLE', N'follow_up_statuses', N'follow_up_status_code', N'追蹤狀態代碼，例如 scheduled、completed、cancelled。'),
    ('TABLE', N'follow_up_statuses', N'follow_up_status_name', N'追蹤狀態中文名稱。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
('TABLE', N'follow_up_priorities', NULL, N'客戶追蹤工作優先度字典表。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
    ('TABLE', N'follow_up_priorities', N'priority_code', N'優先度代碼，例如 normal、high、urgent。'),
    ('TABLE', N'follow_up_priorities', N'priority_name', N'優先度中文名稱。'),
    ('TABLE', N'follow_up_priorities', N'sort_order', N'優先度排序。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
('TABLE', N'customer_assignments', NULL, N'客戶分配歷史表，保存首次分配、重新分配、分配來源與目前負責業務。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
    ('TABLE', N'customer_assignments', N'assignment_seq', N'分配紀錄內部流水號，用於產生 assignment_id。'),
    ('TABLE', N'customer_assignments', N'assignment_id', N'客戶分配紀錄編號，格式如 A001。'),
    ('TABLE', N'customer_assignments', N'customer_id', N'被分配的客戶編號。'),
    ('TABLE', N'customer_assignments', N'salesperson_id', N'目前或歷史負責的業務人員編號。'),
    ('TABLE', N'customer_assignments', N'assignment_source_code', N'分配來源代碼。'),
    ('TABLE', N'customer_assignments', N'assigned_at', N'分配生效時間。'),
    ('TABLE', N'customer_assignments', N'unassigned_at', N'解除分配時間；目前有效分配為 NULL。'),
    ('TABLE', N'customer_assignments', N'is_current', N'是否為目前有效分配；同一客戶只能有一筆為 1。'),
    ('TABLE', N'customer_assignments', N'note', N'分配或交接相關備註。'),
    ('TABLE', N'customer_assignments', N'created_at', N'分配紀錄建立時間。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
('TABLE', N'sales_opportunities', NULL, N'銷售商機主表，保存客戶購車機會、漏斗階段、狀態、金額與結案資訊。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
    ('TABLE', N'sales_opportunities', N'opportunity_seq', N'商機內部流水號，用於產生 opportunity_id。'),
    ('TABLE', N'sales_opportunities', N'opportunity_id', N'銷售商機編號，格式如 OPP001。'),
    ('TABLE', N'sales_opportunities', N'customer_id', N'此商機所屬客戶編號。'),
    ('TABLE', N'sales_opportunities', N'salesperson_id', N'此商機負責業務人員編號。'),
    ('TABLE', N'sales_opportunities', N'stage_code', N'目前銷售漏斗階段代碼。'),
    ('TABLE', N'sales_opportunities', N'status_code', N'商機狀態代碼，例如 open、won、lost、cancelled。'),
    ('TABLE', N'sales_opportunities', N'expected_amount', N'商機預估金額。'),
    ('TABLE', N'sales_opportunities', N'quoted_amount', N'目前報價金額。'),
    ('TABLE', N'sales_opportunities', N'probability', N'預估成交機率，範圍 0 至 100。'),
    ('TABLE', N'sales_opportunities', N'expected_close_date', N'預計成交或結案日期。'),
    ('TABLE', N'sales_opportunities', N'completed_at', N'商機成交時間。'),
    ('TABLE', N'sales_opportunities', N'lost_at', N'商機流失時間。'),
    ('TABLE', N'sales_opportunities', N'lost_stage_code', N'商機流失時所在的銷售階段。'),
    ('TABLE', N'sales_opportunities', N'closed_at', N'商機正式結案時間。'),
    ('TABLE', N'sales_opportunities', N'lost_reason_code', N'商機流失原因代碼。'),
    ('TABLE', N'sales_opportunities', N'note', N'商機相關備註。'),
    ('TABLE', N'sales_opportunities', N'created_at', N'商機建立時間。'),
    ('TABLE', N'sales_opportunities', N'updated_at', N'商機最後更新時間。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
('TABLE', N'sales_activities', NULL, N'銷售活動歷史表，保存已發生的電話、訊息、到店、試乘、報價等互動。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
    ('TABLE', N'sales_activities', N'activity_seq', N'活動內部流水號，用於產生 activity_id。'),
    ('TABLE', N'sales_activities', N'activity_id', N'銷售活動編號，格式如 ACT0001。'),
    ('TABLE', N'sales_activities', N'customer_id', N'活動關聯客戶編號。'),
    ('TABLE', N'sales_activities', N'salesperson_id', N'執行活動的業務人員編號。'),
    ('TABLE', N'sales_activities', N'opportunity_id', N'活動關聯商機編號；無特定商機時可為 NULL。'),
    ('TABLE', N'sales_activities', N'activity_type_code', N'活動類型代碼。'),
    ('TABLE', N'sales_activities', N'activity_at', N'活動實際發生時間。'),
    ('TABLE', N'sales_activities', N'summary', N'活動摘要。'),
    ('TABLE', N'sales_activities', N'result', N'活動結果。'),
    ('TABLE', N'sales_activities', N'note', N'活動補充備註。'),
    ('TABLE', N'sales_activities', N'created_at', N'活動紀錄建立時間。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
('TABLE', N'customer_follow_ups', NULL, N'客戶追蹤工作表，保存未來排程、優先度、完成或取消結果。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
    ('TABLE', N'customer_follow_ups', N'follow_up_seq', N'追蹤工作內部流水號，用於產生 follow_up_id。'),
    ('TABLE', N'customer_follow_ups', N'follow_up_id', N'追蹤工作編號，格式如 FU001。'),
    ('TABLE', N'customer_follow_ups', N'customer_id', N'追蹤對象客戶編號。'),
    ('TABLE', N'customer_follow_ups', N'salesperson_id', N'負責追蹤的業務人員編號。'),
    ('TABLE', N'customer_follow_ups', N'opportunity_id', N'追蹤工作關聯商機編號。'),
    ('TABLE', N'customer_follow_ups', N'follow_up_type_code', N'追蹤類型代碼。'),
    ('TABLE', N'customer_follow_ups', N'scheduled_at', N'預定執行時間。'),
    ('TABLE', N'customer_follow_ups', N'priority_code', N'追蹤工作優先度。'),
    ('TABLE', N'customer_follow_ups', N'status_code', N'追蹤工作狀態。'),
    ('TABLE', N'customer_follow_ups', N'purpose', N'追蹤目的。'),
    ('TABLE', N'customer_follow_ups', N'result', N'追蹤結果。'),
    ('TABLE', N'customer_follow_ups', N'completion_summary', N'完成後的摘要。'),
    ('TABLE', N'customer_follow_ups', N'completed_at', N'完成時間。'),
    ('TABLE', N'customer_follow_ups', N'cancelled_at', N'取消時間。'),
    ('TABLE', N'customer_follow_ups', N'note', N'追蹤工作備註。'),
    ('TABLE', N'customer_follow_ups', N'created_at', N'追蹤工作建立時間。'),
    ('TABLE', N'customer_follow_ups', N'updated_at', N'追蹤工作最後更新時間。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
('TABLE', N'orders', NULL, N'銷售訂單主表，保存正式成交金額、車輛、客戶、業務與訂單狀態。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
    ('TABLE', N'orders', N'order_seq', N'訂單內部流水號，用於產生 order_id。'),
    ('TABLE', N'orders', N'order_id', N'訂單編號，格式如 ORD001。'),
    ('TABLE', N'orders', N'customer_id', N'訂單客戶編號。'),
    ('TABLE', N'orders', N'vehicle_id', N'成交車輛編號。'),
    ('TABLE', N'orders', N'salesperson_id', N'承辦業務人員編號。'),
    ('TABLE', N'orders', N'opportunity_id', N'訂單來源商機編號。'),
    ('TABLE', N'orders', N'total_amount', N'正式成交總金額。'),
    ('TABLE', N'orders', N'deposit_amount', N'已收訂金金額。'),
    ('TABLE', N'orders', N'payment_method', N'付款方式。'),
    ('TABLE', N'orders', N'order_status', N'訂單狀態，例如 PENDING、PROCESSING、COMPLETED、CANCELLED。'),
    ('TABLE', N'orders', N'delivery_date', N'預定或實際交車日期。'),
    ('TABLE', N'orders', N'completed_at', N'訂單完成時間。'),
    ('TABLE', N'orders', N'cancelled_at', N'訂單取消時間。'),
    ('TABLE', N'orders', N'note', N'訂單相關備註。'),
    ('TABLE', N'orders', N'created_at', N'訂單建立時間。'),
    ('TABLE', N'orders', N'updated_at', N'訂單最後更新時間。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
('VIEW', N'vw_sales_employees_frontend', NULL, N'業務人員前端相容 View，整合員工與業務專屬設定。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
('VIEW', N'vw_customers_frontend', NULL, N'客戶前端相容 View，輸出目前 JSON 與 JavaScript 使用的 camelCase 欄位。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
('VIEW', N'vw_customer_assignments_frontend', NULL, N'客戶分配前端相容 View，輸出分配紀錄與 employeeId。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
('VIEW', N'vw_sales_opportunities_frontend', NULL, N'銷售商機前端相容 View，輸出漏斗與商機欄位。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
('VIEW', N'vw_sales_activities_frontend', NULL, N'銷售活動前端相容 View，保留舊版欄位別名。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
('VIEW', N'vw_customer_follow_ups_frontend', NULL, N'客戶追蹤前端相容 View，輸出行事曆與工作台欄位。');

INSERT INTO @object_descriptions ([object_type], [object_name], [column_name], [description]) VALUES
('VIEW', N'vw_salesperson_performance', NULL, N'業務績效彙總 View，統計名下客戶、成交商機與訂單金額。');


DECLARE
    @object_type VARCHAR(10),
    @object_name SYSNAME,
    @column_name SYSNAME,
    @description NVARCHAR(4000),
    @object_id INT;

DECLARE description_cursor CURSOR LOCAL FAST_FORWARD FOR
SELECT [object_type], [object_name], [column_name], [description]
FROM @object_descriptions
ORDER BY
    CASE WHEN [column_name] IS NULL THEN 0 ELSE 1 END,
    [object_type],
    [object_name],
    [column_name];

OPEN description_cursor;

FETCH NEXT FROM description_cursor
INTO @object_type, @object_name, @column_name, @description;

WHILE @@FETCH_STATUS = 0
BEGIN
    SET @object_id =
        OBJECT_ID(
            QUOTENAME(N'dbo') + N'.' + QUOTENAME(@object_name),
            CASE WHEN @object_type = 'TABLE' THEN N'U' ELSE N'V' END
        );

    IF @object_id IS NULL
    BEGIN
        PRINT N'略過不存在的物件：dbo.' + @object_name;
    END
    ELSE IF @column_name IS NULL
    BEGIN
        IF EXISTS (
            SELECT 1
            FROM sys.extended_properties
            WHERE [class] = 1
              AND [major_id] = @object_id
              AND [minor_id] = 0
              AND [name] = N'MS_Description'
        )
        BEGIN
            EXEC sys.sp_updateextendedproperty
                @name = N'MS_Description',
                @value = @description,
                @level0type = N'SCHEMA',
                @level0name = N'dbo',
                @level1type = @object_type,
                @level1name = @object_name;
        END
        ELSE
        BEGIN
            EXEC sys.sp_addextendedproperty
                @name = N'MS_Description',
                @value = @description,
                @level0type = N'SCHEMA',
                @level0name = N'dbo',
                @level1type = @object_type,
                @level1name = @object_name;
        END
    END
    ELSE IF COL_LENGTH(N'dbo.' + @object_name, @column_name) IS NULL
    BEGIN
        PRINT N'略過不存在的欄位：dbo.' + @object_name + N'.' + @column_name;
    END
    ELSE
    BEGIN
        IF EXISTS (
            SELECT 1
            FROM sys.extended_properties ep
            INNER JOIN sys.columns c
                ON c.[object_id] = ep.[major_id]
               AND c.[column_id] = ep.[minor_id]
            WHERE ep.[class] = 1
              AND ep.[major_id] = @object_id
              AND ep.[name] = N'MS_Description'
              AND c.[name] = @column_name
        )
        BEGIN
            EXEC sys.sp_updateextendedproperty
                @name = N'MS_Description',
                @value = @description,
                @level0type = N'SCHEMA',
                @level0name = N'dbo',
                @level1type = @object_type,
                @level1name = @object_name,
                @level2type = N'COLUMN',
                @level2name = @column_name;
        END
        ELSE
        BEGIN
            EXEC sys.sp_addextendedproperty
                @name = N'MS_Description',
                @value = @description,
                @level0type = N'SCHEMA',
                @level0name = N'dbo',
                @level1type = @object_type,
                @level1name = @object_name,
                @level2type = N'COLUMN',
                @level2name = @column_name;
        END
    END;

    FETCH NEXT FROM description_cursor
    INTO @object_type, @object_name, @column_name, @description;
END;

CLOSE description_cursor;
DEALLOCATE description_cursor;

COMMIT TRANSACTION;
GO

SELECT
    o.[name] AS [object_name],
    c.[name] AS [column_name],
    CAST(ep.[value] AS NVARCHAR(4000)) AS [chinese_description]
FROM sys.objects o
INNER JOIN sys.columns c
    ON c.[object_id] = o.[object_id]
LEFT JOIN sys.extended_properties ep
    ON ep.[class] = 1
   AND ep.[major_id] = c.[object_id]
   AND ep.[minor_id] = c.[column_id]
   AND ep.[name] = N'MS_Description'
WHERE o.[schema_id] = SCHEMA_ID(N'dbo')
  AND o.[type] = N'U'
  AND o.[name] IN (
      N'customer_sources',
      N'customer_statuses',
      N'employees',
      N'salespersons',
      N'customers',
      N'sales_stages',
      N'opportunity_statuses',
      N'activity_types',
      N'assignment_sources',
      N'lost_reasons',
      N'follow_up_statuses',
      N'follow_up_priorities',
      N'customer_assignments',
      N'sales_opportunities',
      N'sales_activities',
      N'customer_follow_ups',
      N'orders'
  )
ORDER BY o.[name], c.[column_id];
GO
