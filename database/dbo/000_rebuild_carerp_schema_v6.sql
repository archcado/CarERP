    /* ============================================================================
   CarERP Schema V6 aligned master DDL

   V6 核心修正：
   1. dbo.vehicles.price 正式更名為 dbo.vehicles.suggested_price。
   2. suggested_price 為 DECIMAL(12,0) NOT NULL，並限制不得小於 0。
   3. 所有新台幣金額欄位統一使用 DECIMAL(12,0)，不保留小數。
   4. 維持 33 張資料表與 10 個 View，不將 Demo Seed 混入 Schema DDL。
   5. 已依 010_sales_demo_seed.sql 的 INSERT 欄位進行相容性檢查。
   6. 建議執行順序：
      - 000_rebuild_carerp_schema_v6.sql
      - 010_sales_demo_seed.sql
      - 015_vehicle_demo_seed_v6.sql
      - 其他 Order／Accounting Demo Seed

   整併原則：
   1. 同名資料表以 *_v3.sql 定義為唯一正式版本。
   2. 舊版業務表不重複建立。
   3. 核心表的鍵值型別配合跨模組外鍵需求：
      - employee/customer/vehicle/salesperson/opportunity：VARCHAR(6)
      - order：VARCHAR(6)
      - procurement/maintenance：VARCHAR(12)
   4. 結尾執行外鍵、欄位型別、價格欄位與物件數量驗證；驗證失敗即 THROW。
   ============================================================================ */

USE [master];
GO

IF DB_ID(N'CarERP') IS NOT NULL
BEGIN
    ALTER DATABASE [CarERP] SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE [CarERP];
END;
GO

CREATE DATABASE [CarERP];
GO

ALTER DATABASE [CarERP] SET MULTI_USER;
GO

USE [CarERP];
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;
GO


/* ============================================================
   01. 權限角色字典
   ============================================================ */
CREATE TABLE [dbo].[roles] (
    [role_id] TINYINT IDENTITY(1,1) NOT NULL,
    [role_code] VARCHAR(30) NOT NULL,
    [role_name] NVARCHAR(50) NOT NULL,
    [description] NVARCHAR(200) NULL,
    [is_active] BIT NOT NULL CONSTRAINT [df_roles_is_active] DEFAULT ((1)),
    [created_at] DATETIME2(0) NOT NULL CONSTRAINT [df_roles_created_at] DEFAULT (SYSDATETIME()),
    CONSTRAINT [pk_roles] PRIMARY KEY CLUSTERED ([role_id]),
    CONSTRAINT [uq_roles_role_code] UNIQUE ([role_code]),
    CONSTRAINT [uq_roles_role_name] UNIQUE ([role_name])
);
GO

INSERT INTO [dbo].[roles] ([role_code], [role_name], [description]) VALUES
('ADMIN', N'系統管理員', N'系統與帳號管理權限'),
('ACCOUNTING', N'會計人員', N'帳務與財務作業權限'),
('SALES', N'業務人員', N'客戶、商機與銷售作業權限');
GO


/* ==================== 02_employee_positions ==================== */
CREATE TABLE [dbo].[employee_positions] (
    [position_id]   TINYINT       IDENTITY (1, 1) NOT NULL,
    [position_name] VARCHAR (50)  NOT NULL,
    [description]   VARCHAR (200) NULL,
    PRIMARY KEY CLUSTERED ([position_id] ASC),
    CONSTRAINT [uq_position_name] UNIQUE NONCLUSTERED ([position_name] ASC)
);


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'職位職責描述', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employee_positions', @level2type = N'COLUMN', @level2name = N'description';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'職位流水號 ID', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employee_positions', @level2type = N'COLUMN', @level2name = N'position_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'職位名稱（如：銷售經理、財務、維修技師）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employee_positions', @level2type = N'COLUMN', @level2name = N'position_name';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'員工職位字典表', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employee_positions';


GO


/* ==================== 03_employees ==================== */
CREATE TABLE [dbo].[employees] (
    [employee_seq]      INT           IDENTITY (1, 1) NOT NULL,
    [employee_id]       AS            (CONVERT([varchar](6),'EMP'+right('000'+CONVERT([varchar](3),[employee_seq]),(3)))) PERSISTED NOT NULL,
    [employee_name]     VARCHAR (50)  NOT NULL,
    [national_id]       CHAR (10)     NOT NULL,
    [employee_phone]    VARCHAR (20)  NULL,
    [employee_email]    VARCHAR (100) NULL,
    [position_id]       TINYINT       NOT NULL,
    [employment_status] VARCHAR (20)  DEFAULT ('ACTIVE') NOT NULL,
    [note]              VARCHAR (500) NULL,
    [created_at]        DATETIME      DEFAULT (getdate()) NOT NULL,
    [updated_at]        DATETIME      DEFAULT (getdate()) NOT NULL,
    PRIMARY KEY CLUSTERED ([employee_id] ASC),
    CONSTRAINT [fk_employees_position] FOREIGN KEY ([position_id]) REFERENCES [dbo].[employee_positions] ([position_id]),
    CONSTRAINT [uq_employees_email] UNIQUE NONCLUSTERED ([employee_email] ASC),
    CONSTRAINT [uq_employees_national_id] UNIQUE NONCLUSTERED ([national_id] ASC)
);


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'啟用狀態', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employees', @level2type = N'COLUMN', @level2name = N'employment_status';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'聯絡電話', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employees', @level2type = N'COLUMN', @level2name = N'employee_phone';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'員工工號（計算欄位，格式如：EMP001）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employees', @level2type = N'COLUMN', @level2name = N'employee_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'資料最後更新時間', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employees', @level2type = N'COLUMN', @level2name = N'updated_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'內部自增流水號', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employees', @level2type = N'COLUMN', @level2name = N'employee_seq';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'身分證字號', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employees', @level2type = N'COLUMN', @level2name = N'national_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'建立時間', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employees', @level2type = N'COLUMN', @level2name = N'created_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'職位對應 ID', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employees', @level2type = N'COLUMN', @level2name = N'position_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'備註欄位', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employees', @level2type = N'COLUMN', @level2name = N'note';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'員工主檔表', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employees';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'電子郵件信箱', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employees', @level2type = N'COLUMN', @level2name = N'employee_email';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'員工真實姓名', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employees', @level2type = N'COLUMN', @level2name = N'employee_name';


GO


/* ============================================================
   04. 使用者帳號
   password 欄位目前保留 VARCHAR(255)，可存放明文或 BCrypt 雜湊；
   正式環境建議僅存 BCrypt 雜湊。
   ============================================================ */
CREATE TABLE [dbo].[user_accounts] (
    [user_id] BIGINT IDENTITY(1,1) NOT NULL,
    [employee_id] VARCHAR(6) NOT NULL,
    [account] VARCHAR(100) NOT NULL,
    [password] VARCHAR(255) NOT NULL,
    [role_id] TINYINT NOT NULL,
    [is_active] BIT NOT NULL CONSTRAINT [df_user_accounts_is_active] DEFAULT ((1)),
    [last_login_at] DATETIME2(0) NULL,
    [created_at] DATETIME2(0) NOT NULL CONSTRAINT [df_user_accounts_created_at] DEFAULT (SYSDATETIME()),
    [updated_at] DATETIME2(0) NOT NULL CONSTRAINT [df_user_accounts_updated_at] DEFAULT (SYSDATETIME()),
    CONSTRAINT [pk_user_accounts] PRIMARY KEY CLUSTERED ([user_id]),
    CONSTRAINT [uq_user_accounts_employee] UNIQUE ([employee_id]),
    CONSTRAINT [uq_user_accounts_account] UNIQUE ([account]),
    CONSTRAINT [fk_user_accounts_employee] FOREIGN KEY ([employee_id]) REFERENCES [dbo].[employees]([employee_id]),
    CONSTRAINT [fk_user_accounts_role] FOREIGN KEY ([role_id]) REFERENCES [dbo].[roles]([role_id])
);
GO

CREATE TABLE [dbo].[password_reset_codes] (
    [reset_id] BIGINT IDENTITY(1,1) NOT NULL,
    [user_id] BIGINT NOT NULL,
    [code_hash] VARCHAR(255) NOT NULL,
    [expires_at] DATETIME2(0) NOT NULL,
    [attempt_count] INT NOT NULL CONSTRAINT [df_password_reset_codes_attempt_count] DEFAULT ((0)),
    [last_sent_at] DATETIME2(0) NOT NULL,
    [used_at] DATETIME2(0) NULL,
    [created_at] DATETIME2(0) NOT NULL CONSTRAINT [df_password_reset_codes_created_at] DEFAULT (SYSDATETIME()),
    CONSTRAINT [pk_password_reset_codes] PRIMARY KEY CLUSTERED ([reset_id]),
    CONSTRAINT [fk_password_reset_codes_user] FOREIGN KEY ([user_id]) REFERENCES [dbo].[user_accounts]([user_id]),
    CONSTRAINT [ck_password_reset_codes_attempt_count] CHECK ([attempt_count] >= 0)
);
CREATE INDEX [ix_password_reset_codes_user_latest]
    ON [dbo].[password_reset_codes] ([user_id], [reset_id] DESC);
GO


/* ==================== 05_vehicles ==================== */
CREATE TABLE [dbo].[vehicles] (
    [vehicle_seq]      INT           IDENTITY (1, 1) NOT NULL,
    [vehicle_id]       AS            (CONVERT([varchar](6),'VEH'+right('000'+CONVERT([varchar](3),[vehicle_seq]),(3)))) PERSISTED NOT NULL,
    [vin]              VARCHAR (17)  NOT NULL,
    [license_plate]    VARCHAR (15)  NULL,
    [brand]            VARCHAR (50)  NOT NULL,
    [model_name]       VARCHAR (50)  NOT NULL,
    [manufacture_year] SMALLINT      NOT NULL,
    [color]            VARCHAR (20)  NULL,
    [displacement]     INT           NULL,
    [mileage]          INT           DEFAULT ((0)) NOT NULL,
    [current_status]   VARCHAR (30)  DEFAULT ('STOCK') NOT NULL,
    [note]             VARCHAR (500) NULL,
    [created_at]       DATETIME      DEFAULT (getdate()) NOT NULL,
    [updated_at]       DATETIME      DEFAULT (getdate()) NOT NULL,
    [suggested_price]  DECIMAL(12,0) NOT NULL,
    PRIMARY KEY CLUSTERED ([vehicle_id] ASC),
    CONSTRAINT [uq_vehicles_vin] UNIQUE NONCLUSTERED ([vin] ASC),
    CONSTRAINT [ck_vehicles_suggested_price]
        CHECK ([suggested_price] >= 0)
);


GO

ALTER TABLE dbo.vehicles
ADD fuel_type VARCHAR(20) NULL;
GO

ALTER TABLE dbo.vehicles
ADD certification_status VARCHAR(30) NOT NULL
    CONSTRAINT DF_vehicles_certification_status
    DEFAULT ('UNCERTIFIED');
GO

ALTER TABLE dbo.vehicles
ADD CONSTRAINT CK_vehicles_fuel_type
CHECK (
    fuel_type IN (
        'GASOLINE',
        'DIESEL',
        'HYBRID',
        'PHEV',
        'EV'
    )
    OR fuel_type IS NULL
);
GO

ALTER TABLE dbo.vehicles
ADD CONSTRAINT CK_vehicles_certification_status
CHECK (
    certification_status IN (
        'CERTIFIED',
        'UNCERTIFIED',
        'PENDING'
    )
);
GO

ALTER TABLE vehicles
ADD purchase_price DECIMAL(12,0) NOT NULL
CONSTRAINT DF_vehicles_purchase_price DEFAULT(0);

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'燃料類型（GASOLINE:汽油、DIESEL:柴油、HYBRID:油電、PHEV:插電式油電、EV:純電）',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'vehicles',
    @level2type = N'COLUMN',
    @level2name = N'fuel_type';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'車輛認證狀態（CERTIFIED:已認證、UNCERTIFIED:未認證、PENDING:待認證）',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'vehicles',
    @level2type = N'COLUMN',
    @level2name = N'certification_status';
GO

EXECUTE sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'車輛建議售價，供車籍管理、車輛展示與業務報價參考',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'vehicles',
    @level2type = N'COLUMN',
    @level2name = N'suggested_price';
GO


EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'備註（如車況重大瑕疵說明）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicles', @level2type = N'COLUMN', @level2name = N'note';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'排氣量 (cc)', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicles', @level2type = N'COLUMN', @level2name = N'displacement';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'車型名稱/規格', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicles', @level2type = N'COLUMN', @level2name = N'model_name';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'內部自增流水號', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicles', @level2type = N'COLUMN', @level2name = N'vehicle_seq';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'車牌號碼', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicles', @level2type = N'COLUMN', @level2name = N'license_plate';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'車輛庫存與規格主檔表', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicles';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'目前行駛里程數', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicles', @level2type = N'COLUMN', @level2name = N'mileage';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'出廠年份', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicles', @level2type = N'COLUMN', @level2name = N'manufacture_year';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'車輛編號（計算欄位，格式如：VEH001）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicles', @level2type = N'COLUMN', @level2name = N'vehicle_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'資料入庫建立時間', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicles', @level2type = N'COLUMN', @level2name = N'created_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'車身號碼 (VIN)', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicles', @level2type = N'COLUMN', @level2name = N'vin';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'當前車況狀態（STOCK:在庫, PREPARING:整備中, SOLD:已售出）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicles', @level2type = N'COLUMN', @level2name = N'current_status';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'車色', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicles', @level2type = N'COLUMN', @level2name = N'color';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'最後更新時間', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicles', @level2type = N'COLUMN', @level2name = N'updated_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'汽車品牌', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicles', @level2type = N'COLUMN', @level2name = N'brand';


GO
-- USE CarERP 已由總檔統一處理
GO
-- 原始檔測試查詢已移除


/* ==================== 05A_vehicle_images ==================== */
CREATE TABLE [dbo].[vehicle_images] (
    [image_id] BIGINT IDENTITY(1,1) NOT NULL,
    [vehicle_id] VARCHAR(6) NOT NULL,
    [image_url] NVARCHAR(500) NOT NULL,
    [is_main] BIT NOT NULL
        CONSTRAINT [df_vehicle_images_is_main] DEFAULT ((0)),
    [display_order] INT NOT NULL
        CONSTRAINT [df_vehicle_images_display_order] DEFAULT ((0)),
    [created_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_vehicle_images_created_at] DEFAULT (SYSDATETIME()),
    CONSTRAINT [pk_vehicle_images]
        PRIMARY KEY CLUSTERED ([image_id]),
    CONSTRAINT [fk_vehicle_images_vehicle]
        FOREIGN KEY ([vehicle_id])
        REFERENCES [dbo].[vehicles] ([vehicle_id]),
    CONSTRAINT [ck_vehicle_images_display_order]
        CHECK ([display_order] >= 0)
);
GO

CREATE INDEX [ix_vehicle_images_vehicle_order]
ON [dbo].[vehicle_images] ([vehicle_id], [display_order], [image_id]);
GO

-- 每輛車最多只能有一張主圖。
CREATE UNIQUE INDEX [uq_vehicle_images_main]
ON [dbo].[vehicle_images] ([vehicle_id])
WHERE [is_main] = 1;
GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'車輛圖片資料表，一輛車可對應多張圖片', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicle_images';
GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'關聯車輛編號（外鍵）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicle_images', @level2type = N'COLUMN', @level2name = N'vehicle_id';
GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'圖片儲存位置或公開存取網址', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicle_images', @level2type = N'COLUMN', @level2name = N'image_url';
GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'是否為車輛主圖；每輛車最多一張主圖', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicle_images', @level2type = N'COLUMN', @level2name = N'is_main';
GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'圖片顯示順序，數值越小越優先', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicle_images', @level2type = N'COLUMN', @level2name = N'display_order';
GO


/* ==================== 06_salespersons ==================== */
-- =====================================================================
-- 檔案：040_create_salespersons_v3.sql
-- 版本：Schema v3（正式整合版本）
-- 資料庫：CarERP（SQL Server）
-- 原始依據：智富車庫 ERP 原版 Schema + 既有銷售模組資料模型
-- 整合原則：保留既有業務流程，依 v3 模組路徑與共用資料邊界整理
-- 注意：本檔不是憑空建立；欄位與關聯均由既有 SQL 整合而來
-- =====================================================================
-- USE CarERP 已由總檔統一處理
GO

SET NOCOUNT ON;
GO

IF OBJECT_ID(N'dbo.employees', N'U') IS NULL
BEGIN
    THROW 50020, 'Missing dependency: dbo.employees. Run 010_create_employees_v3.sql first.', 1;
END;
GO

IF OBJECT_ID(N'dbo.salespersons', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[salespersons] (
        [salesperson_seq]          INT           IDENTITY (1, 1) NOT NULL,
        [salesperson_id]           AS (
            CONVERT(
                VARCHAR(6),
                'S' + RIGHT('000' + CONVERT(VARCHAR(3), [salesperson_seq]), 3)
            )
        ) PERSISTED NOT NULL,
        [employee_id]              VARCHAR(6)    NOT NULL,
        [max_active_opportunities] INT           NULL,
        [accepting_assignments]    BIT           NOT NULL
            CONSTRAINT [df_salespersons_accepting_assignments] DEFAULT ((1)),
        [note]                     NVARCHAR(500) NULL,
        [created_at]               DATETIME2(0)  NOT NULL
            CONSTRAINT [df_salespersons_created_at] DEFAULT (SYSDATETIME()),
        [updated_at]               DATETIME2(0)  NOT NULL
            CONSTRAINT [df_salespersons_updated_at] DEFAULT (SYSDATETIME()),
        CONSTRAINT [pk_salespersons]
            PRIMARY KEY CLUSTERED ([salesperson_id] ASC),
        CONSTRAINT [fk_salespersons_employee]
            FOREIGN KEY ([employee_id])
            REFERENCES [dbo].[employees] ([employee_id]),
        CONSTRAINT [uq_salespersons_employee]
            UNIQUE NONCLUSTERED ([employee_id] ASC),
        CONSTRAINT [ck_salespersons_max_active_opportunities]
            CHECK (
                [max_active_opportunities] IS NULL
                OR [max_active_opportunities] >= 0
            )
    );
END;
GO

IF OBJECT_ID(N'dbo.salespersons', N'U') IS NOT NULL
AND (
    COL_LENGTH(N'dbo.salespersons', N'salesperson_id') IS NULL
    OR COL_LENGTH(N'dbo.salespersons', N'employee_id') IS NULL
)
BEGIN
    THROW 50021, 'dbo.salespersons exists but required columns are missing.', 1;
END;
GO

IF OBJECT_ID(N'dbo.fk_salespersons_employee', N'F') IS NULL
BEGIN
    ALTER TABLE [dbo].[salespersons] WITH CHECK
        ADD CONSTRAINT [fk_salespersons_employee]
        FOREIGN KEY ([employee_id])
        REFERENCES [dbo].[employees] ([employee_id]);
END;
GO

IF OBJECT_ID(N'dbo.ck_salespersons_max_active_opportunities', N'C') IS NULL
BEGIN
    ALTER TABLE [dbo].[salespersons] WITH CHECK
        ADD CONSTRAINT [ck_salespersons_max_active_opportunities]
        CHECK (
            [max_active_opportunities] IS NULL
            OR [max_active_opportunities] >= 0
        );
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.salespersons')
      AND name = N'uq_salespersons_employee'
)
BEGIN
    CREATE UNIQUE INDEX [uq_salespersons_employee]
    ON [dbo].[salespersons] ([employee_id]);
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.salespersons')
      AND name = N'ix_salespersons_assignment_availability'
)
BEGIN
    CREATE INDEX [ix_salespersons_assignment_availability]
    ON [dbo].[salespersons] ([accepting_assignments], [salesperson_id]);
END;
GO


/* ============================================================
   07. 客戶狀態與來源字典
   ============================================================ */
CREATE TABLE [dbo].[customer_statuses] (
    [customer_status_id] TINYINT IDENTITY(1,1) NOT NULL,
    [status_name] VARCHAR(50) NOT NULL,
    [description] VARCHAR(200) NULL,
    [is_active] BIT NOT NULL CONSTRAINT [df_customer_statuses_is_active] DEFAULT ((1)),
    CONSTRAINT [pk_customer_statuses] PRIMARY KEY CLUSTERED ([customer_status_id]),
    CONSTRAINT [uq_customer_statuses_status_name] UNIQUE ([status_name])
);
GO

CREATE TABLE [dbo].[customer_sources] (
    [source_id] TINYINT IDENTITY(1,1) NOT NULL,
    [source_name] VARCHAR(50) NOT NULL,
    [description] VARCHAR(200) NULL,
    [is_active] BIT NOT NULL CONSTRAINT [df_customer_sources_is_active] DEFAULT ((1)),
    CONSTRAINT [pk_customer_sources] PRIMARY KEY CLUSTERED ([source_id]),
    CONSTRAINT [uq_customer_sources_source_name] UNIQUE ([source_name])
);
GO

INSERT INTO [dbo].[customer_statuses] ([status_name], [description]) VALUES
('NEW', '新客戶'), ('FOLLOWING', '持續追蹤'), ('DEAL', '已成交'), ('INACTIVE', '暫停往來');
GO

INSERT INTO [dbo].[customer_sources] ([source_name], [description]) VALUES
('officialWebsite', '官方網站'),
('googleSearch', 'Google 搜尋'),
('facebook', 'Facebook'),
('instagram', 'Instagram'),
('lineOfficial', 'LINE 官方帳號'),
('walkIn', '門市來客'),
('customerReferral', '客戶轉介'),
('event', '活動名單'),
('other', '其他'),
('auto8891', '8891 汽車平台'),
('sumPlatform', 'SUM 汽車平台'),
('hotPlatform', 'HOT 大聯盟'),
('phoneInquiry', '電話來詢');
GO


/* ==================== 08_sales_dictionaries ==================== */
-- =====================================================================
-- 檔案：060_create_sales_dictionaries_v3.sql
-- 版本：Schema v3（正式整合版本）
-- 資料庫：CarERP（SQL Server）
-- 原始依據：智富車庫 ERP 原版 Schema + 既有銷售模組資料模型
-- 整合原則：保留既有業務流程，依 v3 模組路徑與共用資料邊界整理
-- 注意：本檔不是憑空建立；欄位與關聯均由既有 SQL 整合而來
-- =====================================================================

-- ============================================================================
-- 檔案名稱：060_create_sales_dictionaries_v3.sql
-- 資料庫：SQL Server
-- 模組：業務流程／共用字典
--
-- 用途：
--   集中建立業務模組會使用的代碼型字典表與初始資料。
--
-- 包含字典：
--   1. sales_stages：六階段銷售漏斗。
--   2. opportunity_statuses：商機進行中、成交、流失、取消。
--   3. activity_types：電話、訊息、到店、試乘、報價等互動類型。
--   4. assignment_sources：主管指派、自動分配、手動調整、資料轉移。
--   5. lost_reasons：商機流失原因。
--   6. follow_up_statuses：追蹤工作的安排、完成、取消狀態。
--   7. follow_up_priorities：一般、高、緊急。
--
-- 前端相容：
--   所有 code 均沿用 sales-dictionaries.json 的 camelCase 代碼，
--   避免前端與後端使用兩套不同字典值。
--
-- MERGE 說明：
--   MERGE 用於重複執行 seed script 時更新既有顯示名稱並補上缺漏資料。
--   本檔不負責刪除舊代碼，以避免破壞已存在的外鍵資料。
-- ============================================================================

-- 六階段銷售漏斗字典。
CREATE TABLE [dbo].[sales_stages] (
    [stage_code]  VARCHAR(40)  NOT NULL,
    [stage_name]  NVARCHAR(50) NOT NULL,
    [sort_order]  TINYINT      NOT NULL,
    [is_active]   BIT          NOT NULL
        CONSTRAINT [df_sales_stages_is_active] DEFAULT ((1)),

    CONSTRAINT [pk_sales_stages]
        PRIMARY KEY CLUSTERED ([stage_code] ASC),

    CONSTRAINT [uq_sales_stages_name]
        UNIQUE NONCLUSTERED ([stage_name] ASC),

    CONSTRAINT [uq_sales_stages_sort_order]
        UNIQUE NONCLUSTERED ([sort_order] ASC)
);
GO

-- 商機結果字典，與漏斗階段分開管理。
CREATE TABLE [dbo].[opportunity_statuses] (
    [status_code] VARCHAR(20)  NOT NULL,
    [status_name] NVARCHAR(50) NOT NULL,

    CONSTRAINT [pk_opportunity_statuses]
        PRIMARY KEY CLUSTERED ([status_code] ASC),

    CONSTRAINT [uq_opportunity_statuses_name]
        UNIQUE NONCLUSTERED ([status_name] ASC)
);
GO

-- 客戶互動與追蹤工作共用的活動類型字典。
CREATE TABLE [dbo].[activity_types] (
    [activity_type_code] VARCHAR(30)  NOT NULL,
    [activity_type_name] NVARCHAR(50) NOT NULL,
    [is_active]          BIT          NOT NULL
        CONSTRAINT [df_activity_types_is_active] DEFAULT ((1)),

    CONSTRAINT [pk_activity_types]
        PRIMARY KEY CLUSTERED ([activity_type_code] ASC),

    CONSTRAINT [uq_activity_types_name]
        UNIQUE NONCLUSTERED ([activity_type_name] ASC)
);
GO

-- 客戶分配來源字典，用於稽核分配是由主管、系統或人工產生。
CREATE TABLE [dbo].[assignment_sources] (
    [assignment_source_code] VARCHAR(30)  NOT NULL,
    [assignment_source_name] NVARCHAR(50) NOT NULL,

    CONSTRAINT [pk_assignment_sources]
        PRIMARY KEY CLUSTERED ([assignment_source_code] ASC),

    CONSTRAINT [uq_assignment_sources_name]
        UNIQUE NONCLUSTERED ([assignment_source_name] ASC)
);
GO

-- 商機流失原因字典，供漏斗流失分析使用。
CREATE TABLE [dbo].[lost_reasons] (
    [lost_reason_code] VARCHAR(30)  NOT NULL,
    [lost_reason_name] NVARCHAR(50) NOT NULL,
    [is_active]        BIT          NOT NULL
        CONSTRAINT [df_lost_reasons_is_active] DEFAULT ((1)),

    CONSTRAINT [pk_lost_reasons]
        PRIMARY KEY CLUSTERED ([lost_reason_code] ASC),

    CONSTRAINT [uq_lost_reasons_name]
        UNIQUE NONCLUSTERED ([lost_reason_name] ASC)
);
GO

-- 追蹤工作生命週期狀態字典。
CREATE TABLE [dbo].[follow_up_statuses] (
    [follow_up_status_code] VARCHAR(20)  NOT NULL,
    [follow_up_status_name] NVARCHAR(50) NOT NULL,

    CONSTRAINT [pk_follow_up_statuses]
        PRIMARY KEY CLUSTERED ([follow_up_status_code] ASC),

    CONSTRAINT [uq_follow_up_statuses_name]
        UNIQUE NONCLUSTERED ([follow_up_status_name] ASC)
);
GO

-- 追蹤工作優先度字典。
CREATE TABLE [dbo].[follow_up_priorities] (
    [priority_code] VARCHAR(20)  NOT NULL,
    [priority_name] NVARCHAR(50) NOT NULL,
    [sort_order]    TINYINT      NOT NULL,

    CONSTRAINT [pk_follow_up_priorities]
        PRIMARY KEY CLUSTERED ([priority_code] ASC),

    CONSTRAINT [uq_follow_up_priorities_name]
        UNIQUE NONCLUSTERED ([priority_name] ASC),

    CONSTRAINT [uq_follow_up_priorities_order]
        UNIQUE NONCLUSTERED ([sort_order] ASC)
);
GO

-- 初始化六個前端既定漏斗階段。
MERGE [dbo].[sales_stages] AS target
USING (
    VALUES
        ('assignedCustomer',          N'已分配客戶', 1),
        ('requirementConfirmed',      N'需求已確認', 2),
        ('storeExperienceCompleted',  N'已到店體驗', 3),
        ('quotationSent',             N'報價已送出', 4),
        ('contractSigned',            N'合約已簽署', 5),
        ('dealCompleted',             N'交易已完成', 6)
) AS source ([stage_code], [stage_name], [sort_order])
ON target.[stage_code] = source.[stage_code]
WHEN MATCHED THEN
    UPDATE SET
        target.[stage_name] = source.[stage_name],
        target.[sort_order] = source.[sort_order],
        target.[is_active] = 1
WHEN NOT MATCHED THEN
    INSERT ([stage_code], [stage_name], [sort_order], [is_active])
    VALUES (source.[stage_code], source.[stage_name], source.[sort_order], 1);
GO

-- 初始化商機狀態。
MERGE [dbo].[opportunity_statuses] AS target
USING (
    VALUES
        ('open',      N'進行中'),
        ('won',       N'已成交'),
        ('lost',      N'已流失'),
        ('cancelled', N'已取消')
) AS source ([status_code], [status_name])
ON target.[status_code] = source.[status_code]
WHEN MATCHED THEN
    UPDATE SET target.[status_name] = source.[status_name]
WHEN NOT MATCHED THEN
    INSERT ([status_code], [status_name])
    VALUES (source.[status_code], source.[status_name]);
GO

-- 初始化活動類型。
MERGE [dbo].[activity_types] AS target
USING (
    VALUES
        ('phoneCall',          N'電話聯絡'),
        ('message',            N'訊息聯繫'),
        ('vehicleViewing',     N'到店看車'),
        ('testDrive',          N'試乘'),
        ('quotation',          N'報價'),
        ('contractDiscussion', N'合約討論'),
        ('followUp',           N'追蹤')
) AS source ([activity_type_code], [activity_type_name])
ON target.[activity_type_code] = source.[activity_type_code]
WHEN MATCHED THEN
    UPDATE SET
        target.[activity_type_name] = source.[activity_type_name],
        target.[is_active] = 1
WHEN NOT MATCHED THEN
    INSERT ([activity_type_code], [activity_type_name], [is_active])
    VALUES (source.[activity_type_code], source.[activity_type_name], 1);
GO

-- 初始化客戶分配來源。
MERGE [dbo].[assignment_sources] AS target
USING (
    VALUES
        ('manager',          N'主管指派'),
        ('autoLoadBalance',  N'自動負載分配'),
        ('manualAdjust',     N'手動調整'),
        ('systemMigration',  N'系統轉移')
) AS source ([assignment_source_code], [assignment_source_name])
ON target.[assignment_source_code] = source.[assignment_source_code]
WHEN MATCHED THEN
    UPDATE SET target.[assignment_source_name] = source.[assignment_source_name]
WHEN NOT MATCHED THEN
    INSERT ([assignment_source_code], [assignment_source_name])
    VALUES (source.[assignment_source_code], source.[assignment_source_name]);
GO

-- 初始化流失原因。
MERGE [dbo].[lost_reasons] AS target
USING (
    VALUES
        ('budget',        N'預算不足'),
        ('timeline',      N'購買時程不符'),
        ('competing',     N'競品比較中'),
        ('interest',      N'客戶興趣不足'),
        ('priceTooHigh',  N'價格因素'),
        ('competitorWon', N'競品成交')
) AS source ([lost_reason_code], [lost_reason_name])
ON target.[lost_reason_code] = source.[lost_reason_code]
WHEN MATCHED THEN
    UPDATE SET
        target.[lost_reason_name] = source.[lost_reason_name],
        target.[is_active] = 1
WHEN NOT MATCHED THEN
    INSERT ([lost_reason_code], [lost_reason_name], [is_active])
    VALUES (source.[lost_reason_code], source.[lost_reason_name], 1);
GO

-- 初始化追蹤狀態；今日與逾期由日期動態計算，不寫入字典。
MERGE [dbo].[follow_up_statuses] AS target
USING (
    VALUES
        ('scheduled', N'已安排'),
        ('completed', N'已完成'),
        ('cancelled', N'已取消')
) AS source ([follow_up_status_code], [follow_up_status_name])
ON target.[follow_up_status_code] = source.[follow_up_status_code]
WHEN MATCHED THEN
    UPDATE SET target.[follow_up_status_name] = source.[follow_up_status_name]
WHEN NOT MATCHED THEN
    INSERT ([follow_up_status_code], [follow_up_status_name])
    VALUES (source.[follow_up_status_code], source.[follow_up_status_name]);
GO

-- 初始化追蹤優先度。
MERGE [dbo].[follow_up_priorities] AS target
USING (
    VALUES
        ('normal', N'一般', 1),
        ('high',   N'高',   2),
        ('urgent', N'緊急', 3)
) AS source ([priority_code], [priority_name], [sort_order])
ON target.[priority_code] = source.[priority_code]
WHEN MATCHED THEN
    UPDATE SET
        target.[priority_name] = source.[priority_name],
        target.[sort_order] = source.[sort_order]
WHEN NOT MATCHED THEN
    INSERT ([priority_code], [priority_name], [sort_order])
    VALUES (source.[priority_code], source.[priority_name], source.[sort_order]);
GO


/* ==================== 09_customers ==================== */
CREATE TABLE [dbo].[customers] (
    [customer_seq] INT IDENTITY(1, 1) NOT NULL,

    [customer_id] AS (
        CONVERT(
            VARCHAR(6),
            'CUS' + RIGHT(
                '000' + CONVERT(VARCHAR(3), [customer_seq]),
                3
            )
        )
    ) PERSISTED NOT NULL,

    [customer_name] VARCHAR(50) NOT NULL,
    [customer_phone] VARCHAR(20) NOT NULL,
    [customer_email] VARCHAR(100) NULL,
    [customer_national_id] VARCHAR(10) NOT NULL,
    [customer_type] NVARCHAR(50) NULL,

    [customer_status_id] TINYINT NOT NULL,
    [source_id] TINYINT NOT NULL,
    [assigned_salesperson_id] VARCHAR(6) NULL,

    [customer_preferred_model] NVARCHAR(100) NULL,
    [customer_budget_min] DECIMAL(12, 0) NULL,
    [customer_budget_max] DECIMAL(12, 0) NULL,
    [customer_preferred_year_from] SMALLINT NULL,
    [customer_preferred_year_to] SMALLINT NULL,
    [customer_preferred_color] NVARCHAR(50) NULL,
    [customer_payment_method] NVARCHAR(50) NULL,

    [customer_loan_assistance_required] BIT NOT NULL
        CONSTRAINT [df_customers_loan_assistance_required] DEFAULT ((0)),

    [customer_trade_in_required] BIT NOT NULL
        CONSTRAINT [df_customers_trade_in_required] DEFAULT ((0)),

    [customer_note] NVARCHAR(MAX) NULL,

    [customer_created_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_customers_created_at] DEFAULT (SYSDATETIME()),

    [updated_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_customers_updated_at] DEFAULT (SYSDATETIME()),

    [customer_deleted_at] DATETIME2(0) NULL,

    [customer_is_deleted] BIT NOT NULL
        CONSTRAINT [df_customers_is_deleted] DEFAULT ((0)),

    CONSTRAINT [pk_customers]
        PRIMARY KEY CLUSTERED ([customer_id] ASC),

    CONSTRAINT [fk_customers_salesperson]
        FOREIGN KEY ([assigned_salesperson_id])
        REFERENCES [dbo].[salespersons] ([salesperson_id]),

    CONSTRAINT [fk_customers_source]
        FOREIGN KEY ([source_id])
        REFERENCES [dbo].[customer_sources] ([source_id]),

    CONSTRAINT [fk_customers_status]
        FOREIGN KEY ([customer_status_id])
        REFERENCES [dbo].[customer_statuses] ([customer_status_id]),

    CONSTRAINT [uq_customers_phone]
        UNIQUE NONCLUSTERED ([customer_phone] ASC),

    CONSTRAINT [ck_customers_budget_range]
        CHECK (
            [customer_budget_min] IS NULL
            OR [customer_budget_max] IS NULL
            OR [customer_budget_min] <= [customer_budget_max]
        ),

    CONSTRAINT [ck_customers_preferred_year_range]
        CHECK (
            [customer_preferred_year_from] IS NULL
            OR [customer_preferred_year_to] IS NULL
            OR [customer_preferred_year_from] <= [customer_preferred_year_to]
        ),

    CONSTRAINT [ck_customers_deleted_state]
        CHECK (
            ([customer_is_deleted] = 0 AND [customer_deleted_at] IS NULL)
            OR
            ([customer_is_deleted] = 1)
        )
);
GO

EXECUTE sys.sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'客戶主檔表',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'customers';
GO

EXECUTE sys.sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'內部自增流水號',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'customers',
    @level2type = N'COLUMN',
    @level2name = N'customer_seq';
GO

EXECUTE sys.sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'客戶編號（計算欄位，格式如：CUS001）',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'customers',
    @level2type = N'COLUMN',
    @level2name = N'customer_id';
GO

EXECUTE sys.sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'客戶姓名或公司名稱',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'customers',
    @level2type = N'COLUMN',
    @level2name = N'customer_name';
GO

EXECUTE sys.sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'行動電話或主要聯絡電話',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'customers',
    @level2type = N'COLUMN',
    @level2name = N'customer_phone';
GO

EXECUTE sys.sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'電子郵件信箱',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'customers',
    @level2type = N'COLUMN',
    @level2name = N'customer_email';
GO

EXECUTE sys.sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'身分證、居留證或其他證件號碼',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'customers',
    @level2type = N'COLUMN',
    @level2name = N'customer_national_id';
GO

EXECUTE sys.sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'客戶類型；正式版可改為 customer_type_id',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'customers',
    @level2type = N'COLUMN',
    @level2name = N'customer_type';
GO

EXECUTE sys.sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'客戶狀態 ID（外鍵）',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'customers',
    @level2type = N'COLUMN',
    @level2name = N'customer_status_id';
GO

EXECUTE sys.sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'客戶來源 ID（外鍵）',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'customers',
    @level2type = N'COLUMN',
    @level2name = N'source_id';
GO

EXECUTE sys.sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'負責或指派的業務人員代號（外鍵）',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'customers',
    @level2type = N'COLUMN',
    @level2name = N'assigned_salesperson_id';
GO

EXECUTE sys.sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'客戶偏好車型',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'customers',
    @level2type = N'COLUMN',
    @level2name = N'customer_preferred_model';
GO

EXECUTE sys.sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'最低預算，改成數值以利查詢與排序',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'customers',
    @level2type = N'COLUMN',
    @level2name = N'customer_budget_min';
GO

EXECUTE sys.sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'最高預算，與最低預算拆開儲存',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'customers',
    @level2type = N'COLUMN',
    @level2name = N'customer_budget_max';
GO

EXECUTE sys.sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'偏好年份起始值',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'customers',
    @level2type = N'COLUMN',
    @level2name = N'customer_preferred_year_from';
GO

EXECUTE sys.sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'偏好年份結束值',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'customers',
    @level2type = N'COLUMN',
    @level2name = N'customer_preferred_year_to';
GO

EXECUTE sys.sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'偏好車色，可儲存中文或複合描述',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'customers',
    @level2type = N'COLUMN',
    @level2name = N'customer_preferred_color';
GO

EXECUTE sys.sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'付款方式，暫時保留文字型別',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'customers',
    @level2type = N'COLUMN',
    @level2name = N'customer_payment_method';
GO

EXECUTE sys.sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'是否需要貸款協助；0 為否，1 為是',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'customers',
    @level2type = N'COLUMN',
    @level2name = N'customer_loan_assistance_required';
GO

EXECUTE sys.sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'是否需要舊換新；0 為否，1 為是',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'customers',
    @level2type = N'COLUMN',
    @level2name = N'customer_trade_in_required';
GO

EXECUTE sys.sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'客戶偏好與補充備註',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'customers',
    @level2type = N'COLUMN',
    @level2name = N'customer_note';
GO

EXECUTE sys.sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'系統實際建立資料的日期與時間',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'customers',
    @level2type = N'COLUMN',
    @level2name = N'customer_created_at';
GO

EXECUTE sys.sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'資料最後更新時間',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'customers',
    @level2type = N'COLUMN',
    @level2name = N'updated_at';
GO

EXECUTE sys.sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'軟刪除發生的日期與時間',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'customers',
    @level2type = N'COLUMN',
    @level2name = N'customer_deleted_at';
GO

EXECUTE sys.sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'軟刪除狀態；0 為正常，1 為已刪除',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'customers',
    @level2type = N'COLUMN',
    @level2name = N'customer_is_deleted';
GO


/* ==================== 10_customer_assignments ==================== */
-- =====================================================================
-- 檔案：070_create_customer_assignments_v3.sql
-- 版本：Schema v3（正式整合版本）
-- 資料庫：CarERP（SQL Server）
-- 原始依據：智富車庫 ERP 原版 Schema + 既有銷售模組資料模型
-- 整合原則：保留既有業務流程，依 v3 模組路徑與共用資料邊界整理
-- 注意：本檔不是憑空建立；欄位與關聯均由既有 SQL 整合而來
-- =====================================================================

-- ============================================================================
-- 檔案名稱：070_create_customer_assignments_v3.sql
-- 資料庫：SQL Server
-- 模組：客戶分配管理
--
-- 用途：
--   保存客戶分配給業務人員的完整歷史，包括首次分配、重新分配、
--   指派來源、分配時間與解除分配時間。
--
-- 前端對應：
--   customer-distribute.js 需要 assignmentId、employeeId、customerId、
--   assignedAt、isCurrent、assignmentSource、unassignedAt。
--
-- 核心商業規則：
--   1. 同一位客戶同一時間只能有一筆 is_current = 1 的分配。
--   2. 重新分配時，應在同一個資料庫 Transaction 中：
--      a. 將舊紀錄 is_current 改為 0。
--      b. 寫入 unassigned_at。
--      c. 新增新的目前分配紀錄。
--   3. 歷史紀錄不可直接刪除，否則無法追蹤業務交接。
--
-- 相依關係：
--   customers
--   salespersons
--   assignment_sources
-- ============================================================================

-- 建立客戶分配歷史表。
CREATE TABLE [dbo].[customer_assignments] (
    -- 產生前端使用的 A001、A002 等分配紀錄代碼。
    [assignment_seq]         INT           IDENTITY (1, 1) NOT NULL,
    [assignment_id]          AS (
        CONVERT(
            VARCHAR(6),
            'A' + RIGHT('000' + CONVERT(VARCHAR(3), [assignment_seq]), 3)
        )
    ) PERSISTED NOT NULL,

    -- 分配的客戶、負責業務與分配來源。
    [customer_id]            VARCHAR(6)    NOT NULL,
    [salesperson_id]         VARCHAR(6)    NOT NULL,
    [assignment_source_code] VARCHAR(30)   NOT NULL,

    -- 目前分配的 unassigned_at 必須為 NULL；歷史分配則保留解除時間。
    [assigned_at]            DATETIME2(0)  NOT NULL
        CONSTRAINT [df_customer_assignments_assigned_at] DEFAULT (SYSDATETIME()),
    [unassigned_at]          DATETIME2(0)  NULL,
    [is_current]             BIT           NOT NULL
        CONSTRAINT [df_customer_assignments_is_current] DEFAULT ((1)),

    [note]                   NVARCHAR(500) NULL,
    [created_at]             DATETIME2(0)  NOT NULL
        CONSTRAINT [df_customer_assignments_created_at] DEFAULT (SYSDATETIME()),

    CONSTRAINT [pk_customer_assignments]
        PRIMARY KEY CLUSTERED ([assignment_id] ASC),

    CONSTRAINT [fk_customer_assignments_customer]
        FOREIGN KEY ([customer_id])
        REFERENCES [dbo].[customers] ([customer_id]),

    CONSTRAINT [fk_customer_assignments_salesperson]
        FOREIGN KEY ([salesperson_id])
        REFERENCES [dbo].[salespersons] ([salesperson_id]),

    CONSTRAINT [fk_customer_assignments_source]
        FOREIGN KEY ([assignment_source_code])
        REFERENCES [dbo].[assignment_sources] ([assignment_source_code]),

    CONSTRAINT [ck_customer_assignments_dates]
        CHECK (
            [unassigned_at] IS NULL
            OR [unassigned_at] >= [assigned_at]
        ),

    CONSTRAINT [ck_customer_assignments_current_state]
        CHECK (
            ([is_current] = 1 AND [unassigned_at] IS NULL)
            OR
            ([is_current] = 0)
        )
);
GO

-- 關鍵約束：同一位客戶只能有一筆目前有效的分配。
CREATE UNIQUE INDEX [ux_customer_assignments_current_customer]
ON [dbo].[customer_assignments] ([customer_id])
WHERE [is_current] = 1;
GO

-- 支援計算各業務目前負載與名下客戶。
CREATE INDEX [ix_customer_assignments_salesperson_current]
ON [dbo].[customer_assignments] (
    [salesperson_id],
    [is_current],
    [assigned_at] DESC
);
GO

-- 支援查看單一客戶的分配與交接歷史。
CREATE INDEX [ix_customer_assignments_customer_history]
ON [dbo].[customer_assignments] (
    [customer_id],
    [assigned_at] DESC
);
GO


/* ==================== 11_sales_opportunities ==================== */
-- =====================================================================
-- 檔案：080_create_sales_opportunities_v3.sql
-- 版本：Schema v3（正式整合版本）
-- 資料庫：CarERP（SQL Server）
-- 原始依據：智富車庫 ERP 原版 Schema + 既有銷售模組資料模型
-- 整合原則：保留既有業務流程，依 v3 模組路徑與共用資料邊界整理
-- 注意：本檔不是憑空建立；欄位與關聯均由既有 SQL 整合而來
-- =====================================================================

-- ============================================================================
-- 檔案名稱：080_create_sales_opportunities_v3.sql
-- 資料庫：SQL Server
-- 模組：銷售商機與漏斗
--
-- 用途：
--   保存每一筆購車商機的承辦業務、目前階段、狀態、預估金額、
--   報價金額、成交時間與流失資訊。
--
-- 前端對應：
--   personal-sales-funnel.js 與 salesperson-customers.js 使用：
--   stage、status、expectedAmount、quotedAmount、probability、
--   expectedCloseDate、completedAt、lostAt、lostStage、lostReasonCode。
--
-- 重要設計：
--   1. 一位客戶可在不同時間擁有多筆商機。
--   2. 商機建立時尚未產生訂單，因此本表不要求 order_id。
--   3. 商機成交後，由 orders.opportunity_id 回指本表。
--   4. stage_code 代表流程位置；status_code 代表商機是否仍進行中。
--   5. lost_stage_code 保存商機實際流失時的階段，供漏斗流失分析使用。
--
-- 相依關係：
--   customers
--   salespersons
--   sales_stages
--   opportunity_statuses
--   lost_reasons
-- ============================================================================

-- 建立銷售商機與漏斗主表。
CREATE TABLE [dbo].[sales_opportunities] (
    -- 產生 OPP001、OPP002 等商機代碼。
    [opportunity_seq]     INT            IDENTITY (1, 1) NOT NULL,
    [opportunity_id]      AS (
        CONVERT(
            VARCHAR(6),
            'OPP' + RIGHT('000' + CONVERT(VARCHAR(3), [opportunity_seq]), 3)
        )
    ) PERSISTED NOT NULL,

    -- 商機所屬客戶、承辦業務、目前漏斗階段與狀態。
    [customer_id]         VARCHAR(6)     NOT NULL,
    [salesperson_id]      VARCHAR(6)     NOT NULL,
    [stage_code]          VARCHAR(40)    NOT NULL
        CONSTRAINT [df_sales_opportunities_stage] DEFAULT ('assignedCustomer'),
    [status_code]         VARCHAR(20)    NOT NULL
        CONSTRAINT [df_sales_opportunities_status] DEFAULT ('open'),

    -- 商機金額與預估成交資訊；實際成交金額仍以 orders.total_amount 為準。
    [expected_amount]     DECIMAL(12,0) NULL,
    [quoted_amount]       DECIMAL(12,0) NULL,
    [probability]         DECIMAL(5, 2)  NOT NULL
        CONSTRAINT [df_sales_opportunities_probability] DEFAULT ((0.00)),
    [expected_close_date] DATE           NULL,

    -- 結案資訊：成交、流失與關閉時間依 status_code 填寫。
    [completed_at]        DATETIME2(0)   NULL,
    [lost_at]             DATETIME2(0)   NULL,
    [lost_stage_code]     VARCHAR(40)    NULL,
    [closed_at]           DATETIME2(0)   NULL,
    [lost_reason_code]    VARCHAR(30)    NULL,

    [note]                NVARCHAR(500)  NULL,
    [created_at]          DATETIME2(0)   NOT NULL
        CONSTRAINT [df_sales_opportunities_created_at] DEFAULT (SYSDATETIME()),
    [updated_at]          DATETIME2(0)   NOT NULL
        CONSTRAINT [df_sales_opportunities_updated_at] DEFAULT (SYSDATETIME()),

    CONSTRAINT [pk_sales_opportunities]
        PRIMARY KEY CLUSTERED ([opportunity_id] ASC),

    CONSTRAINT [fk_sales_opportunities_customer]
        FOREIGN KEY ([customer_id])
        REFERENCES [dbo].[customers] ([customer_id]),

    CONSTRAINT [fk_sales_opportunities_salesperson]
        FOREIGN KEY ([salesperson_id])
        REFERENCES [dbo].[salespersons] ([salesperson_id]),

    CONSTRAINT [fk_sales_opportunities_stage]
        FOREIGN KEY ([stage_code])
        REFERENCES [dbo].[sales_stages] ([stage_code]),

    CONSTRAINT [fk_sales_opportunities_status]
        FOREIGN KEY ([status_code])
        REFERENCES [dbo].[opportunity_statuses] ([status_code]),

    CONSTRAINT [fk_sales_opportunities_lost_stage]
        FOREIGN KEY ([lost_stage_code])
        REFERENCES [dbo].[sales_stages] ([stage_code]),

    CONSTRAINT [fk_sales_opportunities_lost_reason]
        FOREIGN KEY ([lost_reason_code])
        REFERENCES [dbo].[lost_reasons] ([lost_reason_code]),

    CONSTRAINT [ck_sales_opportunities_probability]
        CHECK ([probability] BETWEEN 0 AND 100),

    CONSTRAINT [ck_sales_opportunities_amounts]
        CHECK (
            ([expected_amount] IS NULL OR [expected_amount] >= 0)
            AND
            ([quoted_amount] IS NULL OR [quoted_amount] >= 0)
        ),

    -- 依商機狀態驗證成交／流失欄位，避免產生互相矛盾的資料。
    CONSTRAINT [ck_sales_opportunities_lifecycle]
        CHECK (
            (
                [status_code] = 'open'
                AND [closed_at] IS NULL
                AND [completed_at] IS NULL
                AND [lost_at] IS NULL
                AND [lost_stage_code] IS NULL
                AND [lost_reason_code] IS NULL
            )
            OR
            (
                [status_code] = 'won'
                AND [stage_code] = 'dealCompleted'
                AND [completed_at] IS NOT NULL
                AND [closed_at] IS NOT NULL
                AND [lost_at] IS NULL
                AND [lost_stage_code] IS NULL
                AND [lost_reason_code] IS NULL
            )
            OR
            (
                [status_code] = 'lost'
                AND [lost_at] IS NOT NULL
                AND [closed_at] IS NOT NULL
                AND [lost_stage_code] IS NOT NULL
                AND [lost_reason_code] IS NOT NULL
                AND [completed_at] IS NULL
            )
            OR
            (
                [status_code] = 'cancelled'
                AND [closed_at] IS NOT NULL
                AND [completed_at] IS NULL
            )
        )
);
GO

-- 支援個人漏斗及依業務、狀態、階段查詢。
CREATE INDEX [ix_sales_opportunities_owner_status_stage]
ON [dbo].[sales_opportunities] (
    [salesperson_id],
    [status_code],
    [stage_code]
);
GO

-- 支援客戶工作台挑選該客戶最新或主要商機。
CREATE INDEX [ix_sales_opportunities_customer_created]
ON [dbo].[sales_opportunities] (
    [customer_id],
    [created_at] DESC
);
GO

-- 支援指定期間的成交數、轉換率及漏斗統計。
CREATE INDEX [ix_sales_opportunities_period]
ON [dbo].[sales_opportunities] (
    [created_at],
    [status_code],
    [completed_at]
);
GO


/* ==================== 12_sales_activities ==================== */
-- =====================================================================
-- 檔案：090_create_sales_activities_v3.sql
-- 版本：Schema v3（正式整合版本）
-- 資料庫：CarERP（SQL Server）
-- 原始依據：智富車庫 ERP 原版 Schema + 既有銷售模組資料模型
-- 整合原則：保留既有業務流程，依 v3 模組路徑與共用資料邊界整理
-- 注意：本檔不是憑空建立；欄位與關聯均由既有 SQL 整合而來
-- =====================================================================

-- ============================================================================
-- 檔案名稱：090_create_sales_activities_v3.sql
-- 資料庫：SQL Server
-- 模組：客戶互動與活動紀錄
--
-- 用途：
--   保存已經發生的客戶互動，例如電話、訊息、到店、試乘、報價、
--   合約討論與一般追蹤。
--
-- 與 customer_follow_ups 的差異：
--   sales_activities 是「已發生的歷史紀錄」；
--   customer_follow_ups 是「預定或待完成的工作排程」。
--
-- 前端相容：
--   JSON 曾同時存在 activityDate／activityAt 與 description／summary。
--   資料庫只保留 activity_at 與 summary，前端相容 View 會輸出兩組別名，
--   避免重複儲存相同資料。
--
-- 相依關係：
--   customers
--   salespersons
--   sales_opportunities
--   activity_types
-- ============================================================================

-- 建立已發生的客戶互動歷史表。
CREATE TABLE [dbo].[sales_activities] (
    -- 產生 ACT0001、ACT0002 等活動代碼。
    [activity_seq]       INT            IDENTITY (1, 1) NOT NULL,
    [activity_id]        AS (
        CONVERT(
            VARCHAR(10),
            'ACT' + RIGHT('0000' + CONVERT(VARCHAR(4), [activity_seq]), 4)
        )
    ) PERSISTED NOT NULL,

    -- 每筆活動必須記錄客戶與執行業務，商機可視情況關聯。
    [customer_id]        VARCHAR(6)     NOT NULL,
    [salesperson_id]     VARCHAR(6)     NOT NULL,
    [opportunity_id]     VARCHAR(6)     NULL,
    [activity_type_code] VARCHAR(30)    NOT NULL,

    -- 活動實際發生時間、摘要與結果。
    [activity_at]        DATETIME2(0)   NOT NULL,
    [summary]            NVARCHAR(500)  NOT NULL,
    [result]             NVARCHAR(200)  NULL,
    [note]               NVARCHAR(500)  NULL,

    [created_at]         DATETIME2(0)   NOT NULL
        CONSTRAINT [df_sales_activities_created_at] DEFAULT (SYSDATETIME()),

    CONSTRAINT [pk_sales_activities]
        PRIMARY KEY CLUSTERED ([activity_id] ASC),

    CONSTRAINT [fk_sales_activities_customer]
        FOREIGN KEY ([customer_id])
        REFERENCES [dbo].[customers] ([customer_id]),

    CONSTRAINT [fk_sales_activities_salesperson]
        FOREIGN KEY ([salesperson_id])
        REFERENCES [dbo].[salespersons] ([salesperson_id]),

    CONSTRAINT [fk_sales_activities_opportunity]
        FOREIGN KEY ([opportunity_id])
        REFERENCES [dbo].[sales_opportunities] ([opportunity_id]),

    CONSTRAINT [fk_sales_activities_type]
        FOREIGN KEY ([activity_type_code])
        REFERENCES [dbo].[activity_types] ([activity_type_code])
);
GO

-- 支援取得客戶最近聯絡紀錄與互動歷史。
CREATE INDEX [ix_sales_activities_customer_time]
ON [dbo].[sales_activities] (
    [customer_id],
    [activity_at] DESC
);
GO

-- 支援查詢業務個人活動紀錄與工作量。
CREATE INDEX [ix_sales_activities_salesperson_time]
ON [dbo].[sales_activities] (
    [salesperson_id],
    [activity_at] DESC
);
GO

-- 只有有關聯商機的活動才納入此 filtered index。
CREATE INDEX [ix_sales_activities_opportunity]
ON [dbo].[sales_activities] ([opportunity_id])
WHERE [opportunity_id] IS NOT NULL;
GO


/* ==================== 13_customer_follow_ups ==================== */
-- =====================================================================
-- 檔案：100_create_customer_follow_ups_v3.sql
-- 版本：Schema v3（正式整合版本）
-- 資料庫：CarERP（SQL Server）
-- 原始依據：智富車庫 ERP 原版 Schema + 既有銷售模組資料模型
-- 整合原則：保留既有業務流程，依 v3 模組路徑與共用資料邊界整理
-- 注意：本檔不是憑空建立；欄位與關聯均由既有 SQL 整合而來
-- =====================================================================

-- ============================================================================
-- 檔案名稱：100_create_customer_follow_ups_v3.sql
-- 資料庫：SQL Server
-- 模組：業務追蹤工作與行事曆
--
-- 用途：
--   保存未來追蹤工作及其完成／取消結果，支援業務工作台的月曆、
--   週曆、追蹤清單、今日待聯絡、逾期追蹤與本週已完成 KPI。
--
-- 狀態原則：
--   scheduled：尚未完成，completed_at 與 cancelled_at 必須為 NULL。
--   completed：必須有 completed_at，且不能同時存在 cancelled_at。
--   cancelled：必須有 cancelled_at，且不能同時存在 completed_at。
--
-- 注意：
--   「今日」與「逾期」不是資料庫永久狀態，而是依 scheduled_at 與目前時間
--   動態計算，因此不放入 follow_up_statuses。
--
-- 相依關係：
--   customers
--   salespersons
--   sales_opportunities
--   activity_types
--   follow_up_statuses
--   follow_up_priorities
-- ============================================================================

-- 建立未來追蹤工作與行事曆資料表。
CREATE TABLE [dbo].[customer_follow_ups] (
    -- 產生 FU001、FU002 等追蹤工作代碼。
    [follow_up_seq]       INT            IDENTITY (1, 1) NOT NULL,
    [follow_up_id]        AS (
        CONVERT(
            VARCHAR(10),
            'FU' + RIGHT('000' + CONVERT(VARCHAR(3), [follow_up_seq]), 3)
        )
    ) PERSISTED NOT NULL,

    -- 追蹤對象、負責業務與選擇性商機關聯。
    [customer_id]         VARCHAR(6)     NOT NULL,
    [salesperson_id]      VARCHAR(6)     NOT NULL,
    [opportunity_id]      VARCHAR(6)     NULL,
    [follow_up_type_code] VARCHAR(30)    NOT NULL,

    -- 排程、優先度與目前工作狀態。
    [scheduled_at]        DATETIME2(0)   NOT NULL,
    [priority_code]       VARCHAR(20)    NOT NULL
        CONSTRAINT [df_customer_follow_ups_priority] DEFAULT ('normal'),
    [status_code]         VARCHAR(20)    NOT NULL
        CONSTRAINT [df_customer_follow_ups_status] DEFAULT ('scheduled'),

    -- 執行內容與完成／取消結果。
    [purpose]             NVARCHAR(500)  NOT NULL,
    [result]              NVARCHAR(200)  NULL,
    [completion_summary]  NVARCHAR(500)  NULL,
    [completed_at]        DATETIME2(0)   NULL,
    [cancelled_at]        DATETIME2(0)   NULL,
    [note]                NVARCHAR(500)  NULL,

    [created_at]          DATETIME2(0)   NOT NULL
        CONSTRAINT [df_customer_follow_ups_created_at] DEFAULT (SYSDATETIME()),
    [updated_at]          DATETIME2(0)   NOT NULL
        CONSTRAINT [df_customer_follow_ups_updated_at] DEFAULT (SYSDATETIME()),

    CONSTRAINT [pk_customer_follow_ups]
        PRIMARY KEY CLUSTERED ([follow_up_id] ASC),

    CONSTRAINT [fk_customer_follow_ups_customer]
        FOREIGN KEY ([customer_id])
        REFERENCES [dbo].[customers] ([customer_id]),

    CONSTRAINT [fk_customer_follow_ups_salesperson]
        FOREIGN KEY ([salesperson_id])
        REFERENCES [dbo].[salespersons] ([salesperson_id]),

    CONSTRAINT [fk_customer_follow_ups_opportunity]
        FOREIGN KEY ([opportunity_id])
        REFERENCES [dbo].[sales_opportunities] ([opportunity_id]),

    CONSTRAINT [fk_customer_follow_ups_type]
        FOREIGN KEY ([follow_up_type_code])
        REFERENCES [dbo].[activity_types] ([activity_type_code]),

    CONSTRAINT [fk_customer_follow_ups_priority]
        FOREIGN KEY ([priority_code])
        REFERENCES [dbo].[follow_up_priorities] ([priority_code]),

    CONSTRAINT [fk_customer_follow_ups_status]
        FOREIGN KEY ([status_code])
        REFERENCES [dbo].[follow_up_statuses] ([follow_up_status_code]),

    -- 防止同一工作同時被標記完成與取消。
    CONSTRAINT [ck_customer_follow_ups_lifecycle]
        CHECK (
            (
                [status_code] = 'scheduled'
                AND [completed_at] IS NULL
                AND [cancelled_at] IS NULL
            )
            OR
            (
                [status_code] = 'completed'
                AND [completed_at] IS NOT NULL
                AND [cancelled_at] IS NULL
            )
            OR
            (
                [status_code] = 'cancelled'
                AND [cancelled_at] IS NOT NULL
                AND [completed_at] IS NULL
            )
        )
);
GO

-- 支援業務工作台查詢今日、逾期與待完成排程。
CREATE INDEX [ix_customer_follow_ups_salesperson_schedule]
ON [dbo].[customer_follow_ups] (
    [salesperson_id],
    [status_code],
    [scheduled_at]
);
GO

-- 支援查看單一客戶的追蹤歷史與下一次排程。
CREATE INDEX [ix_customer_follow_ups_customer_schedule]
ON [dbo].[customer_follow_ups] (
    [customer_id],
    [scheduled_at] DESC
);
GO

-- 只有有關聯商機的追蹤工作才納入此 filtered index。
CREATE INDEX [ix_customer_follow_ups_opportunity]
ON [dbo].[customer_follow_ups] ([opportunity_id])
WHERE [opportunity_id] IS NOT NULL;
GO


/* ==================== 14_orders ==================== */
CREATE TABLE [dbo].[orders] (
    [order_seq]      INT             IDENTITY (1, 1) NOT NULL,
    [order_id] AS (CONVERT([varchar](6), 'ORD' + right(replicate('0', 3) + CONVERT([varchar](19), [order_seq]), (3)))) PERSISTED NOT NULL,
    [customer_id]    VARCHAR (6)     NOT NULL,
    [vehicle_id]     VARCHAR (6)     NOT NULL,
    [salesperson_id] VARCHAR (6)     NOT NULL,
    [total_amount]   DECIMAL (12, 0) NOT NULL,
    [deposit_amount] DECIMAL (12, 0) DEFAULT ((0)) NOT NULL,
    [payment_method] VARCHAR (30)    NOT NULL,
    [order_status]   VARCHAR (20)    DEFAULT ('PENDING') NOT NULL,
    [delivery_date]  DATE            NULL,
    [note]           VARCHAR (500)   NULL,
    [created_at]     DATETIME        DEFAULT (getdate()) NOT NULL,
    [updated_at]     DATETIME        DEFAULT (getdate()) NOT NULL,
    PRIMARY KEY CLUSTERED ([order_id] ASC),
    CONSTRAINT [fk_orders_customer] FOREIGN KEY ([customer_id]) REFERENCES [dbo].[customers] ([customer_id]),
    CONSTRAINT [fk_orders_salesperson] FOREIGN KEY ([salesperson_id]) REFERENCES [dbo].[salespersons] ([salesperson_id]),
    CONSTRAINT [fk_orders_vehicle] FOREIGN KEY ([vehicle_id]) REFERENCES [dbo].[vehicles] ([vehicle_id])
);

CREATE UNIQUE NONCLUSTERED INDEX [uq_orders_vehicle_active]
ON [dbo].[orders] ([vehicle_id])
WHERE [order_status] <> 'CANCELLED';

GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'訂單合約正式成交金額；不同於車輛建議售價與帳務實際收付款金額', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'orders', @level2type = N'COLUMN', @level2name = N'total_amount';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'已收定金/押金金額', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'orders', @level2type = N'COLUMN', @level2name = N'deposit_amount';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'付款管道與模式（如：CASH:現金付款, LOAN:銀行貸款、CREDIT:信用卡付款）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'orders', @level2type = N'COLUMN', @level2name = N'payment_method';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'內部自增流水號', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'orders', @level2type = N'COLUMN', @level2name = N'order_seq';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'被售出的車輛編號（外鍵，一對一限制）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'orders', @level2type = N'COLUMN', @level2name = N'vehicle_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'承辦成交的業務代號（外鍵）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'orders', @level2type = N'COLUMN', @level2name = N'salesperson_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'汽車銷售成交訂單主檔表', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'orders';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'配件贈送、保固承諾等其他合約特約約定細項備註', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'orders', @level2type = N'COLUMN', @level2name = N'note';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'建立時間', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'orders', @level2type = N'COLUMN', @level2name = N'created_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'購車客戶編號（外鍵）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'orders', @level2type = N'COLUMN', @level2name = N'customer_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'最後修改時間', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'orders', @level2type = N'COLUMN', @level2name = N'updated_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'訂單履行狀態（PENDING:待處理, COMPLETED:已完成, CANCELLED:已取消）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'orders', @level2type = N'COLUMN', @level2name = N'order_status';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'訂單合約編號（計算欄位，格式如：ORD001）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'orders', @level2type = N'COLUMN', @level2name = N'order_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'預計交車日期', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'orders', @level2type = N'COLUMN', @level2name = N'delivery_date';


GO


/* ==================== 15_sales_opportunity_order_links ==================== */
-- 業務模組反向保存銷售商機與既有訂單的一對一關聯。
-- 此表不修改 dbo.orders 結構，並供合約雙方簽署後同步 contractSigned。
CREATE TABLE [dbo].[sales_opportunity_order_links] (
    [opportunity_id]        VARCHAR(6)   NOT NULL,
    [order_id]              VARCHAR(6)   NOT NULL,
    [linked_by_employee_id] VARCHAR(6)   NOT NULL,
    [linked_at]             DATETIME2(0) NOT NULL
        CONSTRAINT [df_sales_opportunity_order_links_linked_at]
            DEFAULT (SYSDATETIME()),

    CONSTRAINT [pk_sales_opportunity_order_links]
        PRIMARY KEY CLUSTERED ([opportunity_id] ASC),

    CONSTRAINT [uq_sales_opportunity_order_links_order]
        UNIQUE ([order_id]),

    CONSTRAINT [fk_sales_opportunity_order_links_opportunity]
        FOREIGN KEY ([opportunity_id])
        REFERENCES [dbo].[sales_opportunities] ([opportunity_id]),

    CONSTRAINT [fk_sales_opportunity_order_links_order]
        FOREIGN KEY ([order_id])
        REFERENCES [dbo].[orders] ([order_id]),

    CONSTRAINT [fk_sales_opportunity_order_links_employee]
        FOREIGN KEY ([linked_by_employee_id])
        REFERENCES [dbo].[employees] ([employee_id])
);
GO

CREATE INDEX [ix_sales_opportunity_order_links_linked_at]
ON [dbo].[sales_opportunity_order_links] ([linked_at] DESC);
GO


/* ==================== 16_procurement ==================== */
-- =====================================================================
-- 檔案：120_create_procurement_tables_v3.sql
-- 版本：Schema v3（帳務、訂單、採購與驗證整合版本）
-- 資料庫：CarERP（SQL Server）
-- 原始依據：原版 Schema、既有銷售資料模型、帳務頁面與 JSON 欄位差異分析
-- 注意：本檔為既有資料模型的整合結果，不是憑空建立
-- =====================================================================

-- File: 120_create_procurement_tables_v3.sql
-- Version: v3
-- Module: procurement
-- Purpose: Define v3 procurement and vehicle maintenance tables for clean-schema deployment.
-- Database: CarERP
-- Dependencies: employees, vehicles
-- Depended by: accounting_purchases, documents, inventory preparation workflows
-- Execution order: 120
-- Production/demo classification: production

CREATE TABLE [dbo].[procurements] (
    [procurement_seq] BIGINT IDENTITY(1,1) NOT NULL,
    [procurement_id] AS (
        CONVERT(
            VARCHAR(12),
            'PUR' + RIGHT(REPLICATE('0', 9) + CONVERT(VARCHAR(19), [procurement_seq]), 9)
        )
    ) PERSISTED NOT NULL,
    [vehicle_id] VARCHAR(6) NOT NULL,
    [procurement_date] DATE NOT NULL,
    [purchase_price] DECIMAL(12,0) NOT NULL,
    [buyer_employee_id] VARCHAR(6) NOT NULL,
    [seller_type] VARCHAR(20) NULL,
    [seller_name] NVARCHAR(100) NOT NULL,
    [seller_id_number] VARCHAR(20) NULL,
    [acquisition_source_code] VARCHAR(30) NULL,
    [is_trade_in] BIT NOT NULL
        CONSTRAINT [df_procurements_is_trade_in] DEFAULT ((0)),
    [trade_in_amount] DECIMAL(12,0) NOT NULL
        CONSTRAINT [df_procurements_trade_in_amount] DEFAULT ((0)),
    [procurement_status] VARCHAR(30) NOT NULL
        CONSTRAINT [df_procurements_status] DEFAULT ('DRAFT'),
    [approved_by_employee_id] VARCHAR(6) NULL,
    [approved_at] DATETIME2(0) NULL,
    [completed_at] DATETIME2(0) NULL,
    [note] NVARCHAR(500) NULL,
    [created_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_procurements_created_at] DEFAULT (SYSDATETIME()),
    [updated_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_procurements_updated_at] DEFAULT (SYSDATETIME()),
    CONSTRAINT [pk_procurements]
        PRIMARY KEY CLUSTERED ([procurement_id] ASC),
    CONSTRAINT [uq_procurements_vehicle_id]
        UNIQUE NONCLUSTERED ([vehicle_id] ASC),
    CONSTRAINT [ck_procurements_purchase_price]
        CHECK ([purchase_price] >= 0),
    CONSTRAINT [ck_procurements_trade_in_amount]
        CHECK (
            [trade_in_amount] >= 0
            AND (([is_trade_in] = 0 AND [trade_in_amount] = 0) OR [is_trade_in] = 1)
        ),
    CONSTRAINT [ck_procurements_status]
        CHECK ([procurement_status] IN ('DRAFT', 'PENDING_REVIEW', 'APPROVED', 'COMPLETED', 'REJECTED')),
    CONSTRAINT [ck_procurements_approval_lifecycle]
        CHECK (
            ([procurement_status] IN ('DRAFT', 'PENDING_REVIEW', 'REJECTED')
                AND [approved_by_employee_id] IS NULL
                AND [approved_at] IS NULL)
            OR ([procurement_status] IN ('APPROVED', 'COMPLETED')
                AND [approved_by_employee_id] IS NOT NULL
                AND [approved_at] IS NOT NULL)
        ),
    CONSTRAINT [ck_procurements_completed_at]
        CHECK (
            ([procurement_status] = 'COMPLETED' AND [completed_at] IS NOT NULL)
            OR ([procurement_status] <> 'COMPLETED' AND [completed_at] IS NULL)
        ),
    CONSTRAINT [fk_procurements_vehicle]
        FOREIGN KEY ([vehicle_id])
        REFERENCES [dbo].[vehicles] ([vehicle_id]),
    CONSTRAINT [fk_procurements_buyer_employee]
        FOREIGN KEY ([buyer_employee_id])
        REFERENCES [dbo].[employees] ([employee_id]),
    CONSTRAINT [fk_procurements_approved_by_employee]
        FOREIGN KEY ([approved_by_employee_id])
        REFERENCES [dbo].[employees] ([employee_id])
);
GO

CREATE INDEX [ix_procurements_status_date]
ON [dbo].[procurements] ([procurement_status], [procurement_date]);
GO

CREATE TABLE [dbo].[vehicle_maintenance] (
    [maintenance_seq] BIGINT IDENTITY(1,1) NOT NULL,
    [maintenance_id] AS (
        CONVERT(
            VARCHAR(12),
            'MNT' + RIGHT(REPLICATE('0', 9) + CONVERT(VARCHAR(19), [maintenance_seq]), 9)
        )
    ) PERSISTED NOT NULL,
    [vehicle_id] VARCHAR(6) NOT NULL,
    [vendor_name] NVARCHAR(100) NULL,
    [item_description] NVARCHAR(500) NOT NULL,
    [cost] DECIMAL(12,0) NOT NULL
        CONSTRAINT [df_vehicle_maintenance_cost] DEFAULT ((0)),
    [start_date] DATE NOT NULL,
    [completion_date] DATE NULL,
    [maintenance_status] VARCHAR(30) NOT NULL
        CONSTRAINT [df_vehicle_maintenance_status] DEFAULT ('PENDING'),
    [created_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_vehicle_maintenance_created_at] DEFAULT (SYSDATETIME()),
    [updated_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_vehicle_maintenance_updated_at] DEFAULT (SYSDATETIME()),
    CONSTRAINT [pk_vehicle_maintenance]
        PRIMARY KEY CLUSTERED ([maintenance_id] ASC),
    CONSTRAINT [ck_vehicle_maintenance_cost]
        CHECK ([cost] >= 0),
    CONSTRAINT [ck_vehicle_maintenance_status]
        CHECK ([maintenance_status] IN ('PENDING', 'IN_PROGRESS', 'COMPLETED', 'CANCELLED')),
    CONSTRAINT [ck_vehicle_maintenance_completion_date]
        CHECK (
            ([maintenance_status] = 'COMPLETED' AND [completion_date] IS NOT NULL)
            OR ([maintenance_status] <> 'COMPLETED' AND [completion_date] IS NULL)
        ),
    CONSTRAINT [fk_vehicle_maintenance_vehicle]
        FOREIGN KEY ([vehicle_id])
        REFERENCES [dbo].[vehicles] ([vehicle_id])
);
GO

CREATE INDEX [ix_vehicle_maintenance_vehicle_status]
ON [dbo].[vehicle_maintenance] ([vehicle_id], [maintenance_status], [start_date]);
GO


/* ==================== 16_accounting ==================== */
-- =====================================================================
-- 檔案：130_create_accounting_tables_v3.sql
-- 版本：Schema v3（帳務、訂單、採購與驗證整合版本）
-- 資料庫：CarERP（SQL Server）
-- 原始依據：原版 Schema、既有銷售資料模型、帳務頁面與 JSON 欄位差異分析
-- 注意：本檔為既有資料模型的整合結果，不是憑空建立
-- =====================================================================

-- File: 130_create_accounting_tables_v3.sql
-- Version: v3
-- Module: accounting
-- Purpose: Define accounting dictionaries, ledgers, and commission tables for CarERP v3.
-- Database: CarERP
-- Dependencies: user_accounts, employees, orders, procurements, vehicle_maintenance, salespersons
-- Depended by: accounting views and finance workflows
-- Execution order: 130
-- Production/demo classification: production
-- Notes: Cross-table status-specific review rules stay in Service logic where SQL Server CHECK constraints cannot reference lookup row content.

CREATE TABLE [dbo].[accounting_statuses] (
    [accounting_status_id] TINYINT IDENTITY(1,1) NOT NULL,
    [status_code] VARCHAR(30) NOT NULL,
    [accounting_scope] VARCHAR(20) NOT NULL,
    [status_name] NVARCHAR(50) NOT NULL,
    [sort_order] SMALLINT NOT NULL
        CONSTRAINT [df_accounting_statuses_sort_order] DEFAULT ((0)),
    [is_active] BIT NOT NULL
        CONSTRAINT [df_accounting_statuses_is_active] DEFAULT ((1)),
    [created_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_accounting_statuses_created_at] DEFAULT (SYSDATETIME()),
    CONSTRAINT [pk_accounting_statuses]
        PRIMARY KEY CLUSTERED ([accounting_status_id] ASC),
    CONSTRAINT [ck_accounting_statuses_scope]
        CHECK ([accounting_scope] IN ('SALES', 'PURCHASE')),
    CONSTRAINT [uq_accounting_statuses_code_scope]
        UNIQUE NONCLUSTERED ([status_code] ASC, [accounting_scope] ASC),
    CONSTRAINT [uq_accounting_statuses_id_scope]
        UNIQUE NONCLUSTERED ([accounting_status_id] ASC, [accounting_scope] ASC)
);
GO

CREATE TABLE [dbo].[accounting_entry_types] (
    [entry_type_code] VARCHAR(40) NOT NULL,
    [applies_to] VARCHAR(20) NOT NULL,
    [entry_type_name] NVARCHAR(80) NOT NULL,
    [cash_effect] SMALLINT NOT NULL,
    [revenue_effect] SMALLINT NOT NULL,
    [sort_order] SMALLINT NOT NULL
        CONSTRAINT [df_accounting_entry_types_sort_order] DEFAULT ((0)),
    [is_active] BIT NOT NULL
        CONSTRAINT [df_accounting_entry_types_is_active] DEFAULT ((1)),
    [created_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_accounting_entry_types_created_at] DEFAULT (SYSDATETIME()),
    CONSTRAINT [pk_accounting_entry_types]
        PRIMARY KEY CLUSTERED ([entry_type_code] ASC, [applies_to] ASC),
    CONSTRAINT [ck_accounting_entry_types_applies_to]
        CHECK ([applies_to] IN ('SALES', 'PURCHASE')),
    CONSTRAINT [ck_accounting_entry_types_cash_effect]
        CHECK ([cash_effect] IN (-1, 0, 1)),
    CONSTRAINT [ck_accounting_entry_types_revenue_effect]
        CHECK ([revenue_effect] IN (-1, 0, 1))
);
GO

CREATE TABLE [dbo].[accounting_sales] (
    [accounting_sales_pk] BIGINT IDENTITY(1,1) NOT NULL,
    [accounting_sales_id] AS (
        CONVERT(
            VARCHAR(12),
            'ACS' + RIGHT(REPLICATE('0', 9) + CONVERT(VARCHAR(19), [accounting_sales_pk]), 9)
        )
    ) PERSISTED NOT NULL,
    [order_id] VARCHAR(6) NOT NULL,
    [accounting_scope] VARCHAR(20) NOT NULL
        CONSTRAINT [df_accounting_sales_scope] DEFAULT ('SALES'),
    [source_type] VARCHAR(30) NOT NULL,
    [accounting_status_id] TINYINT NOT NULL,
    [transaction_date] DATE NOT NULL,
    [handled_by_employee_id] VARCHAR(6) NOT NULL,
    [reviewed_by_employee_id] VARCHAR(6) NULL,
    [reviewed_at] DATETIME2(0) NULL,
    [reason] NVARCHAR(300) NULL,
    [note] NVARCHAR(500) NULL,
    [invoice_number] VARCHAR(40) NULL,
    [billing_date] DATE NULL,
    [due_date] DATE NULL,
    [created_by_user_id] BIGINT NOT NULL,
    [created_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_accounting_sales_created_at] DEFAULT (SYSDATETIME()),
    [updated_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_accounting_sales_updated_at] DEFAULT (SYSDATETIME()),
    CONSTRAINT [pk_accounting_sales]
        PRIMARY KEY CLUSTERED ([accounting_sales_pk] ASC),
    CONSTRAINT [uq_accounting_sales_id]
        UNIQUE NONCLUSTERED ([accounting_sales_id] ASC),
    CONSTRAINT [uq_accounting_sales_order_id]
        UNIQUE NONCLUSTERED ([order_id] ASC),
    CONSTRAINT [ck_accounting_sales_scope]
        CHECK ([accounting_scope] = 'SALES'),
    CONSTRAINT [ck_accounting_sales_source_type]
        CHECK ([source_type] IN ('VEHICLE_SALE', 'CANCELLED_ORDER_DEPOSIT')),
    CONSTRAINT [ck_accounting_sales_review_pair]
        CHECK (
            ([reviewed_by_employee_id] IS NULL AND [reviewed_at] IS NULL)
            OR ([reviewed_by_employee_id] IS NOT NULL AND [reviewed_at] IS NOT NULL)
        ),
    CONSTRAINT [fk_accounting_sales_order]
        FOREIGN KEY ([order_id])
        REFERENCES [dbo].[orders] ([order_id]),
    CONSTRAINT [fk_accounting_sales_status]
        FOREIGN KEY ([accounting_status_id], [accounting_scope])
        REFERENCES [dbo].[accounting_statuses] ([accounting_status_id], [accounting_scope]),
    CONSTRAINT [fk_accounting_sales_handled_by_employee]
        FOREIGN KEY ([handled_by_employee_id])
        REFERENCES [dbo].[employees] ([employee_id]),
    CONSTRAINT [fk_accounting_sales_reviewed_by_employee]
        FOREIGN KEY ([reviewed_by_employee_id])
        REFERENCES [dbo].[employees] ([employee_id]),
    CONSTRAINT [fk_accounting_sales_created_by_user]
        FOREIGN KEY ([created_by_user_id])
        REFERENCES [dbo].[user_accounts] ([user_id])
);
GO

CREATE INDEX [ix_accounting_sales_status_date]
ON [dbo].[accounting_sales] ([accounting_status_id], [transaction_date]);
GO

CREATE TABLE [dbo].[accounting_sales_entries] (
    [sales_entry_id] BIGINT IDENTITY(1,1) NOT NULL,
    [accounting_sales_pk] BIGINT NOT NULL,
    [entry_scope] VARCHAR(20) NOT NULL
        CONSTRAINT [df_accounting_sales_entries_scope] DEFAULT ('SALES'),
    [entry_type_code] VARCHAR(40) NOT NULL,
    [entry_date] DATE NOT NULL,
    [amount] DECIMAL(12,0) NOT NULL,
    [payment_method_code] VARCHAR(30) NULL,
    [reference_no] VARCHAR(100) NULL,
    [is_voided] BIT NOT NULL
        CONSTRAINT [df_accounting_sales_entries_is_voided] DEFAULT ((0)),
    [voided_by_user_id] BIGINT NULL,
    [voided_at] DATETIME2(0) NULL,
    [void_reason] NVARCHAR(200) NULL,
    [note] NVARCHAR(500) NULL,
    [created_by_user_id] BIGINT NOT NULL,
    [created_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_accounting_sales_entries_created_at] DEFAULT (SYSDATETIME()),
    CONSTRAINT [pk_accounting_sales_entries]
        PRIMARY KEY CLUSTERED ([sales_entry_id] ASC),
    CONSTRAINT [ck_accounting_sales_entries_scope]
        CHECK ([entry_scope] = 'SALES'),
    CONSTRAINT [ck_accounting_sales_entries_amount]
        CHECK ([amount] > 0),
    CONSTRAINT [ck_accounting_sales_entries_void_lifecycle]
        CHECK (
            ([is_voided] = 0
                AND [voided_by_user_id] IS NULL
                AND [voided_at] IS NULL
                AND [void_reason] IS NULL)
            OR ([is_voided] = 1
                AND [voided_by_user_id] IS NOT NULL
                AND [voided_at] IS NOT NULL
                AND [void_reason] IS NOT NULL)
        ),
    CONSTRAINT [fk_accounting_sales_entries_sales]
        FOREIGN KEY ([accounting_sales_pk])
        REFERENCES [dbo].[accounting_sales] ([accounting_sales_pk]),
    CONSTRAINT [fk_accounting_sales_entries_entry_type]
        FOREIGN KEY ([entry_type_code], [entry_scope])
        REFERENCES [dbo].[accounting_entry_types] ([entry_type_code], [applies_to]),
    CONSTRAINT [fk_accounting_sales_entries_created_by_user]
        FOREIGN KEY ([created_by_user_id])
        REFERENCES [dbo].[user_accounts] ([user_id]),
    CONSTRAINT [fk_accounting_sales_entries_voided_by_user]
        FOREIGN KEY ([voided_by_user_id])
        REFERENCES [dbo].[user_accounts] ([user_id])
);
GO

CREATE INDEX [ix_accounting_sales_entries_sales_date]
ON [dbo].[accounting_sales_entries] ([accounting_sales_pk], [entry_date], [sales_entry_id]);
GO

CREATE UNIQUE INDEX [ux_accounting_sales_entries_revenue_active]
ON [dbo].[accounting_sales_entries] ([accounting_sales_pk])
WHERE [entry_type_code] = 'SALES_REVENUE'
  AND [entry_scope] = 'SALES'
  AND [is_voided] = 0;
GO

CREATE TABLE [dbo].[accounting_purchases] (
    [accounting_purchase_pk] BIGINT IDENTITY(1,1) NOT NULL,
    [accounting_purchase_id] AS (
        CONVERT(
            VARCHAR(12),
            'ACP' + RIGHT(REPLICATE('0', 9) + CONVERT(VARCHAR(19), [accounting_purchase_pk]), 9)
        )
    ) PERSISTED NOT NULL,
    [accounting_scope] VARCHAR(20) NOT NULL
        CONSTRAINT [df_accounting_purchases_scope] DEFAULT ('PURCHASE'),
    [source_type] VARCHAR(30) NOT NULL,
    [procurement_id] VARCHAR(12) NULL,
    [maintenance_id] VARCHAR(12) NULL,
    [accounting_status_id] TINYINT NOT NULL,
    [transaction_date] DATE NOT NULL,
    [handled_by_employee_id] VARCHAR(6) NOT NULL,
    [reviewed_by_employee_id] VARCHAR(6) NULL,
    [reviewed_at] DATETIME2(0) NULL,
    [billing_date] DATE NULL,
    [due_date] DATE NULL,
    [note] NVARCHAR(500) NULL,
    [created_by_user_id] BIGINT NOT NULL,
    [created_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_accounting_purchases_created_at] DEFAULT (SYSDATETIME()),
    [updated_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_accounting_purchases_updated_at] DEFAULT (SYSDATETIME()),
    CONSTRAINT [pk_accounting_purchases]
        PRIMARY KEY CLUSTERED ([accounting_purchase_pk] ASC),
    CONSTRAINT [uq_accounting_purchases_id]
        UNIQUE NONCLUSTERED ([accounting_purchase_id] ASC),
    CONSTRAINT [ck_accounting_purchases_scope]
        CHECK ([accounting_scope] = 'PURCHASE'),
    CONSTRAINT [ck_accounting_purchases_source_type]
        CHECK ([source_type] IN ('PROCUREMENT', 'MAINTENANCE')),
    CONSTRAINT [ck_accounting_purchases_source_link]
        CHECK (
            ([source_type] = 'PROCUREMENT'
                AND [procurement_id] IS NOT NULL
                AND [maintenance_id] IS NULL)
            OR ([source_type] = 'MAINTENANCE'
                AND [maintenance_id] IS NOT NULL
                AND [procurement_id] IS NULL)
        ),
    CONSTRAINT [ck_accounting_purchases_review_pair]
        CHECK (
            ([reviewed_by_employee_id] IS NULL AND [reviewed_at] IS NULL)
            OR ([reviewed_by_employee_id] IS NOT NULL AND [reviewed_at] IS NOT NULL)
        ),
    CONSTRAINT [fk_accounting_purchases_status]
        FOREIGN KEY ([accounting_status_id], [accounting_scope])
        REFERENCES [dbo].[accounting_statuses] ([accounting_status_id], [accounting_scope]),
    CONSTRAINT [fk_accounting_purchases_procurement]
        FOREIGN KEY ([procurement_id])
        REFERENCES [dbo].[procurements] ([procurement_id]),
    CONSTRAINT [fk_accounting_purchases_maintenance]
        FOREIGN KEY ([maintenance_id])
        REFERENCES [dbo].[vehicle_maintenance] ([maintenance_id]),
    CONSTRAINT [fk_accounting_purchases_handled_by_employee]
        FOREIGN KEY ([handled_by_employee_id])
        REFERENCES [dbo].[employees] ([employee_id]),
    CONSTRAINT [fk_accounting_purchases_reviewed_by_employee]
        FOREIGN KEY ([reviewed_by_employee_id])
        REFERENCES [dbo].[employees] ([employee_id]),
    CONSTRAINT [fk_accounting_purchases_created_by_user]
        FOREIGN KEY ([created_by_user_id])
        REFERENCES [dbo].[user_accounts] ([user_id])
);
GO

CREATE UNIQUE INDEX [ux_accounting_purchases_procurement_id]
ON [dbo].[accounting_purchases] ([procurement_id])
WHERE [procurement_id] IS NOT NULL;
GO

CREATE UNIQUE INDEX [ux_accounting_purchases_maintenance_id]
ON [dbo].[accounting_purchases] ([maintenance_id])
WHERE [maintenance_id] IS NOT NULL;
GO

CREATE INDEX [ix_accounting_purchases_status_date]
ON [dbo].[accounting_purchases] ([accounting_status_id], [transaction_date]);
GO

CREATE TABLE [dbo].[accounting_purchase_entries] (
    [purchase_entry_id] BIGINT IDENTITY(1,1) NOT NULL,
    [accounting_purchase_pk] BIGINT NOT NULL,
    [entry_scope] VARCHAR(20) NOT NULL
        CONSTRAINT [df_accounting_purchase_entries_scope] DEFAULT ('PURCHASE'),
    [entry_type_code] VARCHAR(40) NOT NULL,
    [entry_date] DATE NOT NULL,
    [amount] DECIMAL(12,0) NOT NULL,
    [payment_method_code] VARCHAR(30) NULL,
    [reference_no] VARCHAR(100) NULL,
    [is_voided] BIT NOT NULL
        CONSTRAINT [df_accounting_purchase_entries_is_voided] DEFAULT ((0)),
    [voided_by_user_id] BIGINT NULL,
    [voided_at] DATETIME2(0) NULL,
    [void_reason] NVARCHAR(200) NULL,
    [note] NVARCHAR(500) NULL,
    [created_by_user_id] BIGINT NOT NULL,
    [created_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_accounting_purchase_entries_created_at] DEFAULT (SYSDATETIME()),
    CONSTRAINT [pk_accounting_purchase_entries]
        PRIMARY KEY CLUSTERED ([purchase_entry_id] ASC),
    CONSTRAINT [ck_accounting_purchase_entries_scope]
        CHECK ([entry_scope] = 'PURCHASE'),
    CONSTRAINT [ck_accounting_purchase_entries_amount]
        CHECK ([amount] > 0),
    CONSTRAINT [ck_accounting_purchase_entries_void_lifecycle]
        CHECK (
            ([is_voided] = 0
                AND [voided_by_user_id] IS NULL
                AND [voided_at] IS NULL
                AND [void_reason] IS NULL)
            OR ([is_voided] = 1
                AND [voided_by_user_id] IS NOT NULL
                AND [voided_at] IS NOT NULL
                AND [void_reason] IS NOT NULL)
        ),
    CONSTRAINT [fk_accounting_purchase_entries_purchase]
        FOREIGN KEY ([accounting_purchase_pk])
        REFERENCES [dbo].[accounting_purchases] ([accounting_purchase_pk]),
    CONSTRAINT [fk_accounting_purchase_entries_entry_type]
        FOREIGN KEY ([entry_type_code], [entry_scope])
        REFERENCES [dbo].[accounting_entry_types] ([entry_type_code], [applies_to]),
    CONSTRAINT [fk_accounting_purchase_entries_created_by_user]
        FOREIGN KEY ([created_by_user_id])
        REFERENCES [dbo].[user_accounts] ([user_id]),
    CONSTRAINT [fk_accounting_purchase_entries_voided_by_user]
        FOREIGN KEY ([voided_by_user_id])
        REFERENCES [dbo].[user_accounts] ([user_id])
);
GO

CREATE INDEX [ix_accounting_purchase_entries_purchase_date]
ON [dbo].[accounting_purchase_entries] ([accounting_purchase_pk], [entry_date], [purchase_entry_id]);
GO

CREATE TABLE [dbo].[sales_commissions] (
    [commission_id] BIGINT IDENTITY(1,1) NOT NULL,
    [accounting_sales_pk] BIGINT NOT NULL,
    [salesperson_id] VARCHAR(6) NOT NULL,
    [commission_amount] DECIMAL(12,0) NOT NULL,
    [commission_status] VARCHAR(30) NOT NULL
        CONSTRAINT [df_sales_commissions_status] DEFAULT ('PENDING'),
    [is_voided] BIT NOT NULL
        CONSTRAINT [df_sales_commissions_is_voided] DEFAULT ((0)),
    [voided_by_user_id] BIGINT NULL,
    [voided_at] DATETIME2(0) NULL,
    [void_reason] NVARCHAR(200) NULL,
    [calculated_at] DATE NOT NULL,
    [approved_by_employee_id] VARCHAR(6) NULL,
    [approved_at] DATETIME2(0) NULL,
    [paid_at] DATETIME2(0) NULL,
    [note] NVARCHAR(500) NULL,
    [created_by_user_id] BIGINT NOT NULL,
    [created_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_sales_commissions_created_at] DEFAULT (SYSDATETIME()),
    [updated_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_sales_commissions_updated_at] DEFAULT (SYSDATETIME()),
    CONSTRAINT [pk_sales_commissions]
        PRIMARY KEY CLUSTERED ([commission_id] ASC),
    CONSTRAINT [ck_sales_commissions_amount]
        CHECK ([commission_amount] >= 0),
    CONSTRAINT [ck_sales_commissions_status]
        CHECK ([commission_status] IN ('PENDING', 'APPROVED', 'PAYABLE', 'PAID')),
    CONSTRAINT [ck_sales_commissions_approval_lifecycle]
        CHECK (
            ([commission_status] = 'PENDING'
                AND [approved_by_employee_id] IS NULL
                AND [approved_at] IS NULL
                AND [paid_at] IS NULL)
            OR ([commission_status] IN ('APPROVED', 'PAYABLE')
                AND [approved_by_employee_id] IS NOT NULL
                AND [approved_at] IS NOT NULL
                AND [paid_at] IS NULL)
            OR ([commission_status] = 'PAID'
                AND [approved_by_employee_id] IS NOT NULL
                AND [approved_at] IS NOT NULL
                AND [paid_at] IS NOT NULL)
        ),
    CONSTRAINT [ck_sales_commissions_void_lifecycle]
        CHECK (
            ([is_voided] = 0
                AND [voided_by_user_id] IS NULL
                AND [voided_at] IS NULL
                AND [void_reason] IS NULL)
            OR ([is_voided] = 1
                AND [voided_by_user_id] IS NOT NULL
                AND [voided_at] IS NOT NULL
                AND [void_reason] IS NOT NULL)
        ),
    CONSTRAINT [fk_sales_commissions_accounting_sales]
        FOREIGN KEY ([accounting_sales_pk])
        REFERENCES [dbo].[accounting_sales] ([accounting_sales_pk]),
    CONSTRAINT [fk_sales_commissions_salesperson]
        FOREIGN KEY ([salesperson_id])
        REFERENCES [dbo].[salespersons] ([salesperson_id]),
    CONSTRAINT [fk_sales_commissions_approved_by_employee]
        FOREIGN KEY ([approved_by_employee_id])
        REFERENCES [dbo].[employees] ([employee_id]),
    CONSTRAINT [fk_sales_commissions_created_by_user]
        FOREIGN KEY ([created_by_user_id])
        REFERENCES [dbo].[user_accounts] ([user_id]),
    CONSTRAINT [fk_sales_commissions_voided_by_user]
        FOREIGN KEY ([voided_by_user_id])
        REFERENCES [dbo].[user_accounts] ([user_id])
);
GO

CREATE UNIQUE INDEX [ux_sales_commissions_active_salesperson]
ON [dbo].[sales_commissions] ([accounting_sales_pk], [salesperson_id])
WHERE [is_voided] = 0;
GO

CREATE INDEX [ix_sales_commissions_status]
ON [dbo].[sales_commissions] ([commission_status], [calculated_at]);
GO


/* ==================== 17_documents ==================== */
CREATE TABLE [dbo].[documents] (
    [document_seq]   INT           IDENTITY (1, 1) NOT NULL,
    [document_id]    AS            (CONVERT([varchar](6),'DOC'+right('000'+CONVERT([varchar](3),[document_seq]),(3)))) PERSISTED NOT NULL,
    [vehicle_id]     VARCHAR (6)   NULL,
    [customer_id]    VARCHAR (6)   NULL,
    [order_id]       VARCHAR (6)   NULL,
    [procurement_id] VARCHAR (12)  NULL,
    [employee_id]    VARCHAR (6)   NOT NULL,
    [doc_type]       VARCHAR (50)  NOT NULL,
    [file_path]      VARCHAR (255) NOT NULL,
    [note]           VARCHAR (500) NULL,
    [created_at]     DATETIME      DEFAULT (getdate()) NOT NULL,
    [updated_at]     DATETIME      DEFAULT (getdate()) NOT NULL,
    [sign_date]      DATETIME      NOT NULL,
    [customer_sign]  VARCHAR(255)  NULL,
    [sale_sign]      VARCHAR(255)  NULL,
    PRIMARY KEY CLUSTERED ([document_id] ASC),
    CONSTRAINT [fk_documents_customer] FOREIGN KEY ([customer_id]) REFERENCES [dbo].[customers] ([customer_id]),
    CONSTRAINT [fk_documents_employee] FOREIGN KEY ([employee_id]) REFERENCES [dbo].[employees] ([employee_id]),
    CONSTRAINT [fk_documents_order] FOREIGN KEY ([order_id]) REFERENCES [dbo].[orders] ([order_id]),
    CONSTRAINT [fk_documents_procurement] FOREIGN KEY ([procurement_id]) REFERENCES [dbo].[procurements] ([procurement_id]),
    CONSTRAINT [fk_documents_vehicle] FOREIGN KEY ([vehicle_id]) REFERENCES [dbo].[vehicles] ([vehicle_id])
);

GO
CREATE UNIQUE NONCLUSTERED INDEX [uq_documents_order]
ON [dbo].[documents] ([order_id])
WHERE [order_id] IS NOT NULL;


GO
CREATE UNIQUE NONCLUSTERED INDEX [uq_documents_procurement]
ON [dbo].[documents] ([procurement_id])
WHERE [procurement_id] IS NOT NULL;


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'若為訂單關聯，對應的銷售訂單編號（外鍵）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'order_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'文件種類細分', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'doc_type';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'客戶簽名', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'customer_sign';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'合約備忘錄或其他說明', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'note';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'文件最後修改異動時間', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'updated_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'若為車輛關聯，對應的車輛編號（外鍵）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'vehicle_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'每張訂單或採購案僅對應一筆正式合約紀錄，保存雙方簽署狀態與合約檔案路徑，作為交易雙方權益保障之存證', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'若為客戶關聯，對應的客戶編號（外鍵）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'customer_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'內部自增流水號', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'document_seq';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'若為進貨關聯，對應的採購單編號（外鍵）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'procurement_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'負責上傳、經手或審核此文件的員工工號（外鍵）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'employee_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'業務簽名', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'sale_sign';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'文件管理編號（計算欄位，格式如：DOC001）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'document_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'伺服器實體檔案儲存路徑（或雲端儲存槽網址 URL）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'file_path';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'檔案上傳建立時間', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'created_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'簽名日期', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'sign_date';


GO



/* ============================================================
   32. 會計查詢 View
   ============================================================ */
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
        CAST(SUM(CASE
            WHEN ase.[is_voided] = 0 THEN ase.[amount] * aet.[revenue_effect]
            ELSE 0
        END) AS DECIMAL(12,0)) AS [recognized_revenue],
        CAST(SUM(CASE
            WHEN ase.[is_voided] = 0 AND aet.[cash_effect] = 1 THEN ase.[amount]
            ELSE 0
        END) AS DECIMAL(12,0)) AS [total_cash_receipts],
        CAST(SUM(CASE
            WHEN ase.[is_voided] = 0 AND aet.[cash_effect] = -1 THEN ase.[amount]
            ELSE 0
        END) AS DECIMAL(12,0)) AS [total_cash_refunds],
        CAST(SUM(CASE
            WHEN ase.[is_voided] = 0 THEN ase.[amount] * aet.[cash_effect]
            ELSE 0
        END) AS DECIMAL(12,0)) AS [net_cash_received]
    FROM [dbo].[accounting_sales_entries] ase
    INNER JOIN [dbo].[accounting_entry_types] aet
        ON aet.[entry_type_code] = ase.[entry_type_code]
       AND aet.[applies_to] = ase.[entry_scope]
    GROUP BY ase.[accounting_sales_pk]
),
[maintenance_summary] AS (
    SELECT
        vm.[vehicle_id],
        CAST(SUM(CASE
            WHEN vm.[maintenance_status] <> 'CANCELLED' THEN vm.[cost]
            ELSE 0
        END) AS DECIMAL(12,0)) AS [preparation_cost]
    FROM [dbo].[vehicle_maintenance] vm
    GROUP BY vm.[vehicle_id]
),
[commission_summary] AS (
    SELECT
        sc.[accounting_sales_pk],
        CAST(SUM(CASE
            WHEN sc.[is_voided] = 0 THEN sc.[commission_amount]
            ELSE 0
        END) AS DECIMAL(12,0)) AS [commission_amount]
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
        COALESCE(es.[recognized_revenue], 0) AS [recognized_revenue],
        COALESCE(es.[total_cash_receipts], 0) AS [total_cash_receipts],
        COALESCE(es.[total_cash_refunds], 0) AS [total_cash_refunds],
        COALESCE(es.[net_cash_received], 0) AS [net_cash_received],
        COALESCE(p.[purchase_price], 0) AS [acquisition_cost],
        COALESCE(ms.[preparation_cost], 0) AS [preparation_cost],
        COALESCE(cs.[commission_amount], 0) AS [commission_amount]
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
    CAST(sb.[recognized_revenue] AS DECIMAL(12,0)) AS [recognized_revenue],
    CAST(sb.[total_cash_receipts] AS DECIMAL(12,0)) AS [total_cash_receipts],
    CAST(sb.[total_cash_refunds] AS DECIMAL(12,0)) AS [total_cash_refunds],
    CAST(sb.[net_cash_received] AS DECIMAL(12,0)) AS [net_cash_received],
    CAST(sb.[acquisition_cost] AS DECIMAL(12,0)) AS [acquisition_cost],
    CAST(sb.[preparation_cost] AS DECIMAL(12,0)) AS [preparation_cost],
    CAST(sb.[commission_amount] AS DECIMAL(12,0)) AS [commission_amount],
    CAST(sb.[recognized_revenue] - sb.[acquisition_cost] - sb.[preparation_cost] AS DECIMAL(12,0)) AS [gross_profit],
    CAST(CASE
        WHEN sb.[recognized_revenue] = 0 THEN 0
        ELSE ((sb.[recognized_revenue] - sb.[acquisition_cost] - sb.[preparation_cost]) / NULLIF(sb.[recognized_revenue], 0)) * 100
    END AS DECIMAL(9,4)) AS [gross_margin_rate],
    CAST(sb.[recognized_revenue] - sb.[acquisition_cost] - sb.[preparation_cost] - sb.[commission_amount] AS DECIMAL(12,0)) AS [contribution_profit],
    CASE
        WHEN sb.[recognized_revenue] = 0 AND sb.[total_cash_receipts] = 0 AND sb.[total_cash_refunds] = 0 THEN 'NOT_APPLICABLE'
        WHEN sb.[total_cash_receipts] > 0 AND sb.[net_cash_received] <= 0 AND sb.[recognized_revenue] = 0 THEN 'REFUNDED'
        WHEN sb.[net_cash_received] = 0 AND sb.[recognized_revenue] > 0 THEN 'UNPAID'
        WHEN sb.[net_cash_received] > 0 AND sb.[net_cash_received] < sb.[recognized_revenue] THEN 'PARTIAL'
        WHEN sb.[net_cash_received] = sb.[recognized_revenue] AND sb.[recognized_revenue] > 0 THEN 'PAID'
        WHEN sb.[net_cash_received] > sb.[recognized_revenue] THEN 'OVERPAID'
        ELSE 'NOT_APPLICABLE'
    END AS [payment_status],
    CAST(sb.[order_total_amount] AS DECIMAL(12,0)) AS [order_total_amount],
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
        CAST(CASE
            WHEN ase.[is_voided] = 1 THEN 0
            ELSE ase.[amount] * aet.[cash_effect]
        END AS DECIMAL(12,0)) AS [cash_delta],
        CAST(CASE
            WHEN ase.[is_voided] = 1 THEN 0
            ELSE ase.[amount] * aet.[revenue_effect]
        END AS DECIMAL(12,0)) AS [revenue_delta]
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
    CAST(lr.[amount] AS DECIMAL(12,0)) AS [amount],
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
    CAST(SUM(lr.[cash_delta]) OVER (
        PARTITION BY lr.[accounting_sales_pk]
        ORDER BY lr.[entry_date], lr.[sales_entry_id]
        ROWS UNBOUNDED PRECEDING
    ) AS DECIMAL(12,0)) AS [running_net_cash_received],
    CAST(SUM(lr.[revenue_delta]) OVER (
        PARTITION BY lr.[accounting_sales_pk]
        ORDER BY lr.[entry_date], lr.[sales_entry_id]
        ROWS UNBOUNDED PRECEDING
    ) AS DECIMAL(12,0)) AS [running_recognized_revenue]
FROM [ledger_rows] lr;
GO

CREATE OR ALTER VIEW [dbo].[vw_purchase_accounting_summary_v3]
AS
WITH [entry_summary] AS (
    SELECT
        ape.[accounting_purchase_pk],
        CAST(SUM(CASE
            WHEN ape.[is_voided] = 0 AND aet.[cash_effect] = -1 THEN ape.[amount]
            ELSE 0
        END) AS DECIMAL(12,0)) AS [total_payments],
        CAST(SUM(CASE
            WHEN ape.[is_voided] = 0 AND aet.[cash_effect] = 1 THEN ape.[amount]
            ELSE 0
        END) AS DECIMAL(12,0)) AS [total_payment_reversals],
        CAST(SUM(CASE
            WHEN ape.[is_voided] = 0 THEN ape.[amount] * (-1 * aet.[cash_effect])
            ELSE 0
        END) AS DECIMAL(12,0)) AS [net_cash_paid]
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
            WHEN acp.[source_type] = 'PROCUREMENT' THEN COALESCE(p.[purchase_price], 0)
            WHEN acp.[source_type] = 'MAINTENANCE' THEN COALESCE(vm.[cost], 0)
            ELSE 0
        END AS [payable_amount],
        COALESCE(es.[total_payments], 0) AS [total_payments],
        COALESCE(es.[total_payment_reversals], 0) AS [total_payment_reversals],
        COALESCE(es.[net_cash_paid], 0) AS [net_cash_paid]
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
        ON v.[vehicle_id] = COALESCE(p.[vehicle_id], vm.[vehicle_id])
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
    CAST(pb.[payable_amount] AS DECIMAL(12,0)) AS [payable_amount],
    CAST(pb.[total_payments] AS DECIMAL(12,0)) AS [total_payments],
    CAST(pb.[total_payment_reversals] AS DECIMAL(12,0)) AS [total_payment_reversals],
    CAST(pb.[net_cash_paid] AS DECIMAL(12,0)) AS [net_cash_paid],
    CASE
        WHEN pb.[payable_amount] = 0 AND pb.[total_payments] = 0 AND pb.[total_payment_reversals] = 0 THEN 'NOT_APPLICABLE'
        WHEN pb.[total_payments] > 0 AND pb.[net_cash_paid] <= 0 AND pb.[payable_amount] = 0 THEN 'REFUNDED'
        WHEN pb.[net_cash_paid] = 0 AND pb.[payable_amount] > 0 THEN 'UNPAID'
        WHEN pb.[net_cash_paid] > 0 AND pb.[net_cash_paid] < pb.[payable_amount] THEN 'PARTIAL'
        WHEN pb.[net_cash_paid] = pb.[payable_amount] AND pb.[payable_amount] > 0 THEN 'PAID'
        WHEN pb.[net_cash_paid] > pb.[payable_amount] THEN 'OVERPAID'
        ELSE 'NOT_APPLICABLE'
    END AS [payment_status]
FROM [purchase_base] pb;
GO

/* ============================================================================
   業務查詢 View（依目前 33 張表結構調整的相容版本）
   ============================================================================ */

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

CREATE OR ALTER VIEW [dbo].[vw_salesperson_performance]
AS
WITH [assignment_summary] AS (
    SELECT [salesperson_id], COUNT(*) AS [current_customer_count]
    FROM [dbo].[customer_assignments]
    WHERE [is_current] = 1
    GROUP BY [salesperson_id]
),
[opportunity_summary] AS (
    SELECT [salesperson_id], COUNT(*) AS [won_opportunity_count]
    FROM [dbo].[sales_opportunities]
    WHERE [status_code] = 'won'
    GROUP BY [salesperson_id]
),
[order_summary] AS (
    SELECT
        o.[salesperson_id],
        COUNT(*) AS [completed_order_count],
        CAST(SUM(COALESCE(v.[recognized_revenue], 0)) AS DECIMAL(12,0)) AS [completed_order_amount]
    FROM [dbo].[orders] o
    LEFT JOIN [dbo].[vw_sales_accounting_summary_v3] v
        ON v.[order_id] = o.[order_id]
    WHERE o.[order_status] = 'COMPLETED'
    GROUP BY o.[salesperson_id]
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


/* ============================================================
   建置結果確認
   預期資料表數量：33
   預期 View 數量：10
   ============================================================ */
SELECT COUNT(*) AS [table_count]
FROM sys.tables
WHERE [is_ms_shipped] = 0;
GO

SELECT COUNT(*) AS [view_count]
FROM sys.views
WHERE [is_ms_shipped] = 0;
GO

SELECT
    [object_type] = 'TABLE',
    [schema_name] = SCHEMA_NAME(t.[schema_id]),
    [object_name] = t.[name]
FROM sys.tables AS t
WHERE t.[is_ms_shipped] = 0
UNION ALL
SELECT
    'VIEW',
    SCHEMA_NAME(v.[schema_id]),
    v.[name]
FROM sys.views AS v
WHERE v.[is_ms_shipped] = 0
ORDER BY [object_type], [object_name];
GO


/* ============================================================================
   Schema V6 關聯完整性驗證
   ============================================================================ */
USE [CarERP];
GO

-- 1. 物件數量必須符合整併規格。
IF (SELECT COUNT(*) FROM sys.tables WHERE [is_ms_shipped] = 0) <> 33
BEGIN
    THROW 51001, N'V6 驗證失敗：資料表數量不是 33。', 1;
END;
GO

IF (SELECT COUNT(*) FROM sys.views WHERE [is_ms_shipped] = 0) <> 10
BEGIN
    THROW 51002, N'V6 驗證失敗：View 數量不是 10。', 1;
END;
GO

-- 2. 所有外鍵必須啟用且受信任。
IF EXISTS (
    SELECT 1
    FROM sys.foreign_keys
    WHERE [is_disabled] = 1 OR [is_not_trusted] = 1
)
BEGIN
    SELECT
        [name] AS [invalid_foreign_key],
        [is_disabled],
        [is_not_trusted]
    FROM sys.foreign_keys
    WHERE [is_disabled] = 1 OR [is_not_trusted] = 1;

    THROW 51003, N'V6 驗證失敗：存在停用或未受信任的外鍵。', 1;
END;
GO

-- 3. FK 兩端型別、長度、精度、小數位必須一致。
IF EXISTS (
    SELECT 1
    FROM sys.foreign_key_columns AS fkc
    JOIN sys.columns AS pc
      ON pc.[object_id] = fkc.[parent_object_id]
     AND pc.[column_id] = fkc.[parent_column_id]
    JOIN sys.columns AS rc
      ON rc.[object_id] = fkc.[referenced_object_id]
     AND rc.[column_id] = fkc.[referenced_column_id]
    WHERE pc.[system_type_id] <> rc.[system_type_id]
       OR pc.[max_length] <> rc.[max_length]
       OR pc.[precision] <> rc.[precision]
       OR pc.[scale] <> rc.[scale]
)
BEGIN
    SELECT
        fk.[name] AS [foreign_key_name],
        OBJECT_SCHEMA_NAME(fkc.[parent_object_id]) + N'.' + OBJECT_NAME(fkc.[parent_object_id]) AS [child_table],
        pc.[name] AS [child_column],
        TYPE_NAME(pc.[user_type_id]) AS [child_type],
        pc.[max_length] AS [child_max_length],
        OBJECT_SCHEMA_NAME(fkc.[referenced_object_id]) + N'.' + OBJECT_NAME(fkc.[referenced_object_id]) AS [parent_table],
        rc.[name] AS [parent_column],
        TYPE_NAME(rc.[user_type_id]) AS [parent_type],
        rc.[max_length] AS [parent_max_length]
    FROM sys.foreign_key_columns AS fkc
    JOIN sys.foreign_keys AS fk
      ON fk.[object_id] = fkc.[constraint_object_id]
    JOIN sys.columns AS pc
      ON pc.[object_id] = fkc.[parent_object_id]
     AND pc.[column_id] = fkc.[parent_column_id]
    JOIN sys.columns AS rc
      ON rc.[object_id] = fkc.[referenced_object_id]
     AND rc.[column_id] = fkc.[referenced_column_id]
    WHERE pc.[system_type_id] <> rc.[system_type_id]
       OR pc.[max_length] <> rc.[max_length]
       OR pc.[precision] <> rc.[precision]
       OR pc.[scale] <> rc.[scale];

    THROW 51004, N'V6 驗證失敗：外鍵兩端欄位型別或長度不一致。', 1;
END;
GO

-- 4. 必要的 V6 主物件必須存在。
IF OBJECT_ID(N'dbo.salespersons', N'U') IS NULL
 OR OBJECT_ID(N'dbo.customer_assignments', N'U') IS NULL
 OR OBJECT_ID(N'dbo.sales_opportunities', N'U') IS NULL
 OR OBJECT_ID(N'dbo.sales_opportunity_order_links', N'U') IS NULL
 OR OBJECT_ID(N'dbo.sales_activities', N'U') IS NULL
 OR OBJECT_ID(N'dbo.customer_follow_ups', N'U') IS NULL
 OR OBJECT_ID(N'dbo.procurements', N'U') IS NULL
 OR OBJECT_ID(N'dbo.vehicle_images', N'U') IS NULL
 OR OBJECT_ID(N'dbo.vehicle_maintenance', N'U') IS NULL
 OR OBJECT_ID(N'dbo.accounting_sales', N'U') IS NULL
 OR OBJECT_ID(N'dbo.accounting_purchases', N'U') IS NULL
BEGIN
    THROW 51005, N'V6 驗證失敗：缺少必要的 V6 資料表。', 1;
END;
GO

-- 5. 訂單正式成交金額欄位必須存在，且型別必須為 DECIMAL(12,0)。
IF NOT EXISTS (
    SELECT 1
    FROM sys.columns AS c
    INNER JOIN sys.types AS t
        ON t.[user_type_id] = c.[user_type_id]
    WHERE c.[object_id] = OBJECT_ID(N'dbo.orders')
      AND c.[name] = N'total_amount'
      AND t.[name] = N'decimal'
      AND c.[precision] = 12
      AND c.[scale] = 0
      AND c.[is_nullable] = 0
)
BEGIN
    THROW 51006, N'V6 驗證失敗：dbo.orders.total_amount 必須為 DECIMAL(12,0) NOT NULL。', 1;
END;
GO

-- 6. 車輛模組必須只保留 suggested_price，不得再存在舊 price 欄位。
IF COL_LENGTH(N'dbo.vehicles', N'price') IS NOT NULL
BEGIN
    THROW 51007, N'V6 驗證失敗：dbo.vehicles 不得再存在舊 price 欄位。', 1;
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.columns AS c
    INNER JOIN sys.types AS t
        ON t.[user_type_id] = c.[user_type_id]
    WHERE c.[object_id] = OBJECT_ID(N'dbo.vehicles')
      AND c.[name] = N'suggested_price'
      AND t.[name] = N'decimal'
      AND c.[precision] = 12
      AND c.[scale] = 0
      AND c.[is_nullable] = 0
)
BEGIN
    THROW 51008, N'V6 驗證失敗：dbo.vehicles.suggested_price 必須為 DECIMAL(12,0) NOT NULL。', 1;
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.check_constraints
    WHERE [parent_object_id] = OBJECT_ID(N'dbo.vehicles')
      AND [name] = N'ck_vehicles_suggested_price'
      AND [is_disabled] = 0
      AND [is_not_trusted] = 0
)
BEGIN
    THROW 51009, N'V6 驗證失敗：缺少有效的 ck_vehicles_suggested_price。', 1;
END;
GO

-- 7. 010_sales_demo_seed.sql 所需核心資料表必須存在。
IF OBJECT_ID(N'dbo.employees', N'U') IS NULL
 OR OBJECT_ID(N'dbo.salespersons', N'U') IS NULL
 OR OBJECT_ID(N'dbo.user_accounts', N'U') IS NULL
 OR OBJECT_ID(N'dbo.customers', N'U') IS NULL
 OR OBJECT_ID(N'dbo.customer_assignments', N'U') IS NULL
 OR OBJECT_ID(N'dbo.sales_opportunities', N'U') IS NULL
 OR OBJECT_ID(N'dbo.sales_activities', N'U') IS NULL
 OR OBJECT_ID(N'dbo.customer_follow_ups', N'U') IS NULL
BEGIN
    THROW 51010, N'V6 驗證失敗：缺少 010_sales_demo_seed.sql 所需核心資料表。', 1;
END;
GO

-- 8. 所有新台幣金額欄位必須統一為 DECIMAL(12,0)。
DECLARE @required_money_columns TABLE
(
    [table_name] SYSNAME NOT NULL,
    [column_name] SYSNAME NOT NULL,
    PRIMARY KEY ([table_name], [column_name])
);

INSERT INTO @required_money_columns ([table_name], [column_name])
VALUES
    (N'customers', N'customer_budget_min'),
    (N'customers', N'customer_budget_max'),
    (N'sales_opportunities', N'expected_amount'),
    (N'sales_opportunities', N'quoted_amount'),
    (N'vehicles', N'suggested_price'),
    (N'orders', N'total_amount'),
    (N'orders', N'deposit_amount'),
    (N'procurements', N'purchase_price'),
    (N'procurements', N'trade_in_amount'),
    (N'vehicle_maintenance', N'cost'),
    (N'accounting_sales_entries', N'amount'),
    (N'accounting_purchase_entries', N'amount'),
    (N'sales_commissions', N'commission_amount');

IF EXISTS
(
    SELECT 1
    FROM @required_money_columns AS required_column
    LEFT JOIN sys.tables AS table_row
        ON table_row.[name] = required_column.[table_name]
       AND SCHEMA_NAME(table_row.[schema_id]) = N'dbo'
    LEFT JOIN sys.columns AS column_row
        ON column_row.[object_id] = table_row.[object_id]
       AND column_row.[name] = required_column.[column_name]
    LEFT JOIN sys.types AS type_row
        ON type_row.[user_type_id] = column_row.[user_type_id]
    WHERE column_row.[column_id] IS NULL
       OR type_row.[name] <> N'decimal'
       OR column_row.[precision] <> 12
       OR column_row.[scale] <> 0
)
BEGIN
    THROW 51011, N'V6 驗證失敗：所有新台幣金額欄位必須為 DECIMAL(12,0)。', 1;
END;
GO

-- 9. 顯示最終驗證結果與全部 FK 關係。
SELECT
    (SELECT COUNT(*) FROM sys.tables WHERE [is_ms_shipped] = 0) AS [table_count],
    (SELECT COUNT(*) FROM sys.views WHERE [is_ms_shipped] = 0) AS [view_count],
    (SELECT COUNT(*) FROM sys.foreign_keys) AS [foreign_key_count],
    N'PASS' AS [v6_schema_validation];
GO

SELECT
    fk.[name] AS [foreign_key_name],
    OBJECT_SCHEMA_NAME(fk.[parent_object_id]) + N'.' + OBJECT_NAME(fk.[parent_object_id]) AS [child_table],
    pc.[name] AS [child_column],
    OBJECT_SCHEMA_NAME(fk.[referenced_object_id]) + N'.' + OBJECT_NAME(fk.[referenced_object_id]) AS [parent_table],
    rc.[name] AS [parent_column]
FROM sys.foreign_keys AS fk
JOIN sys.foreign_key_columns AS fkc
  ON fkc.[constraint_object_id] = fk.[object_id]
JOIN sys.columns AS pc
  ON pc.[object_id] = fkc.[parent_object_id]
 AND pc.[column_id] = fkc.[parent_column_id]
JOIN sys.columns AS rc
  ON rc.[object_id] = fkc.[referenced_object_id]
 AND rc.[column_id] = fkc.[referenced_column_id]
ORDER BY [child_table], fk.[name], fkc.[constraint_column_id];
GO
