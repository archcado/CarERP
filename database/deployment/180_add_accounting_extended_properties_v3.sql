-- File: 180_add_accounting_extended_properties_v3.sql
-- Version: v3
-- Module: deployment/accounting
-- Purpose: Add or update v3 MS_Description metadata for formal auth, orders, procurement, and accounting tables.
-- Database: CarERP
-- Dependencies: auth, orders, procurement, and accounting tables already created
-- Execution order: 180
-- 中文整合來源說明：集中補齊正式帳務相關資料表與重要欄位的中文描述，不重複處理 accounting views。

USE [CarERP];
GO

CREATE OR ALTER PROCEDURE [dbo].[usp_set_accounting_v3_description]
    @table_name SYSNAME,
    @column_name SYSNAME = NULL,
    @description NVARCHAR(4000)
AS
BEGIN
    SET NOCOUNT ON;
    IF @column_name IS NULL
    BEGIN
        IF EXISTS (SELECT 1 FROM sys.extended_properties ep JOIN sys.tables t ON t.object_id=ep.major_id WHERE ep.name=N'MS_Description' AND t.name=@table_name AND ep.minor_id=0)
            EXEC sys.sp_updateextendedproperty @name=N'MS_Description', @value=@description, @level0type=N'SCHEMA', @level0name=N'dbo', @level1type=N'TABLE', @level1name=@table_name;
        ELSE
            EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=@description, @level0type=N'SCHEMA', @level0name=N'dbo', @level1type=N'TABLE', @level1name=@table_name;
    END
    ELSE
    BEGIN
        IF EXISTS (SELECT 1 FROM sys.extended_properties ep JOIN sys.tables t ON t.object_id=ep.major_id JOIN sys.columns c ON c.object_id=t.object_id AND c.column_id=ep.minor_id WHERE ep.name=N'MS_Description' AND t.name=@table_name AND c.name=@column_name)
            EXEC sys.sp_updateextendedproperty @name=N'MS_Description', @value=@description, @level0type=N'SCHEMA', @level0name=N'dbo', @level1type=N'TABLE', @level1name=@table_name, @level2type=N'COLUMN', @level2name=@column_name;
        ELSE
            EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=@description, @level0type=N'SCHEMA', @level0name=N'dbo', @level1type=N'TABLE', @level1name=@table_name, @level2type=N'COLUMN', @level2name=@column_name;
    END
END;
GO

EXEC dbo.usp_set_accounting_v3_description N'roles', NULL, N'RBAC 角色主檔，定義管理員、業務與財務等系統角色。';
EXEC dbo.usp_set_accounting_v3_description N'user_accounts', NULL, N'登入帳號主檔；帳密與員工資料分離保存。';
EXEC dbo.usp_set_accounting_v3_description N'orders', NULL, N'銷售訂單主檔；連接客戶、車輛、業務與銷售商機。';
EXEC dbo.usp_set_accounting_v3_description N'procurements', NULL, N'車輛採購主檔，保存採購金額、賣方、換購及審核資訊。';
EXEC dbo.usp_set_accounting_v3_description N'vehicle_maintenance', NULL, N'車輛整備與維修紀錄，成本供帳務損益 View 彙總。';
EXEC dbo.usp_set_accounting_v3_description N'accounting_statuses', NULL, N'銷售與採購帳務流程狀態字典。';
EXEC dbo.usp_set_accounting_v3_description N'accounting_entry_types', NULL, N'帳務流水類型字典，分別描述現金與收入影響。';
EXEC dbo.usp_set_accounting_v3_description N'accounting_sales', NULL, N'銷售及其他入帳主檔；一張訂單最多一筆有效帳務主檔。';
EXEC dbo.usp_set_accounting_v3_description N'accounting_sales_entries', NULL, N'銷售收款、退款與收入認列流水。';
EXEC dbo.usp_set_accounting_v3_description N'accounting_purchases', NULL, N'採購或整備應付帳務主檔。';
EXEC dbo.usp_set_accounting_v3_description N'accounting_purchase_entries', NULL, N'採購與整備付款、沖回流水。';
EXEC dbo.usp_set_accounting_v3_description N'sales_commissions', NULL, N'業務獎金計算、核准、可支付與支付狀態紀錄。';

EXEC dbo.usp_set_accounting_v3_description N'procurements', N'seller_id_number', N'賣方身分識別資料；允許 NULL，API 預設遮罩，僅管理員與財務可存取完整值。';
EXEC dbo.usp_set_accounting_v3_description N'accounting_entry_types', N'cash_effect', N'對現金餘額的影響：-1、0 或 1。';
EXEC dbo.usp_set_accounting_v3_description N'accounting_entry_types', N'revenue_effect', N'對收入認列的影響：-1、0 或 1。';
EXEC dbo.usp_set_accounting_v3_description N'accounting_sales', N'handled_by_employee_id', N'實際建立或經手帳務的員工。';
EXEC dbo.usp_set_accounting_v3_description N'accounting_sales', N'reviewed_by_employee_id', N'覆核帳務的員工；未覆核時為 NULL。';
EXEC dbo.usp_set_accounting_v3_description N'accounting_sales_entries', N'voided_by_user_id', N'執行作廢的登入帳號。';
EXEC dbo.usp_set_accounting_v3_description N'sales_commissions', N'commission_status', N'獎金生命週期：PENDING、APPROVED、PAYABLE、PAID。';

DROP PROCEDURE [dbo].[usp_set_accounting_v3_description];
GO
