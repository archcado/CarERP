
/* ============================================================
   智富車庫 ERP 資料庫建表腳本（SQL Server 版 - 欄位中文註解修正版）
   ============================================================ */

-- =============================================================================
-- 第一部分：基礎代碼表與主檔
-- =============================================================================

-- 1. 員工職位字典表
CREATE TABLE [dbo].[employee_positions] (
    [position_id]   tinyint NOT NULL IDENTITY(1,1),
    [position_name] varchar(50) NOT NULL,
    [description]   varchar(200) NULL,
    PRIMARY KEY ([position_id]),
    CONSTRAINT [uq_position_name] UNIQUE ([position_name])
);
GO
EXECUTE sp_addextendedproperty N'MS_Description', N'員工職位字典表', N'SCHEMA', N'dbo', N'TABLE', N'employee_positions';
EXECUTE sp_addextendedproperty N'MS_Description', N'職位流水號 ID', N'SCHEMA', N'dbo', N'TABLE', N'employee_positions', N'COLUMN', N'position_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'職位名稱（如：銷售經理、財務、維修技師）', N'SCHEMA', N'dbo', N'TABLE', N'employee_positions', N'COLUMN', N'position_name';
EXECUTE sp_addextendedproperty N'MS_Description', N'職位職責描述', N'SCHEMA', N'dbo', N'TABLE', N'employee_positions', N'COLUMN', N'description';
GO

-- 2. 客戶狀態字典表
CREATE TABLE [dbo].[customer_statuses] (
    [status_id]   tinyint NOT NULL IDENTITY(1,1),
    [status_name] varchar(50) NOT NULL,
    [description] varchar(200) NULL,
    PRIMARY KEY ([status_id]),
    CONSTRAINT [uq_status_name] UNIQUE ([status_name])
);
GO
EXECUTE sp_addextendedproperty N'MS_Description', N'客戶狀態字典表', N'SCHEMA', N'dbo', N'TABLE', N'customer_statuses';
EXECUTE sp_addextendedproperty N'MS_Description', N'狀態流水號 ID', N'SCHEMA', N'dbo', N'TABLE', N'customer_statuses', N'COLUMN', N'status_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'狀態名稱（如：潛在、跟進中、已簽約、流失）', N'SCHEMA', N'dbo', N'TABLE', N'customer_statuses', N'COLUMN', N'status_name';
EXECUTE sp_addextendedproperty N'MS_Description', N'狀態定義描述', N'SCHEMA', N'dbo', N'TABLE', N'customer_statuses', N'COLUMN', N'description';
GO

-- 3. 客戶來源字典表
CREATE TABLE [dbo].[customer_sources] (
    [source_id]   tinyint NOT NULL IDENTITY(1,1),
    [source_name] varchar(50) NOT NULL,
    [description] varchar(200) NULL,
    PRIMARY KEY ([source_id]),
    CONSTRAINT [uq_source_name] UNIQUE ([source_name])
);
GO
EXECUTE sp_addextendedproperty N'MS_Description', N'客戶來源字典表', N'SCHEMA', N'dbo', N'TABLE', N'customer_sources';
EXECUTE sp_addextendedproperty N'MS_Description', N'來源流水號 ID', N'SCHEMA', N'dbo', N'TABLE', N'customer_sources', N'COLUMN', N'source_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'來源名稱（如：網路廣告、朋友介紹、展間過路客）', N'SCHEMA', N'dbo', N'TABLE', N'customer_sources', N'COLUMN', N'source_name';
EXECUTE sp_addextendedproperty N'MS_Description', N'來源詳細說明', N'SCHEMA', N'dbo', N'TABLE', N'customer_sources', N'COLUMN', N'description';
GO

-- 4. 銷售商機階段字典表
CREATE TABLE [dbo].[sales_stages] (
    [stage_id]    tinyint NOT NULL IDENTITY(1,1),
    [stage_name]  varchar(50) NOT NULL,
    [description] varchar(200) NULL,
    PRIMARY KEY ([stage_id]),
    CONSTRAINT [uq_stage_name] UNIQUE ([stage_name])
);
GO
EXECUTE sp_addextendedproperty N'MS_Description', N'銷售商機階段字典表', N'SCHEMA', N'dbo', N'TABLE', N'sales_stages';
EXECUTE sp_addextendedproperty N'MS_Description', N'階段流水號 ID', N'SCHEMA', N'dbo', N'TABLE', N'sales_stages', N'COLUMN', N'stage_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'階段名稱（如：初步接洽、需求分析、方案報價、談判簽約）', N'SCHEMA', N'dbo', N'TABLE', N'sales_stages', N'COLUMN', N'stage_name';
EXECUTE sp_addextendedproperty N'MS_Description', N'各銷售階段的達成標準描述', N'SCHEMA', N'dbo', N'TABLE', N'sales_stages', N'COLUMN', N'description';
GO


-- =============================================================================
-- 第二部分：核心主檔與業務表
-- =============================================================================

-- 5. 員工檔案表 (EMP)
CREATE TABLE [dbo].[employees] (
    [employee_seq]      int NOT NULL IDENTITY(1,1),
    [employee_id]       AS (CAST('EMP' + RIGHT('000' + CONVERT([varchar](3), [employee_seq]), (3)) AS varchar(6))) PERSISTED NOT NULL,
    [employee_name]     varchar(50) NOT NULL,
    [national_id]       char(10) NOT NULL,
    [employee_phone]    varchar(20) NULL,
    [employee_email]    varchar(100) NULL,
    [position_id]       tinyint NOT NULL,
    [employment_status] varchar(20) NOT NULL DEFAULT 'ACTIVE',
    [hire_date]         date NULL,
    [resignation_date]  date NULL,
    [note]              varchar(500) NULL,
    [created_at]        datetime NOT NULL DEFAULT GETDATE(),
    [updated_at]        datetime NOT NULL DEFAULT GETDATE(),
    PRIMARY KEY ([employee_id]),
    CONSTRAINT [uq_employees_national_id] UNIQUE ([national_id]),
    CONSTRAINT [uq_employees_email] UNIQUE ([employee_email]),
    CONSTRAINT [fk_employees_position] FOREIGN KEY ([position_id]) REFERENCES [dbo].[employee_positions]([position_id])
);
GO
EXECUTE sp_addextendedproperty N'MS_Description', N'員工主檔表', N'SCHEMA', N'dbo', N'TABLE', N'employees';
EXECUTE sp_addextendedproperty N'MS_Description', N'內部自增流水號', N'SCHEMA', N'dbo', N'TABLE', N'employees', N'COLUMN', N'employee_seq';
EXECUTE sp_addextendedproperty N'MS_Description', N'員工工號（計算欄位，格式如：EMP001）', N'SCHEMA', N'dbo', N'TABLE', N'employees', N'COLUMN', N'employee_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'員工真實姓名', N'SCHEMA', N'dbo', N'TABLE', N'employees', N'COLUMN', N'employee_name';
EXECUTE sp_addextendedproperty N'MS_Description', N'身分證字號', N'SCHEMA', N'dbo', N'TABLE', N'employees', N'COLUMN', N'national_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'聯絡電話', N'SCHEMA', N'dbo', N'TABLE', N'employees', N'COLUMN', N'employee_phone';
EXECUTE sp_addextendedproperty N'MS_Description', N'電子郵件信箱', N'SCHEMA', N'dbo', N'TABLE', N'employees', N'COLUMN', N'employee_email';
EXECUTE sp_addextendedproperty N'MS_Description', N'職位對應 ID', N'SCHEMA', N'dbo', N'TABLE', N'employees', N'COLUMN', N'position_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'在職狀態（ACTIVE:在職, INACTIVE:離職）', N'SCHEMA', N'dbo', N'TABLE', N'employees', N'COLUMN', N'employment_status';
EXECUTE sp_addextendedproperty N'MS_Description', N'到職日期', N'SCHEMA', N'dbo', N'TABLE', N'employees', N'COLUMN', N'hire_date';
EXECUTE sp_addextendedproperty N'MS_Description', N'離職日期', N'SCHEMA', N'dbo', N'TABLE', N'employees', N'COLUMN', N'resignation_date';
EXECUTE sp_addextendedproperty N'MS_Description', N'備註欄位', N'SCHEMA', N'dbo', N'TABLE', N'employees', N'COLUMN', N'note';
EXECUTE sp_addextendedproperty N'MS_Description', N'建立時間', N'SCHEMA', N'dbo', N'TABLE', N'employees', N'COLUMN', N'created_at';
EXECUTE sp_addextendedproperty N'MS_Description', N'資料最後更新時間', N'SCHEMA', N'dbo', N'TABLE', N'employees', N'COLUMN', N'updated_at';
GO

-- 6. 業務人員延伸表 (SAL)
CREATE TABLE [dbo].[salespersons] (
    [salesperson_seq]          int NOT NULL IDENTITY(1,1),
    [salesperson_id]           AS (CAST('SAL' + RIGHT('000' + CONVERT([varchar](3), [salesperson_seq]), (3)) AS varchar(6))) PERSISTED NOT NULL,
    [employee_id]               varchar(6) NOT NULL,
    [salesperson_level]         varchar(20) NULL,
    [max_active_opportunities]  int NULL,
    [accepting_assignments]     bit NOT NULL DEFAULT 1,
    [note]                      varchar(500) NULL,
    [created_at]                datetime NOT NULL DEFAULT GETDATE(),
    [updated_at]                datetime NOT NULL DEFAULT GETDATE(),
    PRIMARY KEY ([salesperson_id]),
    CONSTRAINT [uq_salespersons_employee] UNIQUE ([employee_id]),
    CONSTRAINT [fk_salespersons_employee] FOREIGN KEY ([employee_id]) REFERENCES [dbo].[employees]([employee_id])
);
GO
EXECUTE sp_addextendedproperty N'MS_Description', N'業務人員延伸資料表', N'SCHEMA', N'dbo', N'TABLE', N'salespersons';
EXECUTE sp_addextendedproperty N'MS_Description', N'內部自增流水號', N'SCHEMA', N'dbo', N'TABLE', N'salespersons', N'COLUMN', N'salesperson_seq';
EXECUTE sp_addextendedproperty N'MS_Description', N'業務代號（計算欄位，格式如：SAL001）', N'SCHEMA', N'dbo', N'TABLE', N'salespersons', N'COLUMN', N'salesperson_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'對應員工工號（外鍵）', N'SCHEMA', N'dbo', N'TABLE', N'salespersons', N'COLUMN', N'employee_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'業務級別（如：高級、資深、初級）', N'SCHEMA', N'dbo', N'TABLE', N'salespersons', N'COLUMN', N'salesperson_level';
EXECUTE sp_addextendedproperty N'MS_Description', N'最大同時跟進商機上限數量', N'SCHEMA', N'dbo', N'TABLE', N'salespersons', N'COLUMN', N'max_active_opportunities';
EXECUTE sp_addextendedproperty N'MS_Description', N'目前是否接受新商機指派（1:接受, 0:暫停）', N'SCHEMA', N'dbo', N'TABLE', N'salespersons', N'COLUMN', N'accepting_assignments';
EXECUTE sp_addextendedproperty N'MS_Description', N'備註欄位', N'SCHEMA', N'dbo', N'TABLE', N'salespersons', N'COLUMN', N'note';
EXECUTE sp_addextendedproperty N'MS_Description', N'建立時間', N'SCHEMA', N'dbo', N'TABLE', N'salespersons', N'COLUMN', N'created_at';
EXECUTE sp_addextendedproperty N'MS_Description', N'最後更新時間', N'SCHEMA', N'dbo', N'TABLE', N'salespersons', N'COLUMN', N'updated_at';
GO

-- 7. 客戶主檔表 (CUS)
CREATE TABLE [dbo].[customers] (
    [customer_seq]   int NOT NULL IDENTITY(1,1),
    [customer_id]    AS (CAST('CUS' + RIGHT('000' + CONVERT([varchar](3), [customer_seq]), (3)) AS varchar(6))) PERSISTED NOT NULL,
    [customer_name]  varchar(50) NOT NULL,
    [customer_phone] varchar(20) NOT NULL,
    [customer_email] varchar(100) NULL,
    [status_id]      tinyint NOT NULL,
    [source_id]      tinyint NOT NULL,
    [assigned_salesperson_id] varchar(6) NULL,
    [note]           varchar(500) NULL,
    [created_at]     datetime NOT NULL DEFAULT GETDATE(),
    [updated_at]     datetime NOT NULL DEFAULT GETDATE(),
    PRIMARY KEY ([customer_id]),
    CONSTRAINT [uq_customers_phone] UNIQUE ([customer_phone]),
    CONSTRAINT [fk_customers_status] FOREIGN KEY ([status_id]) REFERENCES [dbo].[customer_statuses]([status_id]),
    CONSTRAINT [fk_customers_source] FOREIGN KEY ([source_id]) REFERENCES [dbo].[customer_sources]([source_id]),
    CONSTRAINT [fk_customers_salesperson] FOREIGN KEY ([assigned_salesperson_id]) REFERENCES [dbo].[salespersons]([salesperson_id])
);
GO
EXECUTE sp_addextendedproperty N'MS_Description', N'客戶主檔表', N'SCHEMA', N'dbo', N'TABLE', N'customers';
EXECUTE sp_addextendedproperty N'MS_Description', N'內部自增流水號', N'SCHEMA', N'dbo', N'TABLE', N'customers', N'COLUMN', N'customer_seq';
EXECUTE sp_addextendedproperty N'MS_Description', N'客戶編號（計算欄位，格式如：CUS001）', N'SCHEMA', N'dbo', N'TABLE', N'customers', N'COLUMN', N'customer_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'客戶姓名或公司名稱', N'SCHEMA', N'dbo', N'TABLE', N'customers', N'COLUMN', N'customer_name';
EXECUTE sp_addextendedproperty N'MS_Description', N'行動電話（主要聯絡手機）', N'SCHEMA', N'dbo', N'TABLE', N'customers', N'COLUMN', N'customer_phone';
EXECUTE sp_addextendedproperty N'MS_Description', N'電子郵件信箱', N'SCHEMA', N'dbo', N'TABLE', N'customers', N'COLUMN', N'customer_email';
EXECUTE sp_addextendedproperty N'MS_Description', N'客戶狀態 ID（外鍵）', N'SCHEMA', N'dbo', N'TABLE', N'customers', N'COLUMN', N'status_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'客戶來源 ID（外鍵）', N'SCHEMA', N'dbo', N'TABLE', N'customers', N'COLUMN', N'source_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'負責/指派的業務人員代號（外鍵）', N'SCHEMA', N'dbo', N'TABLE', N'customers', N'COLUMN', N'assigned_salesperson_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'客戶喜好偏好備註', N'SCHEMA', N'dbo', N'TABLE', N'customers', N'COLUMN', N'note';
EXECUTE sp_addextendedproperty N'MS_Description', N'建立時間', N'SCHEMA', N'dbo', N'TABLE', N'customers', N'COLUMN', N'created_at';
EXECUTE sp_addextendedproperty N'MS_Description', N'資料最後更新時間', N'SCHEMA', N'dbo', N'TABLE', N'customers', N'COLUMN', N'updated_at';
GO

-- 8. 車輛庫存與規格表 (VEH)
CREATE TABLE [dbo].[vehicles] (
    [vehicle_seq]        int NOT NULL IDENTITY(1,1),
    [vehicle_id]         AS (CAST('VEH' + RIGHT('000' + CONVERT([varchar](3), [vehicle_seq]), (3)) AS varchar(6))) PERSISTED NOT NULL,
    [vin]                varchar(17) NOT NULL,
    [license_plate]      varchar(15) NULL,
    [brand]              varchar(50) NOT NULL,
    [model_name]         varchar(50) NOT NULL,
    [manufacture_year]   smallint NOT NULL,
    [color]              varchar(20) NULL,
    [displacement]       int NULL,
    [mileage]            int NOT NULL DEFAULT 0,
    [acquisition_cost]   decimal(12,2) NOT NULL DEFAULT 0.00,
    -- [expected_sale_price] decimal(12,2) NULL,
    [current_status]     varchar(30) NOT NULL DEFAULT 'STOCK',
    [note]               varchar(500) NULL,
    [created_at]         datetime NOT NULL DEFAULT GETDATE(),
    [updated_at]         datetime NOT NULL DEFAULT GETDATE(),
    PRIMARY KEY ([vehicle_id]),
    CONSTRAINT [uq_vehicles_vin] UNIQUE ([vin])
);
GO
EXECUTE sp_addextendedproperty N'MS_Description', N'車輛庫存與規格主檔表', N'SCHEMA', N'dbo', N'TABLE', N'vehicles';
EXECUTE sp_addextendedproperty N'MS_Description', N'內部自增流水號', N'SCHEMA', N'dbo', N'TABLE', N'vehicles', N'COLUMN', N'vehicle_seq';
EXECUTE sp_addextendedproperty N'MS_Description', N'車輛編號（計算欄位，格式如：VEH001）', N'SCHEMA', N'dbo', N'TABLE', N'vehicles', N'COLUMN', N'vehicle_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'車身號碼 (VIN)', N'SCHEMA', N'dbo', N'TABLE', N'vehicles', N'COLUMN', N'vin';
EXECUTE sp_addextendedproperty N'MS_Description', N'車牌號碼', N'SCHEMA', N'dbo', N'TABLE', N'vehicles', N'COLUMN', N'license_plate';
EXECUTE sp_addextendedproperty N'MS_Description', N'汽車品牌', N'SCHEMA', N'dbo', N'TABLE', N'vehicles', N'COLUMN', N'brand';
EXECUTE sp_addextendedproperty N'MS_Description', N'車型名稱/規格', N'SCHEMA', N'dbo', N'TABLE', N'vehicles', N'COLUMN', N'model_name';
EXECUTE sp_addextendedproperty N'MS_Description', N'出廠年份', N'SCHEMA', N'dbo', N'TABLE', N'vehicles', N'COLUMN', N'manufacture_year';
EXECUTE sp_addextendedproperty N'MS_Description', N'車色', N'SCHEMA', N'dbo', N'TABLE', N'vehicles', N'COLUMN', N'color';
EXECUTE sp_addextendedproperty N'MS_Description', N'排氣量 (cc)', N'SCHEMA', N'dbo', N'TABLE', N'vehicles', N'COLUMN', N'displacement';
EXECUTE sp_addextendedproperty N'MS_Description', N'目前行駛里程數', N'SCHEMA', N'dbo', N'TABLE', N'vehicles', N'COLUMN', N'mileage';
EXECUTE sp_addextendedproperty N'MS_Description', N'車輛收購/購入成本金額', N'SCHEMA', N'dbo', N'TABLE', N'vehicles', N'COLUMN', N'acquisition_cost';
-- EXECUTE sp_addextendedproperty N'MS_Description', N'預計轉售賣價', N'SCHEMA', N'dbo', N'TABLE', N'vehicles', N'COLUMN', N'expected_sale_price';
EXECUTE sp_addextendedproperty N'MS_Description', N'當前車況狀態（STOCK:在庫, PREPARING:整備中, SOLD:已售出）', N'SCHEMA', N'dbo', N'TABLE', N'vehicles', N'COLUMN', N'current_status';
EXECUTE sp_addextendedproperty N'MS_Description', N'備註（如車況重大瑕疵說明）', N'SCHEMA', N'dbo', N'TABLE', N'vehicles', N'COLUMN', N'note';
EXECUTE sp_addextendedproperty N'MS_Description', N'資料入庫建立時間', N'SCHEMA', N'dbo', N'TABLE', N'vehicles', N'COLUMN', N'created_at';
EXECUTE sp_addextendedproperty N'MS_Description', N'最後更新時間', N'SCHEMA', N'dbo', N'TABLE', N'vehicles', N'COLUMN', N'updated_at';
GO

-- -- 9. 車輛管理紀錄表 (VMG)
-- CREATE TABLE [dbo].[vehicle_management] (
--     [vmg_seq]        int NOT NULL IDENTITY(1,1),
--     [vmg_id]         AS (CAST('VMG' + RIGHT('000' + CONVERT([varchar](3), [vmg_seq]), (3)) AS varchar(6))) PERSISTED NOT NULL,
--     [vehicle_id]     varchar(6) NOT NULL,
--     [employee_id]    varchar(6) NOT NULL,
--     [action_type]    varchar(30) NOT NULL,
--     [action_date]    datetime NOT NULL DEFAULT GETDATE(),
--     [description]    varchar(500) NULL,
--     [created_at]     datetime NOT NULL DEFAULT GETDATE(),
--     PRIMARY KEY ([vmg_id]),
--     CONSTRAINT [fk_vmg_vehicle] FOREIGN KEY ([vehicle_id]) REFERENCES [dbo].[vehicles]([vehicle_id]),
--     CONSTRAINT [fk_vmg_employee] FOREIGN KEY ([employee_id]) REFERENCES [dbo].[employees]([employee_id])
-- );
-- GO
-- EXECUTE sp_addextendedproperty N'MS_Description', N'車輛鑰匙移交與日誌管理紀錄表', N'SCHEMA', N'dbo', N'TABLE', N'vehicle_management';
-- EXECUTE sp_addextendedproperty N'MS_Description', N'內部自增流水號', N'SCHEMA', N'dbo', N'TABLE', N'vehicle_management', N'COLUMN', N'vmg_seq';
-- EXECUTE sp_addextendedproperty N'MS_Description', N'日誌管理編號（計算欄位，格式如：VMG001）', N'SCHEMA', N'dbo', N'TABLE', N'vehicle_management', N'COLUMN', N'vmg_id';
-- EXECUTE sp_addextendedproperty N'MS_Description', N'關聯車輛編號（外鍵）', N'SCHEMA', N'dbo', N'TABLE', N'vehicle_management', N'COLUMN', N'vehicle_id';
-- EXECUTE sp_addextendedproperty N'MS_Description', N'經手/負責移交的員工工號（外鍵）', N'SCHEMA', N'dbo', N'TABLE', N'vehicle_management', N'COLUMN', N'employee_id';
-- EXECUTE sp_addextendedproperty N'MS_Description', N'動作類型（如：TEST_DRIVE:客戶試乘、KEY_IN:鑰匙入庫、WASH:洗車移庫）', N'SCHEMA', N'dbo', N'TABLE', N'vehicle_management', N'COLUMN', N'action_type';
-- EXECUTE sp_addextendedproperty N'MS_Description', N'動作發生時間點', N'SCHEMA', N'dbo', N'TABLE', N'vehicle_management', N'COLUMN', N'action_date';
-- EXECUTE sp_addextendedproperty N'MS_Description', N'詳細狀況補充說明', N'SCHEMA', N'dbo', N'TABLE', N'vehicle_management', N'COLUMN', N'description';
-- EXECUTE sp_addextendedproperty N'MS_Description', N'建立時間', N'SCHEMA', N'dbo', N'TABLE', N'vehicle_management', N'COLUMN', N'created_at';
-- GO

-- 10. 車輛整備與維修紀錄表 (MNT)
CREATE TABLE [dbo].[vehicle_maintenance] (
    [maintenance_seq]  int NOT NULL IDENTITY(1,1),
    [maintenance_id]   AS (CAST('MNT' + RIGHT('000' + CONVERT([varchar](3), [maintenance_seq]), (3)) AS varchar(6))) PERSISTED NOT NULL,
    [vehicle_id]       varchar(6) NOT NULL,
    [vendor_name]      varchar(100) NOT NULL,
    [item_description] varchar(500) NOT NULL,
    [cost]             decimal(12,2) NOT NULL DEFAULT 0.00,
    [start_date]       date NOT NULL,
    [completion_date]  date NULL,
    [maintenance_status] varchar(20) NOT NULL DEFAULT 'IN_PROGRESS',
    [note]             varchar(500) NULL,
    [created_at]       datetime NOT NULL DEFAULT GETDATE(),
    [updated_at]       datetime NOT NULL DEFAULT GETDATE(),
    PRIMARY KEY ([maintenance_id]),
    CONSTRAINT [fk_maintenance_vehicle] FOREIGN KEY ([vehicle_id]) REFERENCES [dbo].[vehicles]([vehicle_id])
);
GO
EXECUTE sp_addextendedproperty N'MS_Description', N'車輛內外裝整備與報修紀錄表', N'SCHEMA', N'dbo', N'TABLE', N'vehicle_maintenance';
EXECUTE sp_addextendedproperty N'MS_Description', N'內部自增流水號', N'SCHEMA', N'dbo', N'TABLE', N'vehicle_maintenance', N'COLUMN', N'maintenance_seq';
EXECUTE sp_addextendedproperty N'MS_Description', N'維修紀錄單號（計算欄位，格式如：MNT001）', N'SCHEMA', N'dbo', N'TABLE', N'vehicle_maintenance', N'COLUMN', N'maintenance_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'關聯車輛編號（外鍵）', N'SCHEMA', N'dbo', N'TABLE', N'vehicle_maintenance', N'COLUMN', N'vehicle_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'委託的外部保修廠', N'SCHEMA', N'dbo', N'TABLE', N'vehicle_maintenance', N'COLUMN', N'vendor_name';
EXECUTE sp_addextendedproperty N'MS_Description', N'整備或維修項目明細說明', N'SCHEMA', N'dbo', N'TABLE', N'vehicle_maintenance', N'COLUMN', N'item_description';
EXECUTE sp_addextendedproperty N'MS_Description', N'花費的整備維修費用成本', N'SCHEMA', N'dbo', N'TABLE', N'vehicle_maintenance', N'COLUMN', N'cost';
EXECUTE sp_addextendedproperty N'MS_Description', N'送修/開工日期', N'SCHEMA', N'dbo', N'TABLE', N'vehicle_maintenance', N'COLUMN', N'start_date';
EXECUTE sp_addextendedproperty N'MS_Description', N'完工交付日期', N'SCHEMA', N'dbo', N'TABLE', N'vehicle_maintenance', N'COLUMN', N'completion_date';
EXECUTE sp_addextendedproperty N'MS_Description', N'整備進度狀態（IN_PROGRESS:施工中, COMPLETED:已完工）', N'SCHEMA', N'dbo', N'TABLE', N'vehicle_maintenance', N'COLUMN', N'maintenance_status';
EXECUTE sp_addextendedproperty N'MS_Description', N'備註欄位', N'SCHEMA', N'dbo', N'TABLE', N'vehicle_maintenance', N'COLUMN', N'note';
EXECUTE sp_addextendedproperty N'MS_Description', N'建立時間', N'SCHEMA', N'dbo', N'TABLE', N'vehicle_maintenance', N'COLUMN', N'created_at';
EXECUTE sp_addextendedproperty N'MS_Description', N'最後修改時間', N'SCHEMA', N'dbo', N'TABLE', N'vehicle_maintenance', N'COLUMN', N'updated_at';
GO

-- 11. 車輛採購進貨表 (PUR)
CREATE TABLE [dbo].[procurements] (
    [procurement_seq]   int NOT NULL IDENTITY(1,1),
    [procurement_id]    AS (CAST('PUR' + RIGHT('000' + CONVERT([varchar](3), [procurement_seq]), (3)) AS varchar(6))) PERSISTED NOT NULL,
    [vehicle_id]        varchar(6) NOT NULL,
    [supplier_name]     varchar(100) NOT NULL,
    [procurement_date]  date NOT NULL,
    [purchase_price]    decimal(12,2) NOT NULL,
    [buyer_employee_id] varchar(6) NOT NULL,
    -- [procurement_status] varchar(20) NOT NULL DEFAULT 'COMPLETED',
    [note]              varchar(500) NULL,
    [created_at]        datetime NOT NULL DEFAULT GETDATE(),
    [updated_at]        datetime NOT NULL DEFAULT GETDATE(),
    PRIMARY KEY ([procurement_id]),
    CONSTRAINT [uq_procurements_vehicle] UNIQUE ([vehicle_id]),
    CONSTRAINT [fk_procurements_vehicle] FOREIGN KEY ([vehicle_id]) REFERENCES [dbo].[vehicles]([vehicle_id]),
    CONSTRAINT [fk_procurements_buyer] FOREIGN KEY ([buyer_employee_id]) REFERENCES [dbo].[employees]([employee_id])
);
GO
EXECUTE sp_addextendedproperty N'MS_Description', N'收購尋車與盤車採購單主檔表', N'SCHEMA', N'dbo', N'TABLE', N'procurements';
EXECUTE sp_addextendedproperty N'MS_Description', N'內部自增流水號', N'SCHEMA', N'dbo', N'TABLE', N'procurements', N'COLUMN', N'procurement_seq';
EXECUTE sp_addextendedproperty N'MS_Description', N'採購進貨單號（計算欄位，格式如：PUR001）', N'SCHEMA', N'dbo', N'TABLE', N'procurements', N'COLUMN', N'procurement_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'購入的車輛編號（外鍵，一對一關聯）', N'SCHEMA', N'dbo', N'TABLE', N'procurements', N'COLUMN', N'vehicle_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'原車主姓名或盤車同業商號', N'SCHEMA', N'dbo', N'TABLE', N'procurements', N'COLUMN', N'supplier_name';
EXECUTE sp_addextendedproperty N'MS_Description', N'採購成交日期', N'SCHEMA', N'dbo', N'TABLE', N'procurements', N'COLUMN', N'procurement_date';
EXECUTE sp_addextendedproperty N'MS_Description', N'合約採購進價總額', N'SCHEMA', N'dbo', N'TABLE', N'procurements', N'COLUMN', N'purchase_price';
EXECUTE sp_addextendedproperty N'MS_Description', N'負責點交看車的採購人員工號（外鍵）', N'SCHEMA', N'dbo', N'TABLE', N'procurements', N'COLUMN', N'buyer_employee_id';
-- EXECUTE sp_addextendedproperty N'MS_Description', N'採購流程進度（PENDING:待點交, COMPLETED:已入庫結案）', N'SCHEMA', N'dbo', N'TABLE', N'procurements', N'COLUMN', N'procurement_status';
EXECUTE sp_addextendedproperty N'MS_Description', N'備註資訊', N'SCHEMA', N'dbo', N'TABLE', N'procurements', N'COLUMN', N'note';
EXECUTE sp_addextendedproperty N'MS_Description', N'建立時間', N'SCHEMA', N'dbo', N'TABLE', N'procurements', N'COLUMN', N'created_at';
EXECUTE sp_addextendedproperty N'MS_Description', N'修改更新時間', N'SCHEMA', N'dbo', N'TABLE', N'procurements', N'COLUMN', N'updated_at';
GO

-- 12. 銷售商機表 (OPP)
CREATE TABLE [dbo].[sales_opportunities] (
    [opportunity_seq]      int NOT NULL IDENTITY(1,1),
    [opportunity_id]       AS (CAST('OPP' + RIGHT('000' + CONVERT([varchar](3), [opportunity_seq]), (3)) AS varchar(6))) PERSISTED NOT NULL,
    [customer_id]          varchar(6) NOT NULL,
    [salesperson_id]       varchar(6) NOT NULL,
    [stage_id]             tinyint NOT NULL,
    [preferred_vehicle_id] varchar(6) NULL,
    [expected_revenue]     decimal(12,2) NULL,
    [probability]          decimal(5,2) NULL DEFAULT 0.00,
    [last_contact_date]    datetime NULL,
    [next_action_date]     date NULL,
    [close_date]           date NULL,
    [note]                 varchar(500) NULL,
    [created_at]           datetime NOT NULL DEFAULT GETDATE(),
    [updated_at]           datetime NOT NULL DEFAULT GETDATE(),
    PRIMARY KEY ([opportunity_id]),
    CONSTRAINT [fk_opportunities_customer] FOREIGN KEY ([customer_id]) REFERENCES [dbo].[customers]([customer_id]),
    CONSTRAINT [fk_opportunities_salesperson] FOREIGN KEY ([salesperson_id]) REFERENCES [dbo].[salespersons]([salesperson_id]),
    CONSTRAINT [fk_opportunities_stage] FOREIGN KEY ([stage_id]) REFERENCES [dbo].[sales_stages]([stage_id]),
    CONSTRAINT [fk_opportunities_vehicle] FOREIGN KEY ([preferred_vehicle_id]) REFERENCES [dbo].[vehicles]([vehicle_id])
);
GO
EXECUTE sp_addextendedproperty N'MS_Description', N'業務銷售商機跟進紀錄表', N'SCHEMA', N'dbo', N'TABLE', N'sales_opportunities';
EXECUTE sp_addextendedproperty N'MS_Description', N'內部自增流水號', N'SCHEMA', N'dbo', N'TABLE', N'sales_opportunities', N'COLUMN', N'opportunity_seq';
EXECUTE sp_addextendedproperty N'MS_Description', N'商機案號（計算欄位，格式如：OPP001）', N'SCHEMA', N'dbo', N'TABLE', N'sales_opportunities', N'COLUMN', N'opportunity_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'關聯客戶編號（外鍵）', N'SCHEMA', N'dbo', N'TABLE', N'sales_opportunities', N'COLUMN', N'customer_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'主責跟進的業務人員（外鍵）', N'SCHEMA', N'dbo', N'TABLE', N'sales_opportunities', N'COLUMN', N'salesperson_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'目前商機所屬銷售階段 ID（外鍵）', N'SCHEMA', N'dbo', N'TABLE', N'sales_opportunities', N'COLUMN', N'stage_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'客戶目前中意或感興趣的車輛編號（外鍵，可為空值）', N'SCHEMA', N'dbo', N'TABLE', N'sales_opportunities', N'COLUMN', N'preferred_vehicle_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'預期可能成交的營收金額', N'SCHEMA', N'dbo', N'TABLE', N'sales_opportunities', N'COLUMN', N'expected_revenue';
EXECUTE sp_addextendedproperty N'MS_Description', N'預估成交機率百分比 (0.00 ~ 100.00)', N'SCHEMA', N'dbo', N'TABLE', N'sales_opportunities', N'COLUMN', N'probability';
EXECUTE sp_addextendedproperty N'MS_Description', N'最後一次與客戶聯絡交談的時間點', N'SCHEMA', N'dbo', N'TABLE', N'sales_opportunities', N'COLUMN', N'last_contact_date';
EXECUTE sp_addextendedproperty N'MS_Description', N'下一次預計追蹤提醒日期', N'SCHEMA', N'dbo', N'TABLE', N'sales_opportunities', N'COLUMN', N'next_action_date';
EXECUTE sp_addextendedproperty N'MS_Description', N'預計結案/或實際簽約成交日期', N'SCHEMA', N'dbo', N'TABLE', N'sales_opportunities', N'COLUMN', N'close_date';
EXECUTE sp_addextendedproperty N'MS_Description', N'每次洽談細節進度備註', N'SCHEMA', N'dbo', N'TABLE', N'sales_opportunities', N'COLUMN', N'note';
EXECUTE sp_addextendedproperty N'MS_Description', N'建立時間', N'SCHEMA', N'dbo', N'TABLE', N'sales_opportunities', N'COLUMN', N'created_at';
EXECUTE sp_addextendedproperty N'MS_Description', N'最後修改時間', N'SCHEMA', N'dbo', N'TABLE', N'sales_opportunities', N'COLUMN', N'updated_at';
GO

-- 13. 銷售訂單表 (ORD)
CREATE TABLE [dbo].[orders] (
    [order_seq]         int NOT NULL IDENTITY(1,1),
    [order_id]          AS (CAST('ORD' + RIGHT('000' + CONVERT([varchar](3), [order_seq]), (3)) AS varchar(6))) PERSISTED NOT NULL,
    [customer_id]       varchar(6) NOT NULL,
    [vehicle_id]        varchar(6) NOT NULL,
    [salesperson_id]    varchar(6) NOT NULL,
    [opportunity_id]    varchar(6) NULL,
    [order_date]        date NOT NULL,
    [deal_price]        decimal(12,2) NOT NULL,
    [deposit_amount]    decimal(12,2) NOT NULL DEFAULT 0.00,
    [payment_method]    varchar(30) NOT NULL,
    [order_status]      varchar(20) NOT NULL DEFAULT 'PENDING',
    [delivery_date]     date NULL,
    [note]              varchar(500) NULL,
    [created_at]        datetime NOT NULL DEFAULT GETDATE(),
    [updated_at]        datetime NOT NULL DEFAULT GETDATE(),
    PRIMARY KEY ([order_id]),
    CONSTRAINT [uq_orders_vehicle] UNIQUE ([vehicle_id]),
    CONSTRAINT [fk_orders_customer] FOREIGN KEY ([customer_id]) REFERENCES [dbo].[customers]([customer_id]),
    CONSTRAINT [fk_orders_vehicle] FOREIGN KEY ([vehicle_id]) REFERENCES [dbo].[vehicles]([vehicle_id]),
    CONSTRAINT [fk_orders_salesperson] FOREIGN KEY ([salesperson_id]) REFERENCES [dbo].[salespersons]([salesperson_id]),
    CONSTRAINT [fk_orders_opportunity] FOREIGN KEY ([opportunity_id]) REFERENCES [dbo].[sales_opportunities]([opportunity_id])
);
GO
EXECUTE sp_addextendedproperty N'MS_Description', N'汽車銷售成交訂單主檔表', N'SCHEMA', N'dbo', N'TABLE', N'orders';
EXECUTE sp_addextendedproperty N'MS_Description', N'內部自增流水號', N'SCHEMA', N'dbo', N'TABLE', N'orders', N'COLUMN', N'order_seq';
EXECUTE sp_addextendedproperty N'MS_Description', N'訂單合約編號（計算欄位，格式如：ORD001）', N'SCHEMA', N'dbo', N'TABLE', N'orders', N'COLUMN', N'order_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'購車客戶編號（外鍵）', N'SCHEMA', N'dbo', N'TABLE', N'orders', N'COLUMN', N'customer_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'被售出的車輛編號（外鍵，一對一限制）', N'SCHEMA', N'dbo', N'TABLE', N'orders', N'COLUMN', N'vehicle_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'承辦成交的業務代號（外鍵）', N'SCHEMA', N'dbo', N'TABLE', N'orders', N'COLUMN', N'salesperson_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'由哪一筆銷售商機轉換而來（外鍵，可為空值）', N'SCHEMA', N'dbo', N'TABLE', N'orders', N'COLUMN', N'opportunity_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'訂單簽署合約日期', N'SCHEMA', N'dbo', N'TABLE', N'orders', N'COLUMN', N'order_date';
EXECUTE sp_addextendedproperty N'MS_Description', N'最終合約約定成交車價', N'SCHEMA', N'dbo', N'TABLE', N'orders', N'COLUMN', N'deal_price';
EXECUTE sp_addextendedproperty N'MS_Description', N'合約已收定金/押金金額', N'SCHEMA', N'dbo', N'TABLE', N'orders', N'COLUMN', N'deposit_amount';
EXECUTE sp_addextendedproperty N'MS_Description', N'付款管道與模式（如：CASH:現金全額, LOAN:全額貸款、PARTIAL_LOAN:部分貸款）', N'SCHEMA', N'dbo', N'TABLE', N'orders', N'COLUMN', N'payment_method';
EXECUTE sp_addextendedproperty N'MS_Description', N'訂單履行狀態（PENDING:審核中, PROCESSING:過戶代辦中, COMPLETED:已交車結案, CANCELLED:解約）', N'SCHEMA', N'dbo', N'TABLE', N'orders', N'COLUMN', N'order_status';
EXECUTE sp_addextendedproperty N'MS_Description', N'正式點交過戶給客戶的日期', N'SCHEMA', N'dbo', N'TABLE', N'orders', N'COLUMN', N'delivery_date';
EXECUTE sp_addextendedproperty N'MS_Description', N'配件贈送、保固承諾等其他合約特約約定細項備註', N'SCHEMA', N'dbo', N'TABLE', N'orders', N'COLUMN', N'note';
EXECUTE sp_addextendedproperty N'MS_Description', N'建立時間', N'SCHEMA', N'dbo', N'TABLE', N'orders', N'COLUMN', N'created_at';
EXECUTE sp_addextendedproperty N'MS_Description', N'最後修改時間', N'SCHEMA', N'dbo', N'TABLE', N'orders', N'COLUMN', N'updated_at';
GO

-- 14. 銷售帳務應收管理表 (ACS)
CREATE TABLE [dbo].[accounting_sales] (
    [accounting_sales_seq] int NOT NULL IDENTITY(1,1),
    [accounting_sales_id]  AS (CAST('ACS' + RIGHT('000' + CONVERT([varchar](3), [accounting_sales_seq]), (3)) AS varchar(6))) PERSISTED NOT NULL,
    [order_id]             varchar(6) NOT NULL,
    [total_amount]         decimal(12,2) NOT NULL,
    [received_amount]      decimal(12,2) NOT NULL DEFAULT 0.00,
    [balance_due]          AS ([total_amount] - [received_amount]),
    [invoice_status]       varchar(20) NOT NULL DEFAULT 'UNPAID',
    [invoice_number]       varchar(30) NULL,
    [billing_date]         date NOT NULL,
    [due_date]             date NOT NULL,
    [paid_date]            date NULL,
    [finance_employee_id]  varchar(6) NOT NULL,
    [note]                 varchar(500) NULL,
    [created_at]           datetime NOT NULL DEFAULT GETDATE(),
    [updated_at]           datetime NOT NULL DEFAULT GETDATE(),
    PRIMARY KEY ([accounting_sales_id]),
    CONSTRAINT [uq_accounting_sales_order] UNIQUE ([order_id]),
    CONSTRAINT [fk_accounting_sales_order] FOREIGN KEY ([order_id]) REFERENCES [dbo].[orders]([order_id]),
    CONSTRAINT [fk_accounting_sales_finance] FOREIGN KEY ([finance_employee_id]) REFERENCES [dbo].[employees]([employee_id])
);
GO
EXECUTE sp_addextendedproperty N'MS_Description', N'財務應收帳款管理表（銷售端）', N'SCHEMA', N'dbo', N'TABLE', N'accounting_sales';
EXECUTE sp_addextendedproperty N'MS_Description', N'內部自增流水號', N'SCHEMA', N'dbo', N'TABLE', N'accounting_sales', N'COLUMN', N'accounting_sales_seq';
EXECUTE sp_addextendedproperty N'MS_Description', N'應收帳單號（計算欄位，格式如：ACS001）', N'SCHEMA', N'dbo', N'TABLE', N'accounting_sales', N'COLUMN', N'accounting_sales_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'關聯銷售訂單編號（外鍵，一對一關聯）', N'SCHEMA', N'dbo', N'TABLE', N'accounting_sales', N'COLUMN', N'order_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'帳單應收總金額（等於合約車價）', N'SCHEMA', N'dbo', N'TABLE', N'accounting_sales', N'COLUMN', N'total_amount';
EXECUTE sp_addextendedproperty N'MS_Description', N'目前已收到入帳的實收累計金額', N'SCHEMA', N'dbo', N'TABLE', N'accounting_sales', N'COLUMN', N'received_amount';
EXECUTE sp_addextendedproperty N'MS_Description', N'未付清尾款餘額（計算欄位，等於總額減實收）', N'SCHEMA', N'dbo', N'TABLE', N'accounting_sales', N'COLUMN', N'balance_due';
EXECUTE sp_addextendedproperty N'MS_Description', N'收款開票進度狀態（UNPAID:未付款, PARTIAL:部分付訖, PAID:全額付清）', N'SCHEMA', N'dbo', N'TABLE', N'accounting_sales', N'COLUMN', N'invoice_status';
EXECUTE sp_addextendedproperty N'MS_Description', N'開立的統一發票號碼', N'SCHEMA', N'dbo', N'TABLE', N'accounting_sales', N'COLUMN', N'invoice_number';
EXECUTE sp_addextendedproperty N'MS_Description', N'請款/入帳單開立日期', N'SCHEMA', N'dbo', N'TABLE', N'accounting_sales', N'COLUMN', N'billing_date';
EXECUTE sp_addextendedproperty N'MS_Description', N'合約付款截止寬限期限日', N'SCHEMA', N'dbo', N'TABLE', N'accounting_sales', N'COLUMN', N'due_date';
EXECUTE sp_addextendedproperty N'MS_Description', N'最後款項收清入帳的日期', N'SCHEMA', N'dbo', N'TABLE', N'accounting_sales', N'COLUMN', N'paid_date';
EXECUTE sp_addextendedproperty N'MS_Description', N'負責審核、核銷此筆帳款的財務會計人員工號（外鍵）', N'SCHEMA', N'dbo', N'TABLE', N'accounting_sales', N'COLUMN', N'finance_employee_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'出納或財務匯款備註（如匯款銀行與後五碼）', N'SCHEMA', N'dbo', N'TABLE', N'accounting_sales', N'COLUMN', N'note';
EXECUTE sp_addextendedproperty N'MS_Description', N'建立時間', N'SCHEMA', N'dbo', N'TABLE', N'accounting_sales', N'COLUMN', N'created_at';
EXECUTE sp_addextendedproperty N'MS_Description', N'修改更新時間', N'SCHEMA', N'dbo', N'TABLE', N'accounting_sales', N'COLUMN', N'updated_at';
GO

-- 15. 採購/整備帳務應付管理表 (ACP)
CREATE TABLE [dbo].[accounting_purchases] (
    [accounting_purchase_seq] int NOT NULL IDENTITY(1,1),
    [accounting_purchase_id]  AS (CAST('ACP' + RIGHT('000' + CONVERT([varchar](3), [accounting_purchase_seq]), (3)) AS varchar(6))) PERSISTED NOT NULL,
    [source_type]             varchar(20) NOT NULL,
    [procurement_id]          varchar(6) NULL,
    [maintenance_id]          varchar(6) NULL,
    [total_amount]            decimal(12,2) NOT NULL,
    [paid_amount]             decimal(12,2) NOT NULL DEFAULT 0.00,
    [balance_payable]         AS ([total_amount] - [paid_amount]),
    [payment_status]          varchar(20) NOT NULL DEFAULT 'UNPAID',
    [billing_date]            date NOT NULL,
    [due_date]                date NOT NULL,
    [paid_date]               date NULL,
    [finance_employee_id]     varchar(6) NOT NULL,
    [note]                    varchar(500) NULL,
    [created_at]              datetime NOT NULL DEFAULT GETDATE(),
    [updated_at]              datetime NOT NULL DEFAULT GETDATE(),
    PRIMARY KEY ([accounting_purchase_id]),
    CONSTRAINT [fk_accounting_purchases_procurement] FOREIGN KEY ([procurement_id]) REFERENCES [dbo].[procurements]([procurement_id]),
    CONSTRAINT [fk_accounting_purchases_maintenance] FOREIGN KEY ([maintenance_id]) REFERENCES [dbo].[vehicle_maintenance]([maintenance_id]),
    CONSTRAINT [fk_accounting_purchases_finance] FOREIGN KEY ([finance_employee_id]) REFERENCES [dbo].[employees]([employee_id]),
    CONSTRAINT [ck_accounting_purchases_source] CHECK (
        ([source_type]='PROCUREMENT' AND [procurement_id] IS NOT NULL AND [maintenance_id] IS NULL) OR 
        ([source_type]='MAINTENANCE' AND [maintenance_id] IS NOT NULL AND [procurement_id] IS NULL)
    )
);
GO
EXECUTE sp_addextendedproperty N'MS_Description', N'財務應付帳款與成本支出管理表（採購與整備端）', N'SCHEMA', N'dbo', N'TABLE', N'accounting_purchases';
EXECUTE sp_addextendedproperty N'MS_Description', N'內部自增流水號', N'SCHEMA', N'dbo', N'TABLE', N'accounting_purchases', N'COLUMN', N'accounting_purchase_seq';
EXECUTE sp_addextendedproperty N'MS_Description', N'應付支用單號（計算欄位，格式如：ACP001）', N'SCHEMA', N'dbo', N'TABLE', N'accounting_purchases', N'COLUMN', N'accounting_purchase_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'支出款項來源類型（PROCUREMENT:車輛買入款, MAINTENANCE:車輛委外整備修理費）', N'SCHEMA', N'dbo', N'TABLE', N'accounting_purchases', N'COLUMN', N'source_type';
EXECUTE sp_addextendedproperty N'MS_Description', N'關聯採購進貨單單號（外鍵，可為空值）', N'SCHEMA', N'dbo', N'TABLE', N'accounting_purchases', N'COLUMN', N'procurement_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'關聯車輛整備維修紀錄單號（外鍵，可為空值）', N'SCHEMA', N'dbo', N'TABLE', N'accounting_purchases', N'COLUMN', N'maintenance_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'該筆應付支出總金額', N'SCHEMA', N'dbo', N'TABLE', N'accounting_purchases', N'COLUMN', N'total_amount';
EXECUTE sp_addextendedproperty N'MS_Description', N'車行目前已經撥款放款出去的累計金額', N'SCHEMA', N'dbo', N'TABLE', N'accounting_purchases', N'COLUMN', N'paid_amount';
EXECUTE sp_addextendedproperty N'MS_Description', N'尚待支付的應付尾款餘額（計算欄位，等於總額減已付）', N'SCHEMA', N'dbo', N'TABLE', N'accounting_purchases', N'COLUMN', N'balance_payable';
EXECUTE sp_addextendedproperty N'MS_Description', N'撥款給付狀態（UNPAID:未付款、PARTIAL:部分付訖、PAID:全額付訖結案）', N'SCHEMA', N'dbo', N'TABLE', N'accounting_purchases', N'COLUMN', N'payment_status';
EXECUTE sp_addextendedproperty N'MS_Description', N'應付憑證/發票請款入帳日期', N'SCHEMA', N'dbo', N'TABLE', N'accounting_purchases', N'COLUMN', N'billing_date';
EXECUTE sp_addextendedproperty N'MS_Description', N'約定最晚應撥款給對方的到期日', N'SCHEMA', N'dbo', N'TABLE', N'accounting_purchases', N'COLUMN', N'due_date';
EXECUTE sp_addextendedproperty N'MS_Description', N'財務出納正式執行撥款放款的日期', N'SCHEMA', N'dbo', N'TABLE', N'accounting_purchases', N'COLUMN', N'paid_date';
EXECUTE sp_addextendedproperty N'MS_Description', N'審核此項成本放款的財務會計人員工號（外鍵）', N'SCHEMA', N'dbo', N'TABLE', N'accounting_purchases', N'COLUMN', N'finance_employee_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'付款細節或廠商匯款帳戶資訊備註', N'SCHEMA', N'dbo', N'TABLE', N'accounting_purchases', N'COLUMN', N'note';
EXECUTE sp_addextendedproperty N'MS_Description', N'建立時間', N'SCHEMA', N'dbo', N'TABLE', N'accounting_purchases', N'COLUMN', N'created_at';
EXECUTE sp_addextendedproperty N'MS_Description', N'資料修改更新時間', N'SCHEMA', N'dbo', N'TABLE', N'accounting_purchases', N'COLUMN', N'updated_at';
GO

-- 16. 文件與合約管理表 (DOC)
CREATE TABLE [dbo].[documents] (
    [document_seq]  int NOT NULL IDENTITY(1,1),
    [document_id]   AS (CAST('DOC' + RIGHT('000' + CONVERT([varchar](3), [document_seq]), (3)) AS varchar(6))) PERSISTED NOT NULL,
    [associated_type] varchar(20) NOT NULL,
    [vehicle_id]     varchar(6) NULL,
    [customer_id]    varchar(6) NULL,
    [order_id]       varchar(6) NULL,
    [procurement_id] varchar(6) NULL,
    [employee_id]    varchar(6) NOT NULL,
    [doc_type]       varchar(50) NOT NULL,
    [file_path]      varchar(255) NOT NULL,
    [note]           varchar(500) NULL,
    [created_at]     datetime NOT NULL DEFAULT GETDATE(),
    [updated_at]     datetime NOT NULL DEFAULT GETDATE(),
    PRIMARY KEY ([document_id]),
    CONSTRAINT [fk_documents_vehicle] FOREIGN KEY ([vehicle_id]) REFERENCES [dbo].[vehicles]([vehicle_id]),
    CONSTRAINT [fk_documents_customer] FOREIGN KEY ([customer_id]) REFERENCES [dbo].[customers]([customer_id]),
    CONSTRAINT [fk_documents_order] FOREIGN KEY ([order_id]) REFERENCES [dbo].[orders]([order_id]),
    CONSTRAINT [fk_documents_procurement] FOREIGN KEY ([procurement_id]) REFERENCES [dbo].[procurements]([procurement_id]),
    CONSTRAINT [fk_documents_employee] FOREIGN KEY ([employee_id]) REFERENCES [dbo].[employees]([employee_id])
);
GO
EXECUTE sp_addextendedproperty N'MS_Description', N'合約、證件影像與文件實體檔案路徑管理表', N'SCHEMA', N'dbo', N'TABLE', N'documents';
EXECUTE sp_addextendedproperty N'MS_Description', N'內部自增流水號', N'SCHEMA', N'dbo', N'TABLE', N'documents', N'COLUMN', N'document_seq';
EXECUTE sp_addextendedproperty N'MS_Description', N'文件管理編號（計算欄位，格式如：DOC001）', N'SCHEMA', N'dbo', N'TABLE', N'documents', N'COLUMN', N'document_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'關聯模組類型（VEHICLE:車輛相關、CUSTOMER:客戶相關、ORDER:銷售訂單合約、PROCUREMENT:進貨採購合約）', N'SCHEMA', N'dbo', N'TABLE', N'documents', N'COLUMN', N'associated_type';
EXECUTE sp_addextendedproperty N'MS_Description', N'若為車輛關聯，對應的車輛編號（外鍵）', N'SCHEMA', N'dbo', N'TABLE', N'documents', N'COLUMN', N'vehicle_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'若為客戶關聯，對應的客戶編號（外鍵）', N'SCHEMA', N'dbo', N'TABLE', N'documents', N'COLUMN', N'customer_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'若為訂單關聯，對應的銷售訂單編號（外鍵）', N'SCHEMA', N'dbo', N'TABLE', N'documents', N'COLUMN', N'order_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'若為進貨關聯，對應的採購單編號（外鍵）', N'SCHEMA', N'dbo', N'TABLE', N'documents', N'COLUMN', N'procurement_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'負責上傳、經手或審核此文件的員工工號（外鍵）', N'SCHEMA', N'dbo', N'TABLE', N'documents', N'COLUMN', N'employee_id';
EXECUTE sp_addextendedproperty N'MS_Description', N'文件種類細分（如：SALES_CONTRACT:銷售合約、ID_CARD:身分證影本、TITLE_DEED:行照/過戶書規費單）', N'SCHEMA', N'dbo', N'TABLE', N'documents', N'COLUMN', N'doc_type';
EXECUTE sp_addextendedproperty N'MS_Description', N'伺服器實體檔案儲存路徑（或雲端儲存槽網址 URL）', N'SCHEMA', N'dbo', N'TABLE', N'documents', N'COLUMN', N'file_path';
EXECUTE sp_addextendedproperty N'MS_Description', N'合約備忘錄或其他說明', N'SCHEMA', N'dbo', N'TABLE', N'documents', N'COLUMN', N'note';
EXECUTE sp_addextendedproperty N'MS_Description', N'檔案上傳建立時間', N'SCHEMA', N'dbo', N'TABLE', N'documents', N'COLUMN', N'created_at';
EXECUTE sp_addextendedproperty N'MS_Description', N'文件最後修改異動時間', N'SCHEMA', N'dbo', N'TABLE', N'documents', N'COLUMN', N'updated_at';
GO