-- File: 190_add_remaining_extended_properties_v3.sql
-- Version: v3
-- Module: deployment/remaining
-- Purpose: Add or update v3 MS_Description metadata for formal shared vehicle and document tables.
-- Database: CarERP
-- Dependencies: vehicles and documents tables already created
-- Execution order: 190
-- 中文整合來源說明：補齊正式 v3 其餘共用表的中文描述，與銷售、帳務註解腳本分流維護。

USE [CarERP];
GO

CREATE OR ALTER PROCEDURE [dbo].[usp_set_remaining_v3_description]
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

EXEC dbo.usp_set_remaining_v3_description N'vehicles', NULL, N'跨模組共用車輛主檔；供訂單、採購、整備、帳務與文件引用。';
EXEC dbo.usp_set_remaining_v3_description N'documents', NULL, N'文件管理主檔；可關聯車輛、客戶、訂單、採購與經手員工。';
EXEC dbo.usp_set_remaining_v3_description N'vehicles', N'vehicle_seq', N'內部自增流水號。';
EXEC dbo.usp_set_remaining_v3_description N'vehicles', N'vehicle_id', N'車輛業務編號，供各模組外鍵引用。';
EXEC dbo.usp_set_remaining_v3_description N'vehicles', N'vin', N'車身識別號碼 VIN，應保持唯一。';
EXEC dbo.usp_set_remaining_v3_description N'vehicles', N'license_plate', N'車牌號碼；尚未領牌時可為 NULL。';
EXEC dbo.usp_set_remaining_v3_description N'vehicles', N'brand', N'汽車品牌。';
EXEC dbo.usp_set_remaining_v3_description N'vehicles', N'model_name', N'車型名稱或規格。';
EXEC dbo.usp_set_remaining_v3_description N'vehicles', N'manufacture_year', N'出廠年份。';
EXEC dbo.usp_set_remaining_v3_description N'vehicles', N'color', N'車色。';
EXEC dbo.usp_set_remaining_v3_description N'vehicles', N'displacement', N'排氣量（cc）。';
EXEC dbo.usp_set_remaining_v3_description N'vehicles', N'mileage', N'目前行駛里程數。';
EXEC dbo.usp_set_remaining_v3_description N'vehicles', N'current_status', N'車輛庫存與處理狀態。';
EXEC dbo.usp_set_remaining_v3_description N'vehicles', N'note', N'備註，例如重大車況瑕疵說明。';
EXEC dbo.usp_set_remaining_v3_description N'vehicles', N'created_at', N'資料入庫建立時間。';
EXEC dbo.usp_set_remaining_v3_description N'vehicles', N'updated_at', N'最後更新時間。';
EXEC dbo.usp_set_remaining_v3_description N'documents', N'document_seq', N'內部自增流水號。';
EXEC dbo.usp_set_remaining_v3_description N'documents', N'document_id', N'文件業務編號。';
EXEC dbo.usp_set_remaining_v3_description N'documents', N'vehicle_id', N'若為車輛關聯，對應的車輛編號（外鍵）。';
EXEC dbo.usp_set_remaining_v3_description N'documents', N'customer_id', N'若為客戶關聯，對應的客戶編號（外鍵）。';
EXEC dbo.usp_set_remaining_v3_description N'documents', N'order_id', N'若為訂單關聯，對應的銷售訂單編號（外鍵；v3 格式如 ORD000000001）。';
EXEC dbo.usp_set_remaining_v3_description N'documents', N'procurement_id', N'若為採購關聯，對應的採購單編號（外鍵；v3 格式如 PUR000000001）。';
EXEC dbo.usp_set_remaining_v3_description N'documents', N'employee_id', N'負責上傳、經手或審核此文件的員工工號（外鍵）。';
EXEC dbo.usp_set_remaining_v3_description N'documents', N'doc_type', N'文件類型，例如合約、保險或車籍文件。';
EXEC dbo.usp_set_remaining_v3_description N'documents', N'file_path', N'文件實體或物件儲存位置；不可直接暴露未授權下載路徑。';
EXEC dbo.usp_set_remaining_v3_description N'documents', N'note', N'合約備忘錄或其他說明。';
EXEC dbo.usp_set_remaining_v3_description N'documents', N'created_at', N'檔案上傳建立時間。';
EXEC dbo.usp_set_remaining_v3_description N'documents', N'updated_at', N'文件最後修改異動時間。';
EXEC dbo.usp_set_remaining_v3_description N'documents', N'sign_date', N'簽名日期。';
EXEC dbo.usp_set_remaining_v3_description N'documents', N'customer_sign', N'客戶簽名。';
EXEC dbo.usp_set_remaining_v3_description N'documents', N'sale_sign', N'業務簽名。';

DROP PROCEDURE [dbo].[usp_set_remaining_v3_description];
GO
