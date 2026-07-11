-- File: 170_add_sales_extended_properties_v3.sql
-- Version: v3
-- Module: deployment/sales
-- Purpose: Add or update v3 MS_Description metadata for formal shared customer and sales schema objects.
-- Database: CarERP
-- Dependencies: shared employee/customer tables, sales dictionary tables, sales workflow tables
-- Execution order: 170
-- 中文整合來源說明：集中補齊正式 sales v3 表與重要欄位的中文描述，供 ER 圖與管理工具使用。

USE [CarERP];
GO

/*
  業務模組 v3 中文資料字典。
  以 MS_Description 寫入表與重要欄位註解，供 SSMS、DBeaver 與 ER 圖工具顯示。
  本檔可重複執行：已存在則更新，不存在則新增。
*/

CREATE OR ALTER PROCEDURE [dbo].[usp_set_sales_v3_description]
    @table_name SYSNAME,
    @column_name SYSNAME = NULL,
    @description NVARCHAR(4000)
AS
BEGIN
    SET NOCOUNT ON;
    IF @column_name IS NULL
    BEGIN
        IF EXISTS (
            SELECT 1 FROM sys.extended_properties ep
            JOIN sys.tables t ON t.object_id = ep.major_id
            WHERE ep.name=N'MS_Description' AND t.name=@table_name AND ep.minor_id=0
        )
            EXEC sys.sp_updateextendedproperty @name=N'MS_Description', @value=@description,
                @level0type=N'SCHEMA', @level0name=N'dbo', @level1type=N'TABLE', @level1name=@table_name;
        ELSE
            EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=@description,
                @level0type=N'SCHEMA', @level0name=N'dbo', @level1type=N'TABLE', @level1name=@table_name;
    END
    ELSE
    BEGIN
        IF EXISTS (
            SELECT 1 FROM sys.extended_properties ep
            JOIN sys.tables t ON t.object_id = ep.major_id
            JOIN sys.columns c ON c.object_id=t.object_id AND c.column_id=ep.minor_id
            WHERE ep.name=N'MS_Description' AND t.name=@table_name AND c.name=@column_name
        )
            EXEC sys.sp_updateextendedproperty @name=N'MS_Description', @value=@description,
                @level0type=N'SCHEMA', @level0name=N'dbo', @level1type=N'TABLE', @level1name=@table_name,
                @level2type=N'COLUMN', @level2name=@column_name;
        ELSE
            EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=@description,
                @level0type=N'SCHEMA', @level0name=N'dbo', @level1type=N'TABLE', @level1name=@table_name,
                @level2type=N'COLUMN', @level2name=@column_name;
    END
END;
GO

EXEC dbo.usp_set_sales_v3_description N'employee_positions', NULL, N'員工職務字典；以數字 ID 作技術鍵，以 position_code 作穩定業務代碼。';
EXEC dbo.usp_set_sales_v3_description N'employees', NULL, N'跨模組共用員工主檔；保留任職狀態與歷史關聯，不保存登入密碼。';
EXEC dbo.usp_set_sales_v3_description N'salespersons', NULL, N'業務人員資格與分配設定；一名員工最多對應一筆業務資料。';
EXEC dbo.usp_set_sales_v3_description N'customer_sources', NULL, N'客戶來源字典，例如官方網站、LINE、門市來客與活動。';
EXEC dbo.usp_set_sales_v3_description N'customer_statuses', NULL, N'客戶主檔狀態字典，使用 customer_status_code 對接前端與 API。';
EXEC dbo.usp_set_sales_v3_description N'customers', NULL, N'跨模組共用客戶主檔；目前負責業務不存於本表，應由 customer_assignments 判定。';
EXEC dbo.usp_set_sales_v3_description N'sales_stages', NULL, N'銷售漏斗階段字典。';
EXEC dbo.usp_set_sales_v3_description N'opportunity_statuses', NULL, N'銷售商機狀態字典。';
EXEC dbo.usp_set_sales_v3_description N'activity_types', NULL, N'業務互動活動類型字典。';
EXEC dbo.usp_set_sales_v3_description N'assignment_sources', NULL, N'客戶分配來源字典，記錄人工、系統或負載平衡等來源。';
EXEC dbo.usp_set_sales_v3_description N'lost_reasons', NULL, N'商機流失原因字典。';
EXEC dbo.usp_set_sales_v3_description N'follow_up_priorities', NULL, N'客戶追蹤優先級字典。';
EXEC dbo.usp_set_sales_v3_description N'follow_up_statuses', NULL, N'客戶追蹤任務狀態字典。';
EXEC dbo.usp_set_sales_v3_description N'customer_assignments', NULL, N'客戶分配歷程；is_current=1 的有效資料為目前負責業務唯一權威來源。';
EXEC dbo.usp_set_sales_v3_description N'sales_opportunities', NULL, N'銷售商機與漏斗主檔；訂單以 opportunity_id 回指本表，本表不保存 order_id。';
EXEC dbo.usp_set_sales_v3_description N'sales_activities', NULL, N'客戶與商機的業務互動紀錄。';
EXEC dbo.usp_set_sales_v3_description N'customer_follow_ups', NULL, N'客戶後續追蹤與待辦排程。';

EXEC dbo.usp_set_sales_v3_description N'employees', N'employee_id', N'員工業務編號，例如 EMP001；供其他模組作外鍵。';
EXEC dbo.usp_set_sales_v3_description N'employees', N'employment_status', N'任職狀態；active 表示在職，inactive 表示停用或離職。';
EXEC dbo.usp_set_sales_v3_description N'salespersons', N'salesperson_id', N'業務人員編號，v3 新資料採 S###。';
EXEC dbo.usp_set_sales_v3_description N'salespersons', N'accepting_assignments', N'是否允許系統繼續分配新客戶。';
EXEC dbo.usp_set_sales_v3_description N'customers', N'customer_id', N'客戶編號，v3 新資料採 C###。';
EXEC dbo.usp_set_sales_v3_description N'customers', N'customer_status_code', N'客戶狀態業務代碼。';
EXEC dbo.usp_set_sales_v3_description N'customers', N'source_code', N'客戶來源業務代碼。';
EXEC dbo.usp_set_sales_v3_description N'customer_assignments', N'is_current', N'是否為目前有效分配；同一客戶僅能有一筆有效資料。';
EXEC dbo.usp_set_sales_v3_description N'sales_opportunities', N'stage_code', N'目前銷售漏斗階段代碼。';
EXEC dbo.usp_set_sales_v3_description N'sales_opportunities', N'status_code', N'商機狀態代碼。';
EXEC dbo.usp_set_sales_v3_description N'customer_follow_ups', N'scheduled_at', N'預定追蹤時間。';

DROP PROCEDURE [dbo].[usp_set_sales_v3_description];
GO
