/* ============================================================
   CarERP Schema v3 單檔整合 DDL（SQL Server）

   執行方式：
   1. 切換到 master
   2. 強制中斷 CarERP 的既有連線
   3. 刪除整個 CarERP 資料庫
   4. 重新建立全新的 CarERP
   5. 建立 31 張資料表、PK、FK、索引與字典資料

   警告：CarERP 內所有舊資料、資料表、View、Procedure、Function
         與其他物件都會永久刪除。

   不需要 SQLCMD Mode，不依賴 :r 外部檔案。
   ============================================================ */

SET NOCOUNT ON;
SET XACT_ABORT ON;
GO

USE [master];
GO

PRINT N'正在強制關閉 CarERP 既有連線...';
GO

IF DB_ID(N'CarERP') IS NOT NULL
BEGIN
    ALTER DATABASE [CarERP]
        SET SINGLE_USER
        WITH ROLLBACK IMMEDIATE;

    DROP DATABASE [CarERP];
END;
GO

IF DB_ID(N'CarERP') IS NOT NULL
    THROW 50001, N'CarERP 資料庫刪除失敗，已停止執行。', 1;
GO

PRINT N'舊 CarERP 資料庫已完整刪除。';
GO

CREATE DATABASE [CarERP];
GO

IF DB_ID(N'CarERP') IS NULL
    THROW 50002, N'CarERP 資料庫建立失敗。', 1;
GO

USE [CarERP];
GO

PRINT N'全新 CarERP 資料庫建立完成，開始建立資料表。';
GO

/* ============================================================
   B. 共用人員、登入與車輛主檔
   ============================================================ */
CREATE TABLE dbo.employee_positions (
    position_id TINYINT IDENTITY(1,1) NOT NULL,
    position_name NVARCHAR(50) NOT NULL,
    description NVARCHAR(200) NULL,
    CONSTRAINT pk_employee_positions PRIMARY KEY (position_id),
    CONSTRAINT uq_employee_positions_name UNIQUE (position_name)
);
GO

CREATE TABLE dbo.employees (
    employee_seq INT IDENTITY(1,1) NOT NULL,
    employee_id AS (CONVERT(VARCHAR(6), 'E' + RIGHT('000' + CONVERT(VARCHAR(3), employee_seq), 3))) PERSISTED NOT NULL,
    employee_name NVARCHAR(100) NOT NULL,
    national_id CHAR(10) NULL,
    employee_phone VARCHAR(20) NULL,
    employee_email VARCHAR(100) NULL,
    position_id TINYINT NOT NULL,
    employment_status VARCHAR(20) NOT NULL CONSTRAINT df_employees_status DEFAULT ('active'),
    hire_date DATE NULL,
    birth_date DATE NULL,
    avatar_url NVARCHAR(500) NULL,
    resignation_date DATE NULL,
    terminated_at DATETIME2(0) NULL,
    note NVARCHAR(500) NULL,
    created_at DATETIME2(0) NOT NULL CONSTRAINT df_employees_created DEFAULT (SYSDATETIME()),
    updated_at DATETIME2(0) NOT NULL CONSTRAINT df_employees_updated DEFAULT (SYSDATETIME()),
    CONSTRAINT pk_employees PRIMARY KEY (employee_id),
    CONSTRAINT uq_employees_national_id UNIQUE (national_id),
    CONSTRAINT uq_employees_email UNIQUE (employee_email),
    CONSTRAINT fk_employees_position FOREIGN KEY (position_id) REFERENCES dbo.employee_positions(position_id)
);
GO

CREATE TABLE dbo.salespersons (
    salesperson_seq INT IDENTITY(1,1) NOT NULL,
    salesperson_id AS (CONVERT(VARCHAR(6), 'S' + RIGHT('000' + CONVERT(VARCHAR(3), salesperson_seq), 3))) PERSISTED NOT NULL,
    employee_id VARCHAR(6) NOT NULL,
    salesperson_level VARCHAR(20) NULL,
    max_active_opportunities INT NULL,
    accepting_assignments BIT NOT NULL CONSTRAINT df_salespersons_accepting DEFAULT (1),
    salesperson_status VARCHAR(20) NOT NULL CONSTRAINT df_salespersons_status DEFAULT ('active'),
    note NVARCHAR(500) NULL,
    created_at DATETIME2(0) NOT NULL CONSTRAINT df_salespersons_created DEFAULT (SYSDATETIME()),
    updated_at DATETIME2(0) NOT NULL CONSTRAINT df_salespersons_updated DEFAULT (SYSDATETIME()),
    CONSTRAINT pk_salespersons PRIMARY KEY (salesperson_id),
    CONSTRAINT uq_salespersons_employee UNIQUE (employee_id),
    CONSTRAINT fk_salespersons_employee FOREIGN KEY (employee_id) REFERENCES dbo.employees(employee_id)
);
GO

CREATE TABLE dbo.roles (
    role_id TINYINT IDENTITY(1,1) NOT NULL,
    role_code VARCHAR(30) NOT NULL,
    role_name NVARCHAR(50) NOT NULL,
    description NVARCHAR(200) NULL,
    is_active BIT NOT NULL CONSTRAINT df_roles_active DEFAULT (1),
    CONSTRAINT pk_roles PRIMARY KEY (role_id),
    CONSTRAINT uq_roles_code UNIQUE (role_code),
    CONSTRAINT uq_roles_name UNIQUE (role_name)
);
GO

CREATE TABLE dbo.user_accounts (
    user_id INT IDENTITY(1,1) NOT NULL,
    employee_id VARCHAR(6) NOT NULL,
    role_id TINYINT NOT NULL,
    account VARCHAR(100) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    account_status VARCHAR(20) NOT NULL CONSTRAINT df_user_accounts_status DEFAULT ('ACTIVE'),
    last_login_at DATETIME2(0) NULL,
    created_at DATETIME2(0) NOT NULL CONSTRAINT df_user_accounts_created DEFAULT (SYSDATETIME()),
    updated_at DATETIME2(0) NOT NULL CONSTRAINT df_user_accounts_updated DEFAULT (SYSDATETIME()),
    CONSTRAINT pk_user_accounts PRIMARY KEY (user_id),
    CONSTRAINT uq_user_accounts_employee UNIQUE (employee_id),
    CONSTRAINT uq_user_accounts_account UNIQUE (account),
    CONSTRAINT fk_user_accounts_employee FOREIGN KEY (employee_id) REFERENCES dbo.employees(employee_id),
    CONSTRAINT fk_user_accounts_role FOREIGN KEY (role_id) REFERENCES dbo.roles(role_id)
);
GO

CREATE TABLE dbo.vehicles (
    vehicle_seq INT IDENTITY(1,1) NOT NULL,
    vehicle_id AS (CONVERT(VARCHAR(6), 'V' + RIGHT('000' + CONVERT(VARCHAR(3), vehicle_seq), 3))) PERSISTED NOT NULL,
    vin VARCHAR(17) NOT NULL,
    license_plate VARCHAR(15) NULL,
    brand NVARCHAR(50) NOT NULL,
    model_name NVARCHAR(100) NOT NULL,
    manufacture_year SMALLINT NOT NULL,
    color NVARCHAR(30) NULL,
    displacement INT NULL,
    mileage INT NOT NULL CONSTRAINT df_vehicles_mileage DEFAULT (0),
    acquisition_cost DECIMAL(12,2) NOT NULL CONSTRAINT df_vehicles_cost DEFAULT (0),
    current_status VARCHAR(30) NOT NULL CONSTRAINT df_vehicles_status DEFAULT ('STOCK'),
    note NVARCHAR(500) NULL,
    created_at DATETIME2(0) NOT NULL CONSTRAINT df_vehicles_created DEFAULT (SYSDATETIME()),
    updated_at DATETIME2(0) NOT NULL CONSTRAINT df_vehicles_updated DEFAULT (SYSDATETIME()),
    CONSTRAINT pk_vehicles PRIMARY KEY (vehicle_id),
    CONSTRAINT uq_vehicles_vin UNIQUE (vin),
    CONSTRAINT uq_vehicles_plate UNIQUE (license_plate),
    CONSTRAINT ck_vehicles_mileage CHECK (mileage >= 0),
    CONSTRAINT ck_vehicles_year CHECK (manufacture_year BETWEEN 1900 AND 2100)
);
GO

INSERT dbo.employee_positions(position_name, description) VALUES
(N'系統管理員', N'系統與帳號管理'),
(N'會計人員', N'帳務與財務管理'),
(N'業務人員', N'客戶與銷售管理');

INSERT dbo.roles(role_code, role_name, description) VALUES
('ADMIN', N'系統管理員', N'完整管理權限'),
('ACCOUNTING', N'會計人員', N'帳務及財務權限'),
('SALES', N'業務人員', N'客戶及銷售權限');
GO

/* ============================================================
   C. v3 業務字典、客戶流程與索引
   來源：020_deploy_sales_runtime_to_carerp.sql
   已移除既有結構檢查與 API Demo 測試資料。
   ============================================================ */
IF OBJECT_ID(N'dbo.customer_sources', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[customer_sources] (
        [source_code] VARCHAR(30) NOT NULL,
        [source_name] NVARCHAR(50) NOT NULL,
        [description] NVARCHAR(200) NULL,
        [sort_order] TINYINT NULL,
        [is_active] BIT NOT NULL
            CONSTRAINT [df_customer_sources_is_active] DEFAULT ((1)),
        CONSTRAINT [pk_customer_sources] PRIMARY KEY CLUSTERED ([source_code] ASC),
        CONSTRAINT [uq_customer_sources_name] UNIQUE NONCLUSTERED ([source_name] ASC)
    );
END;
GO

IF OBJECT_ID(N'dbo.customer_statuses', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[customer_statuses] (
        [customer_status_id] TINYINT IDENTITY(1,1) NOT NULL,
        [customer_status_code] VARCHAR(30) NOT NULL,
        [customer_status_name] NVARCHAR(50) NOT NULL,
        [sort_order] SMALLINT NOT NULL
            CONSTRAINT [df_customer_statuses_sort_order] DEFAULT (0),
        [is_active] BIT NOT NULL
            CONSTRAINT [df_customer_statuses_is_active] DEFAULT (1),
        CONSTRAINT [pk_customer_statuses] PRIMARY KEY CLUSTERED ([customer_status_id]),
        CONSTRAINT [uq_customer_statuses_code] UNIQUE ([customer_status_code]),
        CONSTRAINT [uq_customer_statuses_name] UNIQUE ([customer_status_name])
    );
END;
GO

IF OBJECT_ID(N'dbo.sales_stages', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[sales_stages] (
        [stage_code] VARCHAR(40) NOT NULL,
        [stage_name] NVARCHAR(50) NOT NULL,
        [sort_order] TINYINT NOT NULL,
        [is_active] BIT NOT NULL
            CONSTRAINT [df_sales_stages_is_active] DEFAULT ((1)),
        CONSTRAINT [pk_sales_stages] PRIMARY KEY CLUSTERED ([stage_code] ASC),
        CONSTRAINT [uq_sales_stages_name] UNIQUE NONCLUSTERED ([stage_name] ASC),
        CONSTRAINT [uq_sales_stages_sort_order] UNIQUE NONCLUSTERED ([sort_order] ASC)
    );
END;
GO

IF OBJECT_ID(N'dbo.opportunity_statuses', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[opportunity_statuses] (
        [status_code] VARCHAR(20) NOT NULL,
        [status_name] NVARCHAR(50) NOT NULL,
        CONSTRAINT [pk_opportunity_statuses] PRIMARY KEY CLUSTERED ([status_code] ASC),
        CONSTRAINT [uq_opportunity_statuses_name] UNIQUE NONCLUSTERED ([status_name] ASC)
    );
END;
GO

IF OBJECT_ID(N'dbo.activity_types', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[activity_types] (
        [activity_type_code] VARCHAR(30) NOT NULL,
        [activity_type_name] NVARCHAR(50) NOT NULL,
        [is_active] BIT NOT NULL
            CONSTRAINT [df_activity_types_is_active] DEFAULT ((1)),
        CONSTRAINT [pk_activity_types] PRIMARY KEY CLUSTERED ([activity_type_code] ASC),
        CONSTRAINT [uq_activity_types_name] UNIQUE NONCLUSTERED ([activity_type_name] ASC)
    );
END;
GO

IF OBJECT_ID(N'dbo.assignment_sources', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[assignment_sources] (
        [assignment_source_code] VARCHAR(30) NOT NULL,
        [assignment_source_name] NVARCHAR(50) NOT NULL,
        CONSTRAINT [pk_assignment_sources] PRIMARY KEY CLUSTERED ([assignment_source_code] ASC),
        CONSTRAINT [uq_assignment_sources_name] UNIQUE NONCLUSTERED ([assignment_source_name] ASC)
    );
END;
GO

IF OBJECT_ID(N'dbo.lost_reasons', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[lost_reasons] (
        [lost_reason_code] VARCHAR(30) NOT NULL,
        [lost_reason_name] NVARCHAR(50) NOT NULL,
        [is_active] BIT NOT NULL
            CONSTRAINT [df_lost_reasons_is_active] DEFAULT ((1)),
        CONSTRAINT [pk_lost_reasons] PRIMARY KEY CLUSTERED ([lost_reason_code] ASC),
        CONSTRAINT [uq_lost_reasons_name] UNIQUE NONCLUSTERED ([lost_reason_name] ASC)
    );
END;
GO

IF OBJECT_ID(N'dbo.follow_up_statuses', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[follow_up_statuses] (
        [follow_up_status_code] VARCHAR(20) NOT NULL,
        [follow_up_status_name] NVARCHAR(50) NOT NULL,
        CONSTRAINT [pk_follow_up_statuses] PRIMARY KEY CLUSTERED ([follow_up_status_code] ASC),
        CONSTRAINT [uq_follow_up_statuses_name] UNIQUE NONCLUSTERED ([follow_up_status_name] ASC)
    );
END;
GO

IF OBJECT_ID(N'dbo.follow_up_priorities', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[follow_up_priorities] (
        [priority_code] VARCHAR(20) NOT NULL,
        [priority_name] NVARCHAR(50) NOT NULL,
        [sort_order] TINYINT NOT NULL,
        [is_active] BIT NOT NULL
            CONSTRAINT [df_follow_up_priorities_is_active] DEFAULT ((1)),
        CONSTRAINT [pk_follow_up_priorities] PRIMARY KEY CLUSTERED ([priority_code] ASC),
        CONSTRAINT [uq_follow_up_priorities_name] UNIQUE NONCLUSTERED ([priority_name] ASC),
        CONSTRAINT [uq_follow_up_priorities_order] UNIQUE NONCLUSTERED ([sort_order] ASC)
    );
END;
GO

MERGE [dbo].[customer_sources] AS target
USING (
    VALUES
        ('website', N'官方網站', 1),
        ('line', N'LINE 官方帳號', 2),
        ('facebook', N'Facebook 廣告', 3),
        ('google', N'Google 搜尋', 4),
        ('walkIn', N'門市來客', 5),
        ('referral', N'舊客轉介紹', 6),
        ('instagram', N'Instagram', 7),
        ('event', N'活動名單', 8)
) AS source ([source_code], [source_name], [sort_order])
ON target.[source_code] = source.[source_code]
WHEN MATCHED THEN
    UPDATE SET
        target.[source_name] = source.[source_name],
        target.[sort_order] = source.[sort_order],
        target.[is_active] = 1
WHEN NOT MATCHED THEN
    INSERT ([source_code], [source_name], [sort_order], [is_active])
    VALUES (source.[source_code], source.[source_name], source.[sort_order], 1);
GO

MERGE [dbo].[customer_statuses] AS target
USING (
    VALUES
        ('NEW', N'新客戶', 10),
        ('FOLLOWING', N'追蹤中', 20),
        ('QUALIFIED', N'有效客戶', 30),
        ('CONVERTED', N'已成交', 40),
        ('INACTIVE', N'暫停追蹤', 90)
) AS source ([customer_status_code], [customer_status_name], [sort_order])
ON target.[customer_status_code] = source.[customer_status_code]
WHEN MATCHED THEN
    UPDATE SET
        target.[customer_status_name] = source.[customer_status_name],
        target.[sort_order] = source.[sort_order],
        target.[is_active] = 1
WHEN NOT MATCHED THEN
    INSERT ([customer_status_code], [customer_status_name], [sort_order], [is_active])
    VALUES (source.[customer_status_code], source.[customer_status_name], source.[sort_order], 1);
GO

MERGE [dbo].[sales_stages] AS target
USING (
    VALUES
        ('assignedCustomer', N'已分配客戶', 1),
        ('requirementConfirmed', N'需求已確認', 2),
        ('storeExperienceCompleted', N'已到店體驗', 3),
        ('quotationSent', N'報價已送出', 4),
        ('contractSigned', N'合約已簽署', 5),
        ('dealCompleted', N'交易已完成', 6)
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

MERGE [dbo].[opportunity_statuses] AS target
USING (
    VALUES
        ('open', N'進行中'),
        ('won', N'已成交'),
        ('lost', N'已流失'),
        ('cancelled', N'已取消')
) AS source ([status_code], [status_name])
ON target.[status_code] = source.[status_code]
WHEN MATCHED THEN
    UPDATE SET target.[status_name] = source.[status_name]
WHEN NOT MATCHED THEN
    INSERT ([status_code], [status_name])
    VALUES (source.[status_code], source.[status_name]);
GO

MERGE [dbo].[activity_types] AS target
USING (
    VALUES
        ('phoneCall', N'電話聯絡'),
        ('message', N'訊息聯繫'),
        ('vehicleViewing', N'到店看車'),
        ('testDrive', N'試乘'),
        ('quotation', N'報價'),
        ('contractDiscussion', N'合約討論'),
        ('followUp', N'追蹤')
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

MERGE [dbo].[assignment_sources] AS target
USING (
    VALUES
        ('manager', N'主管指派'),
        ('autoLoadBalance', N'自動負載分配'),
        ('manualAdjust', N'手動調整'),
        ('systemMigration', N'系統轉移')
) AS source ([assignment_source_code], [assignment_source_name])
ON target.[assignment_source_code] = source.[assignment_source_code]
WHEN MATCHED THEN
    UPDATE SET target.[assignment_source_name] = source.[assignment_source_name]
WHEN NOT MATCHED THEN
    INSERT ([assignment_source_code], [assignment_source_name])
    VALUES (source.[assignment_source_code], source.[assignment_source_name]);
GO

MERGE [dbo].[lost_reasons] AS target
USING (
    VALUES
        ('budget', N'預算不足'),
        ('timeline', N'購買時程不符'),
        ('competing', N'競品比較中'),
        ('interest', N'客戶興趣不足'),
        ('priceTooHigh', N'價格因素'),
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

MERGE [dbo].[follow_up_priorities] AS target
USING (
    VALUES
        ('normal', N'一般', 1),
        ('high', N'高', 2),
        ('urgent', N'緊急', 3)
) AS source ([priority_code], [priority_name], [sort_order])
ON target.[priority_code] = source.[priority_code]
WHEN MATCHED THEN
    UPDATE SET
        target.[priority_name] = source.[priority_name],
        target.[sort_order] = source.[sort_order],
        target.[is_active] = 1
WHEN NOT MATCHED THEN
    INSERT ([priority_code], [priority_name], [sort_order], [is_active])
    VALUES (source.[priority_code], source.[priority_name], source.[sort_order], 1);
GO

IF OBJECT_ID(N'dbo.customers', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[customers] (
        [customer_seq] INT IDENTITY (1, 1) NOT NULL,
        [customer_id] AS (
            CONVERT(VARCHAR(6), 'C' + RIGHT('000' + CONVERT(VARCHAR(3), [customer_seq]), 3))
        ) PERSISTED NOT NULL,
        [customer_name] NVARCHAR(100) NOT NULL,
        [customer_phone] VARCHAR(20) NOT NULL,
        [customer_email] VARCHAR(100) NULL,
        [customer_status_code] VARCHAR(30) NOT NULL,
        [source_code] VARCHAR(30) NOT NULL,
        [budget_min] DECIMAL(12, 2) NULL,
        [budget_max] DECIMAL(12, 2) NULL,
        [preferred_brand] NVARCHAR(50) NULL,
        [preferred_model] NVARCHAR(100) NULL,
        [note] NVARCHAR(500) NULL,
        [created_at] DATETIME2(0) NOT NULL
            CONSTRAINT [df_customers_created_at] DEFAULT (SYSDATETIME()),
        [updated_at] DATETIME2(0) NOT NULL
            CONSTRAINT [df_customers_updated_at] DEFAULT (SYSDATETIME()),
        CONSTRAINT [pk_customers] PRIMARY KEY CLUSTERED ([customer_id] ASC),
        CONSTRAINT [uq_customers_phone] UNIQUE NONCLUSTERED ([customer_phone] ASC),
        CONSTRAINT [ck_customers_budget]
            CHECK (
                ([budget_min] IS NULL OR [budget_min] >= 0)
                AND ([budget_max] IS NULL OR [budget_max] >= 0)
                AND ([budget_min] IS NULL OR [budget_max] IS NULL OR [budget_min] <= [budget_max])
            )
    );
END;
GO

IF OBJECT_ID(N'dbo.customer_assignments', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[customer_assignments] (
        [assignment_seq] INT IDENTITY (1, 1) NOT NULL,
        [assignment_id] AS (
            CONVERT(VARCHAR(6), 'A' + RIGHT('000' + CONVERT(VARCHAR(3), [assignment_seq]), 3))
        ) PERSISTED NOT NULL,
        [customer_id] VARCHAR(6) NOT NULL,
        [salesperson_id] VARCHAR(6) NOT NULL,
        [assignment_source_code] VARCHAR(30) NOT NULL,
        [assigned_at] DATETIME2(0) NOT NULL
            CONSTRAINT [df_customer_assignments_assigned_at] DEFAULT (SYSDATETIME()),
        [unassigned_at] DATETIME2(0) NULL,
        [is_current] BIT NOT NULL
            CONSTRAINT [df_customer_assignments_is_current] DEFAULT ((1)),
        [note] NVARCHAR(500) NULL,
        [created_at] DATETIME2(0) NOT NULL
            CONSTRAINT [df_customer_assignments_created_at] DEFAULT (SYSDATETIME()),
        CONSTRAINT [pk_customer_assignments] PRIMARY KEY CLUSTERED ([assignment_id] ASC),
        CONSTRAINT [ck_customer_assignments_dates]
            CHECK ([unassigned_at] IS NULL OR [unassigned_at] >= [assigned_at]),
        CONSTRAINT [ck_customer_assignments_current_state]
            CHECK (([is_current] = 1 AND [unassigned_at] IS NULL) OR ([is_current] = 0))
    );
END;
GO

IF OBJECT_ID(N'dbo.sales_opportunities', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[sales_opportunities] (
        [opportunity_seq] INT IDENTITY (1, 1) NOT NULL,
        [opportunity_id] AS (
            CONVERT(VARCHAR(6), 'OPP' + RIGHT('000' + CONVERT(VARCHAR(3), [opportunity_seq]), 3))
        ) PERSISTED NOT NULL,
        [customer_id] VARCHAR(6) NOT NULL,
        [salesperson_id] VARCHAR(6) NOT NULL,
        [stage_code] VARCHAR(40) NOT NULL
            CONSTRAINT [df_sales_opportunities_stage] DEFAULT ('assignedCustomer'),
        [status_code] VARCHAR(20) NOT NULL
            CONSTRAINT [df_sales_opportunities_status] DEFAULT ('open'),
        [expected_amount] DECIMAL(12, 2) NULL,
        [quoted_amount] DECIMAL(12, 2) NULL,
        [probability] DECIMAL(5, 2) NOT NULL
            CONSTRAINT [df_sales_opportunities_probability] DEFAULT ((0.00)),
        [expected_close_date] DATE NULL,
        [completed_at] DATETIME2(0) NULL,
        [lost_at] DATETIME2(0) NULL,
        [lost_stage_code] VARCHAR(40) NULL,
        [closed_at] DATETIME2(0) NULL,
        [lost_reason_code] VARCHAR(30) NULL,
        [note] NVARCHAR(500) NULL,
        [created_at] DATETIME2(0) NOT NULL
            CONSTRAINT [df_sales_opportunities_created_at] DEFAULT (SYSDATETIME()),
        [updated_at] DATETIME2(0) NOT NULL
            CONSTRAINT [df_sales_opportunities_updated_at] DEFAULT (SYSDATETIME()),
        CONSTRAINT [pk_sales_opportunities] PRIMARY KEY CLUSTERED ([opportunity_id] ASC),
        CONSTRAINT [ck_sales_opportunities_probability] CHECK ([probability] BETWEEN 0 AND 100),
        CONSTRAINT [ck_sales_opportunities_amounts]
            CHECK (([expected_amount] IS NULL OR [expected_amount] >= 0)
                AND ([quoted_amount] IS NULL OR [quoted_amount] >= 0)),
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
END;
GO

IF OBJECT_ID(N'dbo.sales_activities', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[sales_activities] (
        [activity_seq] INT IDENTITY (1, 1) NOT NULL,
        [activity_id] AS (
            CONVERT(VARCHAR(10), 'ACT' + RIGHT('0000' + CONVERT(VARCHAR(4), [activity_seq]), 4))
        ) PERSISTED NOT NULL,
        [customer_id] VARCHAR(6) NOT NULL,
        [salesperson_id] VARCHAR(6) NOT NULL,
        [opportunity_id] VARCHAR(6) NULL,
        [activity_type_code] VARCHAR(30) NOT NULL,
        [activity_at] DATETIME2(0) NOT NULL,
        [summary] NVARCHAR(500) NOT NULL,
        [result] NVARCHAR(200) NULL,
        [note] NVARCHAR(500) NULL,
        [created_at] DATETIME2(0) NOT NULL
            CONSTRAINT [df_sales_activities_created_at] DEFAULT (SYSDATETIME()),
        CONSTRAINT [pk_sales_activities] PRIMARY KEY CLUSTERED ([activity_id] ASC)
    );
END;
GO

IF OBJECT_ID(N'dbo.customer_follow_ups', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[customer_follow_ups] (
        [follow_up_seq] INT IDENTITY (1, 1) NOT NULL,
        [follow_up_id] AS (
            CONVERT(VARCHAR(10), 'FU' + RIGHT('000' + CONVERT(VARCHAR(3), [follow_up_seq]), 3))
        ) PERSISTED NOT NULL,
        [customer_id] VARCHAR(6) NOT NULL,
        [salesperson_id] VARCHAR(6) NOT NULL,
        [opportunity_id] VARCHAR(6) NULL,
        [follow_up_type_code] VARCHAR(30) NOT NULL,
        [scheduled_at] DATETIME2(0) NOT NULL,
        [priority_code] VARCHAR(20) NOT NULL
            CONSTRAINT [df_customer_follow_ups_priority] DEFAULT ('normal'),
        [status_code] VARCHAR(20) NOT NULL
            CONSTRAINT [df_customer_follow_ups_status] DEFAULT ('scheduled'),
        [purpose] NVARCHAR(500) NOT NULL,
        [result] NVARCHAR(200) NULL,
        [completion_summary] NVARCHAR(500) NULL,
        [completed_at] DATETIME2(0) NULL,
        [cancelled_at] DATETIME2(0) NULL,
        [note] NVARCHAR(500) NULL,
        [created_at] DATETIME2(0) NOT NULL
            CONSTRAINT [df_customer_follow_ups_created_at] DEFAULT (SYSDATETIME()),
        [updated_at] DATETIME2(0) NOT NULL
            CONSTRAINT [df_customer_follow_ups_updated_at] DEFAULT (SYSDATETIME()),
        CONSTRAINT [pk_customer_follow_ups] PRIMARY KEY CLUSTERED ([follow_up_id] ASC),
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
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = N'ix_customers_status_created'
      AND object_id = OBJECT_ID(N'dbo.customers')
)
BEGIN
    CREATE INDEX [ix_customers_status_created]
    ON [dbo].[customers] ([customer_status_code], [created_at] DESC);
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = N'ix_customers_source'
      AND object_id = OBJECT_ID(N'dbo.customers')
)
BEGIN
    CREATE INDEX [ix_customers_source]
    ON [dbo].[customers] ([source_code]);
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = N'ux_customer_assignments_current_customer'
      AND object_id = OBJECT_ID(N'dbo.customer_assignments')
)
BEGIN
    CREATE UNIQUE INDEX [ux_customer_assignments_current_customer]
    ON [dbo].[customer_assignments] ([customer_id])
    WHERE [is_current] = 1;
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = N'ix_customer_assignments_salesperson_current'
      AND object_id = OBJECT_ID(N'dbo.customer_assignments')
)
BEGIN
    CREATE INDEX [ix_customer_assignments_salesperson_current]
    ON [dbo].[customer_assignments] (
        [salesperson_id],
        [is_current],
        [assigned_at] DESC
    );
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = N'ix_customer_assignments_customer_history'
      AND object_id = OBJECT_ID(N'dbo.customer_assignments')
)
BEGIN
    CREATE INDEX [ix_customer_assignments_customer_history]
    ON [dbo].[customer_assignments] (
        [customer_id],
        [assigned_at] DESC
    );
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = N'ix_sales_opportunities_owner_status_stage'
      AND object_id = OBJECT_ID(N'dbo.sales_opportunities')
)
BEGIN
    CREATE INDEX [ix_sales_opportunities_owner_status_stage]
    ON [dbo].[sales_opportunities] ([salesperson_id], [status_code], [stage_code]);
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = N'ix_sales_opportunities_customer_created'
      AND object_id = OBJECT_ID(N'dbo.sales_opportunities')
)
BEGIN
    CREATE INDEX [ix_sales_opportunities_customer_created]
    ON [dbo].[sales_opportunities] ([customer_id], [created_at] DESC);
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = N'ix_sales_opportunities_period'
      AND object_id = OBJECT_ID(N'dbo.sales_opportunities')
)
BEGIN
    CREATE INDEX [ix_sales_opportunities_period]
    ON [dbo].[sales_opportunities] ([created_at], [status_code], [completed_at]);
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = N'ix_sales_activities_customer_time'
      AND object_id = OBJECT_ID(N'dbo.sales_activities')
)
BEGIN
    CREATE INDEX [ix_sales_activities_customer_time]
    ON [dbo].[sales_activities] ([customer_id], [activity_at] DESC);
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = N'ix_sales_activities_salesperson_time'
      AND object_id = OBJECT_ID(N'dbo.sales_activities')
)
BEGIN
    CREATE INDEX [ix_sales_activities_salesperson_time]
    ON [dbo].[sales_activities] ([salesperson_id], [activity_at] DESC);
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = N'ix_sales_activities_opportunity'
      AND object_id = OBJECT_ID(N'dbo.sales_activities')
)
BEGIN
    CREATE INDEX [ix_sales_activities_opportunity]
    ON [dbo].[sales_activities] ([opportunity_id])
    WHERE [opportunity_id] IS NOT NULL;
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = N'ix_customer_follow_ups_salesperson_schedule'
      AND object_id = OBJECT_ID(N'dbo.customer_follow_ups')
)
BEGIN
    CREATE INDEX [ix_customer_follow_ups_salesperson_schedule]
    ON [dbo].[customer_follow_ups] ([salesperson_id], [status_code], [scheduled_at]);
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = N'ix_customer_follow_ups_customer_schedule'
      AND object_id = OBJECT_ID(N'dbo.customer_follow_ups')
)
BEGIN
    CREATE INDEX [ix_customer_follow_ups_customer_schedule]
    ON [dbo].[customer_follow_ups] ([customer_id], [scheduled_at] DESC);
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = N'ix_customer_follow_ups_opportunity'
      AND object_id = OBJECT_ID(N'dbo.customer_follow_ups')
)
BEGIN
    CREATE INDEX [ix_customer_follow_ups_opportunity]
    ON [dbo].[customer_follow_ups] ([opportunity_id])
    WHERE [opportunity_id] IS NOT NULL;
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.foreign_keys
    WHERE name = N'fk_customers_status'
      AND parent_object_id = OBJECT_ID(N'dbo.customers')
)
BEGIN
    ALTER TABLE [dbo].[customers]
    ADD CONSTRAINT [fk_customers_status]
        FOREIGN KEY ([customer_status_code])
        REFERENCES [dbo].[customer_statuses] ([customer_status_code]);
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.foreign_keys
    WHERE name = N'fk_customers_source'
      AND parent_object_id = OBJECT_ID(N'dbo.customers')
)
BEGIN
    ALTER TABLE [dbo].[customers]
    ADD CONSTRAINT [fk_customers_source]
        FOREIGN KEY ([source_code])
        REFERENCES [dbo].[customer_sources] ([source_code]);
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.foreign_keys
    WHERE name = N'fk_customer_assignments_customer'
      AND parent_object_id = OBJECT_ID(N'dbo.customer_assignments')
)
BEGIN
    ALTER TABLE [dbo].[customer_assignments]
    ADD CONSTRAINT [fk_customer_assignments_customer]
        FOREIGN KEY ([customer_id])
        REFERENCES [dbo].[customers] ([customer_id]);
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.foreign_keys
    WHERE name = N'fk_customer_assignments_salesperson'
      AND parent_object_id = OBJECT_ID(N'dbo.customer_assignments')
)
BEGIN
    ALTER TABLE [dbo].[customer_assignments]
    ADD CONSTRAINT [fk_customer_assignments_salesperson]
        FOREIGN KEY ([salesperson_id])
        REFERENCES [dbo].[salespersons] ([salesperson_id]);
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.foreign_keys
    WHERE name = N'fk_customer_assignments_source'
      AND parent_object_id = OBJECT_ID(N'dbo.customer_assignments')
)
BEGIN
    ALTER TABLE [dbo].[customer_assignments]
    ADD CONSTRAINT [fk_customer_assignments_source]
        FOREIGN KEY ([assignment_source_code])
        REFERENCES [dbo].[assignment_sources] ([assignment_source_code]);
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.foreign_keys
    WHERE name = N'fk_sales_opportunities_customer'
      AND parent_object_id = OBJECT_ID(N'dbo.sales_opportunities')
)
BEGIN
    ALTER TABLE [dbo].[sales_opportunities]
    ADD CONSTRAINT [fk_sales_opportunities_customer]
        FOREIGN KEY ([customer_id])
        REFERENCES [dbo].[customers] ([customer_id]);
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.foreign_keys
    WHERE name = N'fk_sales_opportunities_salesperson'
      AND parent_object_id = OBJECT_ID(N'dbo.sales_opportunities')
)
BEGIN
    ALTER TABLE [dbo].[sales_opportunities]
    ADD CONSTRAINT [fk_sales_opportunities_salesperson]
        FOREIGN KEY ([salesperson_id])
        REFERENCES [dbo].[salespersons] ([salesperson_id]);
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.foreign_keys
    WHERE name = N'fk_sales_opportunities_stage'
      AND parent_object_id = OBJECT_ID(N'dbo.sales_opportunities')
)
BEGIN
    ALTER TABLE [dbo].[sales_opportunities]
    ADD CONSTRAINT [fk_sales_opportunities_stage]
        FOREIGN KEY ([stage_code])
        REFERENCES [dbo].[sales_stages] ([stage_code]);
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.foreign_keys
    WHERE name = N'fk_sales_opportunities_status'
      AND parent_object_id = OBJECT_ID(N'dbo.sales_opportunities')
)
BEGIN
    ALTER TABLE [dbo].[sales_opportunities]
    ADD CONSTRAINT [fk_sales_opportunities_status]
        FOREIGN KEY ([status_code])
        REFERENCES [dbo].[opportunity_statuses] ([status_code]);
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.foreign_keys
    WHERE name = N'fk_sales_opportunities_lost_stage'
      AND parent_object_id = OBJECT_ID(N'dbo.sales_opportunities')
)
BEGIN
    ALTER TABLE [dbo].[sales_opportunities]
    ADD CONSTRAINT [fk_sales_opportunities_lost_stage]
        FOREIGN KEY ([lost_stage_code])
        REFERENCES [dbo].[sales_stages] ([stage_code]);
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.foreign_keys
    WHERE name = N'fk_sales_opportunities_lost_reason'
      AND parent_object_id = OBJECT_ID(N'dbo.sales_opportunities')
)
BEGIN
    ALTER TABLE [dbo].[sales_opportunities]
    ADD CONSTRAINT [fk_sales_opportunities_lost_reason]
        FOREIGN KEY ([lost_reason_code])
        REFERENCES [dbo].[lost_reasons] ([lost_reason_code]);
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.foreign_keys
    WHERE name = N'fk_sales_activities_customer'
      AND parent_object_id = OBJECT_ID(N'dbo.sales_activities')
)
BEGIN
    ALTER TABLE [dbo].[sales_activities]
    ADD CONSTRAINT [fk_sales_activities_customer]
        FOREIGN KEY ([customer_id])
        REFERENCES [dbo].[customers] ([customer_id]);
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.foreign_keys
    WHERE name = N'fk_sales_activities_salesperson'
      AND parent_object_id = OBJECT_ID(N'dbo.sales_activities')
)
BEGIN
    ALTER TABLE [dbo].[sales_activities]
    ADD CONSTRAINT [fk_sales_activities_salesperson]
        FOREIGN KEY ([salesperson_id])
        REFERENCES [dbo].[salespersons] ([salesperson_id]);
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.foreign_keys
    WHERE name = N'fk_sales_activities_opportunity'
      AND parent_object_id = OBJECT_ID(N'dbo.sales_activities')
)
BEGIN
    ALTER TABLE [dbo].[sales_activities]
    ADD CONSTRAINT [fk_sales_activities_opportunity]
        FOREIGN KEY ([opportunity_id])
        REFERENCES [dbo].[sales_opportunities] ([opportunity_id]);
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.foreign_keys
    WHERE name = N'fk_sales_activities_type'
      AND parent_object_id = OBJECT_ID(N'dbo.sales_activities')
)
BEGIN
    ALTER TABLE [dbo].[sales_activities]
    ADD CONSTRAINT [fk_sales_activities_type]
        FOREIGN KEY ([activity_type_code])
        REFERENCES [dbo].[activity_types] ([activity_type_code]);
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.foreign_keys
    WHERE name = N'fk_customer_follow_ups_customer'
      AND parent_object_id = OBJECT_ID(N'dbo.customer_follow_ups')
)
BEGIN
    ALTER TABLE [dbo].[customer_follow_ups]
    ADD CONSTRAINT [fk_customer_follow_ups_customer]
        FOREIGN KEY ([customer_id])
        REFERENCES [dbo].[customers] ([customer_id]);
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.foreign_keys
    WHERE name = N'fk_customer_follow_ups_salesperson'
      AND parent_object_id = OBJECT_ID(N'dbo.customer_follow_ups')
)
BEGIN
    ALTER TABLE [dbo].[customer_follow_ups]
    ADD CONSTRAINT [fk_customer_follow_ups_salesperson]
        FOREIGN KEY ([salesperson_id])
        REFERENCES [dbo].[salespersons] ([salesperson_id]);
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.foreign_keys
    WHERE name = N'fk_customer_follow_ups_opportunity'
      AND parent_object_id = OBJECT_ID(N'dbo.customer_follow_ups')
)
BEGIN
    ALTER TABLE [dbo].[customer_follow_ups]
    ADD CONSTRAINT [fk_customer_follow_ups_opportunity]
        FOREIGN KEY ([opportunity_id])
        REFERENCES [dbo].[sales_opportunities] ([opportunity_id]);
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.foreign_keys
    WHERE name = N'fk_customer_follow_ups_type'
      AND parent_object_id = OBJECT_ID(N'dbo.customer_follow_ups')
)
BEGIN
    ALTER TABLE [dbo].[customer_follow_ups]
    ADD CONSTRAINT [fk_customer_follow_ups_type]
        FOREIGN KEY ([follow_up_type_code])
        REFERENCES [dbo].[activity_types] ([activity_type_code]);
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.foreign_keys
    WHERE name = N'fk_customer_follow_ups_priority'
      AND parent_object_id = OBJECT_ID(N'dbo.customer_follow_ups')
)
BEGIN
    ALTER TABLE [dbo].[customer_follow_ups]
    ADD CONSTRAINT [fk_customer_follow_ups_priority]
        FOREIGN KEY ([priority_code])
        REFERENCES [dbo].[follow_up_priorities] ([priority_code]);
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.foreign_keys
    WHERE name = N'fk_customer_follow_ups_status'
      AND parent_object_id = OBJECT_ID(N'dbo.customer_follow_ups')
)
BEGIN
    ALTER TABLE [dbo].[customer_follow_ups]
    ADD CONSTRAINT [fk_customer_follow_ups_status]
        FOREIGN KEY ([status_code])
        REFERENCES [dbo].[follow_up_statuses] ([follow_up_status_code]);
END;
GO

/* ============================================================
   D. 訂單、採購、整備、帳務與文件
   ============================================================ */
CREATE TABLE dbo.orders (
    order_seq INT IDENTITY(1,1) NOT NULL,
    order_id AS (CONVERT(VARCHAR(6), 'O' + RIGHT('000' + CONVERT(VARCHAR(3), order_seq), 3))) PERSISTED NOT NULL,
    customer_id VARCHAR(6) NOT NULL,
    vehicle_id VARCHAR(6) NOT NULL,
    salesperson_id VARCHAR(6) NOT NULL,
    opportunity_id VARCHAR(6) NULL,
    order_date DATE NOT NULL,
    total_amount DECIMAL(12,2) NOT NULL,
    payment_method VARCHAR(30) NULL,
    order_status VARCHAR(20) NOT NULL CONSTRAINT df_orders_status DEFAULT ('PENDING'),
    delivery_date DATE NULL,
    note NVARCHAR(500) NULL,
    created_at DATETIME2(0) NOT NULL CONSTRAINT df_orders_created DEFAULT (SYSDATETIME()),
    updated_at DATETIME2(0) NOT NULL CONSTRAINT df_orders_updated DEFAULT (SYSDATETIME()),
    CONSTRAINT pk_orders PRIMARY KEY (order_id),
    CONSTRAINT uq_orders_vehicle UNIQUE (vehicle_id),
    CONSTRAINT fk_orders_customer FOREIGN KEY (customer_id) REFERENCES dbo.customers(customer_id),
    CONSTRAINT fk_orders_vehicle FOREIGN KEY (vehicle_id) REFERENCES dbo.vehicles(vehicle_id),
    CONSTRAINT fk_orders_salesperson FOREIGN KEY (salesperson_id) REFERENCES dbo.salespersons(salesperson_id),
    CONSTRAINT fk_orders_opportunity FOREIGN KEY (opportunity_id) REFERENCES dbo.sales_opportunities(opportunity_id),
    CONSTRAINT ck_orders_amount CHECK (total_amount >= 0)
);
GO

CREATE TABLE dbo.procurements (
    procurement_seq INT IDENTITY(1,1) NOT NULL,
    procurement_id AS (CONVERT(VARCHAR(6), 'P' + RIGHT('000' + CONVERT(VARCHAR(3), procurement_seq), 3))) PERSISTED NOT NULL,
    vehicle_id VARCHAR(6) NOT NULL,
    supplier_name NVARCHAR(100) NOT NULL,
    seller_id_number VARCHAR(20) NULL,
    procurement_date DATE NOT NULL,
    purchase_price DECIMAL(12,2) NOT NULL,
    buyer_employee_id VARCHAR(6) NOT NULL,
    procurement_status VARCHAR(20) NOT NULL CONSTRAINT df_procurements_status DEFAULT ('PENDING'),
    reviewed_by_employee_id VARCHAR(6) NULL,
    reviewed_at DATETIME2(0) NULL,
    note NVARCHAR(500) NULL,
    created_at DATETIME2(0) NOT NULL CONSTRAINT df_procurements_created DEFAULT (SYSDATETIME()),
    updated_at DATETIME2(0) NOT NULL CONSTRAINT df_procurements_updated DEFAULT (SYSDATETIME()),
    CONSTRAINT pk_procurements PRIMARY KEY (procurement_id),
    CONSTRAINT uq_procurements_vehicle UNIQUE (vehicle_id),
    CONSTRAINT fk_procurements_vehicle FOREIGN KEY (vehicle_id) REFERENCES dbo.vehicles(vehicle_id),
    CONSTRAINT fk_procurements_buyer FOREIGN KEY (buyer_employee_id) REFERENCES dbo.employees(employee_id),
    CONSTRAINT fk_procurements_reviewer FOREIGN KEY (reviewed_by_employee_id) REFERENCES dbo.employees(employee_id),
    CONSTRAINT ck_procurements_price CHECK (purchase_price >= 0)
);
GO

CREATE TABLE dbo.vehicle_maintenance (
    maintenance_seq INT IDENTITY(1,1) NOT NULL,
    maintenance_id AS (CONVERT(VARCHAR(6), 'M' + RIGHT('000' + CONVERT(VARCHAR(3), maintenance_seq), 3))) PERSISTED NOT NULL,
    vehicle_id VARCHAR(6) NOT NULL,
    maintenance_type NVARCHAR(50) NOT NULL,
    vendor_name NVARCHAR(100) NULL,
    maintenance_date DATE NOT NULL,
    cost_amount DECIMAL(12,2) NOT NULL,
    maintenance_status VARCHAR(20) NOT NULL CONSTRAINT df_maintenance_status DEFAULT ('PENDING'),
    handled_by_employee_id VARCHAR(6) NULL,
    note NVARCHAR(500) NULL,
    created_at DATETIME2(0) NOT NULL CONSTRAINT df_maintenance_created DEFAULT (SYSDATETIME()),
    updated_at DATETIME2(0) NOT NULL CONSTRAINT df_maintenance_updated DEFAULT (SYSDATETIME()),
    CONSTRAINT pk_vehicle_maintenance PRIMARY KEY (maintenance_id),
    CONSTRAINT fk_maintenance_vehicle FOREIGN KEY (vehicle_id) REFERENCES dbo.vehicles(vehicle_id),
    CONSTRAINT fk_maintenance_employee FOREIGN KEY (handled_by_employee_id) REFERENCES dbo.employees(employee_id),
    CONSTRAINT ck_maintenance_cost CHECK (cost_amount >= 0)
);
GO

CREATE TABLE dbo.accounting_statuses (
    status_code VARCHAR(30) NOT NULL,
    status_name NVARCHAR(50) NOT NULL,
    description NVARCHAR(200) NULL,
    sort_order TINYINT NULL,
    is_active BIT NOT NULL CONSTRAINT df_accounting_statuses_active DEFAULT (1),
    CONSTRAINT pk_accounting_statuses PRIMARY KEY (status_code)
);
GO

CREATE TABLE dbo.accounting_entry_types (
    entry_type_code VARCHAR(30) NOT NULL,
    entry_type_name NVARCHAR(50) NOT NULL,
    cash_effect SMALLINT NOT NULL,
    revenue_effect SMALLINT NOT NULL,
    description NVARCHAR(200) NULL,
    is_active BIT NOT NULL CONSTRAINT df_accounting_entry_types_active DEFAULT (1),
    CONSTRAINT pk_accounting_entry_types PRIMARY KEY (entry_type_code),
    CONSTRAINT ck_accounting_entry_cash CHECK (cash_effect IN (-1,0,1)),
    CONSTRAINT ck_accounting_entry_revenue CHECK (revenue_effect IN (-1,0,1))
);
GO

CREATE TABLE dbo.accounting_sales (
    accounting_sales_seq INT IDENTITY(1,1) NOT NULL,
    accounting_sales_id AS (CONVERT(VARCHAR(8), 'AS' + RIGHT('000000' + CONVERT(VARCHAR(6), accounting_sales_seq), 6))) PERSISTED NOT NULL,
    order_id VARCHAR(6) NOT NULL,
    status_code VARCHAR(30) NOT NULL,
    total_amount DECIMAL(12,2) NOT NULL,
    received_amount DECIMAL(12,2) NOT NULL CONSTRAINT df_accounting_sales_received DEFAULT (0),
    balance_due AS (total_amount - received_amount) PERSISTED,
    invoice_number VARCHAR(30) NULL,
    billing_date DATE NOT NULL,
    due_date DATE NULL,
    paid_date DATE NULL,
    handled_by_employee_id VARCHAR(6) NOT NULL,
    reviewed_by_employee_id VARCHAR(6) NULL,
    note NVARCHAR(500) NULL,
    created_at DATETIME2(0) NOT NULL CONSTRAINT df_accounting_sales_created DEFAULT (SYSDATETIME()),
    updated_at DATETIME2(0) NOT NULL CONSTRAINT df_accounting_sales_updated DEFAULT (SYSDATETIME()),
    CONSTRAINT pk_accounting_sales PRIMARY KEY (accounting_sales_id),
    CONSTRAINT uq_accounting_sales_order UNIQUE (order_id),
    CONSTRAINT fk_accounting_sales_order FOREIGN KEY (order_id) REFERENCES dbo.orders(order_id),
    CONSTRAINT fk_accounting_sales_status FOREIGN KEY (status_code) REFERENCES dbo.accounting_statuses(status_code),
    CONSTRAINT fk_accounting_sales_handler FOREIGN KEY (handled_by_employee_id) REFERENCES dbo.employees(employee_id),
    CONSTRAINT fk_accounting_sales_reviewer FOREIGN KEY (reviewed_by_employee_id) REFERENCES dbo.employees(employee_id),
    CONSTRAINT ck_accounting_sales_amount CHECK (total_amount >= 0 AND received_amount >= 0 AND received_amount <= total_amount)
);
GO

CREATE TABLE dbo.accounting_sales_entries (
    sales_entry_id BIGINT IDENTITY(1,1) NOT NULL,
    accounting_sales_id VARCHAR(8) NOT NULL,
    entry_type_code VARCHAR(30) NOT NULL,
    amount DECIMAL(12,2) NOT NULL,
    occurred_at DATETIME2(0) NOT NULL,
    reference_no VARCHAR(100) NULL,
    handled_by_user_id INT NOT NULL,
    is_voided BIT NOT NULL CONSTRAINT df_sales_entries_voided DEFAULT (0),
    voided_at DATETIME2(0) NULL,
    voided_by_user_id INT NULL,
    note NVARCHAR(500) NULL,
    created_at DATETIME2(0) NOT NULL CONSTRAINT df_sales_entries_created DEFAULT (SYSDATETIME()),
    CONSTRAINT pk_accounting_sales_entries PRIMARY KEY (sales_entry_id),
    CONSTRAINT fk_sales_entries_master FOREIGN KEY (accounting_sales_id) REFERENCES dbo.accounting_sales(accounting_sales_id),
    CONSTRAINT fk_sales_entries_type FOREIGN KEY (entry_type_code) REFERENCES dbo.accounting_entry_types(entry_type_code),
    CONSTRAINT fk_sales_entries_handler FOREIGN KEY (handled_by_user_id) REFERENCES dbo.user_accounts(user_id),
    CONSTRAINT fk_sales_entries_voider FOREIGN KEY (voided_by_user_id) REFERENCES dbo.user_accounts(user_id),
    CONSTRAINT ck_sales_entries_amount CHECK (amount > 0)
);
GO

CREATE TABLE dbo.accounting_purchases (
    accounting_purchase_seq INT IDENTITY(1,1) NOT NULL,
    accounting_purchase_id AS (CONVERT(VARCHAR(8), 'AP' + RIGHT('000000' + CONVERT(VARCHAR(6), accounting_purchase_seq), 6))) PERSISTED NOT NULL,
    source_type VARCHAR(20) NOT NULL,
    procurement_id VARCHAR(6) NULL,
    maintenance_id VARCHAR(6) NULL,
    status_code VARCHAR(30) NOT NULL,
    total_amount DECIMAL(12,2) NOT NULL,
    paid_amount DECIMAL(12,2) NOT NULL CONSTRAINT df_accounting_purchases_paid DEFAULT (0),
    balance_payable AS (total_amount - paid_amount) PERSISTED,
    billing_date DATE NOT NULL,
    due_date DATE NULL,
    paid_date DATE NULL,
    handled_by_employee_id VARCHAR(6) NOT NULL,
    reviewed_by_employee_id VARCHAR(6) NULL,
    note NVARCHAR(500) NULL,
    created_at DATETIME2(0) NOT NULL CONSTRAINT df_accounting_purchases_created DEFAULT (SYSDATETIME()),
    updated_at DATETIME2(0) NOT NULL CONSTRAINT df_accounting_purchases_updated DEFAULT (SYSDATETIME()),
    CONSTRAINT pk_accounting_purchases PRIMARY KEY (accounting_purchase_id),
    CONSTRAINT fk_accounting_purchases_procurement FOREIGN KEY (procurement_id) REFERENCES dbo.procurements(procurement_id),
    CONSTRAINT fk_accounting_purchases_maintenance FOREIGN KEY (maintenance_id) REFERENCES dbo.vehicle_maintenance(maintenance_id),
    CONSTRAINT fk_accounting_purchases_status FOREIGN KEY (status_code) REFERENCES dbo.accounting_statuses(status_code),
    CONSTRAINT fk_accounting_purchases_handler FOREIGN KEY (handled_by_employee_id) REFERENCES dbo.employees(employee_id),
    CONSTRAINT fk_accounting_purchases_reviewer FOREIGN KEY (reviewed_by_employee_id) REFERENCES dbo.employees(employee_id),
    CONSTRAINT ck_accounting_purchases_source CHECK ((source_type='PROCUREMENT' AND procurement_id IS NOT NULL AND maintenance_id IS NULL) OR (source_type='MAINTENANCE' AND maintenance_id IS NOT NULL AND procurement_id IS NULL)),
    CONSTRAINT ck_accounting_purchases_amount CHECK (total_amount >= 0 AND paid_amount >= 0 AND paid_amount <= total_amount)
);
GO

CREATE TABLE dbo.accounting_purchase_entries (
    purchase_entry_id BIGINT IDENTITY(1,1) NOT NULL,
    accounting_purchase_id VARCHAR(8) NOT NULL,
    entry_type_code VARCHAR(30) NOT NULL,
    amount DECIMAL(12,2) NOT NULL,
    occurred_at DATETIME2(0) NOT NULL,
    reference_no VARCHAR(100) NULL,
    handled_by_user_id INT NOT NULL,
    is_voided BIT NOT NULL CONSTRAINT df_purchase_entries_voided DEFAULT (0),
    voided_at DATETIME2(0) NULL,
    voided_by_user_id INT NULL,
    note NVARCHAR(500) NULL,
    created_at DATETIME2(0) NOT NULL CONSTRAINT df_purchase_entries_created DEFAULT (SYSDATETIME()),
    CONSTRAINT pk_accounting_purchase_entries PRIMARY KEY (purchase_entry_id),
    CONSTRAINT fk_purchase_entries_master FOREIGN KEY (accounting_purchase_id) REFERENCES dbo.accounting_purchases(accounting_purchase_id),
    CONSTRAINT fk_purchase_entries_type FOREIGN KEY (entry_type_code) REFERENCES dbo.accounting_entry_types(entry_type_code),
    CONSTRAINT fk_purchase_entries_handler FOREIGN KEY (handled_by_user_id) REFERENCES dbo.user_accounts(user_id),
    CONSTRAINT fk_purchase_entries_voider FOREIGN KEY (voided_by_user_id) REFERENCES dbo.user_accounts(user_id),
    CONSTRAINT ck_purchase_entries_amount CHECK (amount > 0)
);
GO

CREATE TABLE dbo.sales_commissions (
    commission_id BIGINT IDENTITY(1,1) NOT NULL,
    order_id VARCHAR(6) NOT NULL,
    salesperson_id VARCHAR(6) NOT NULL,
    commission_rate DECIMAL(5,2) NULL,
    commission_amount DECIMAL(12,2) NOT NULL,
    commission_status VARCHAR(20) NOT NULL CONSTRAINT df_commissions_status DEFAULT ('PENDING'),
    approved_by_employee_id VARCHAR(6) NULL,
    approved_at DATETIME2(0) NULL,
    paid_at DATETIME2(0) NULL,
    note NVARCHAR(500) NULL,
    created_at DATETIME2(0) NOT NULL CONSTRAINT df_commissions_created DEFAULT (SYSDATETIME()),
    updated_at DATETIME2(0) NOT NULL CONSTRAINT df_commissions_updated DEFAULT (SYSDATETIME()),
    CONSTRAINT pk_sales_commissions PRIMARY KEY (commission_id),
    CONSTRAINT uq_sales_commissions_order UNIQUE (order_id),
    CONSTRAINT fk_commissions_order FOREIGN KEY (order_id) REFERENCES dbo.orders(order_id),
    CONSTRAINT fk_commissions_salesperson FOREIGN KEY (salesperson_id) REFERENCES dbo.salespersons(salesperson_id),
    CONSTRAINT fk_commissions_approver FOREIGN KEY (approved_by_employee_id) REFERENCES dbo.employees(employee_id),
    CONSTRAINT ck_commissions_amount CHECK (commission_amount >= 0),
    CONSTRAINT ck_commissions_rate CHECK (commission_rate IS NULL OR commission_rate BETWEEN 0 AND 100)
);
GO

CREATE TABLE dbo.documents (
    document_seq INT IDENTITY(1,1) NOT NULL,
    document_id AS (CONVERT(VARCHAR(6), 'D' + RIGHT('000' + CONVERT(VARCHAR(3), document_seq), 3))) PERSISTED NOT NULL,
    associated_type VARCHAR(20) NOT NULL,
    vehicle_id VARCHAR(6) NULL,
    customer_id VARCHAR(6) NULL,
    order_id VARCHAR(6) NULL,
    procurement_id VARCHAR(6) NULL,
    employee_id VARCHAR(6) NOT NULL,
    doc_type NVARCHAR(50) NOT NULL,
    file_path NVARCHAR(500) NOT NULL,
    customer_signature_path NVARCHAR(500) NULL,
    salesperson_signature_path NVARCHAR(500) NULL,
    note NVARCHAR(500) NULL,
    created_at DATETIME2(0) NOT NULL CONSTRAINT df_documents_created DEFAULT (SYSDATETIME()),
    updated_at DATETIME2(0) NOT NULL CONSTRAINT df_documents_updated DEFAULT (SYSDATETIME()),
    CONSTRAINT pk_documents PRIMARY KEY (document_id),
    CONSTRAINT fk_documents_vehicle FOREIGN KEY (vehicle_id) REFERENCES dbo.vehicles(vehicle_id),
    CONSTRAINT fk_documents_customer FOREIGN KEY (customer_id) REFERENCES dbo.customers(customer_id),
    CONSTRAINT fk_documents_order FOREIGN KEY (order_id) REFERENCES dbo.orders(order_id),
    CONSTRAINT fk_documents_procurement FOREIGN KEY (procurement_id) REFERENCES dbo.procurements(procurement_id),
    CONSTRAINT fk_documents_employee FOREIGN KEY (employee_id) REFERENCES dbo.employees(employee_id)
);
GO

INSERT dbo.accounting_statuses(status_code,status_name,description,sort_order) VALUES
('UNPAID',N'未付款',N'尚未發生收付款',1),
('PARTIAL',N'部分付款',N'已收付部分金額',2),
('PAID',N'已付清',N'已完成收付款',3),
('VOIDED',N'已作廢',N'帳務已作廢',4);

INSERT dbo.accounting_entry_types(entry_type_code,entry_type_name,cash_effect,revenue_effect,description) VALUES
('RECEIPT',N'收款',1,0,N'增加現金'),
('REFUND',N'退款',-1,0,N'減少現金'),
('REVENUE',N'收入認列',0,1,N'增加收入'),
('REVENUE_REVERSAL',N'收入沖回',0,-1,N'減少收入'),
('PAYMENT',N'付款',-1,0,N'減少現金'),
('PAYMENT_REVERSAL',N'付款沖回',1,0,N'增加現金');
GO

/* ============================================================
   E. 完整驗證
   ============================================================ */
DECLARE @expected TABLE(table_name SYSNAME PRIMARY KEY);
INSERT @expected(table_name) VALUES
('employee_positions'),('employees'),('salespersons'),('roles'),('user_accounts'),('vehicles'),
('customer_sources'),('customer_statuses'),('sales_stages'),('opportunity_statuses'),('activity_types'),
('assignment_sources'),('lost_reasons'),('follow_up_statuses'),('follow_up_priorities'),('customers'),
('customer_assignments'),('sales_opportunities'),('sales_activities'),('customer_follow_ups'),
('orders'),('procurements'),('vehicle_maintenance'),('accounting_statuses'),('accounting_entry_types'),
('accounting_sales'),('accounting_sales_entries'),('accounting_purchases'),('accounting_purchase_entries'),
('sales_commissions'),('documents');

IF EXISTS (
    SELECT 1 FROM @expected e
    LEFT JOIN sys.tables t ON t.name=e.table_name AND t.schema_id=SCHEMA_ID('dbo')
    WHERE t.object_id IS NULL
)
BEGIN
    SELECT e.table_name AS missing_table
    FROM @expected e
    LEFT JOIN sys.tables t ON t.name=e.table_name AND t.schema_id=SCHEMA_ID('dbo')
    WHERE t.object_id IS NULL;
    THROW 51001, N'建置失敗：仍有預期資料表未建立。', 1;
END;

IF EXISTS (
    SELECT t.name
    FROM sys.tables t
    WHERE t.schema_id=SCHEMA_ID('dbo') AND t.is_ms_shipped=0
    GROUP BY t.name HAVING COUNT(*)>1
)
    THROW 51002, N'建置失敗：發現重複資料表名稱。', 1;

IF EXISTS (
    SELECT 1 FROM @expected e
    JOIN sys.tables t ON t.name=e.table_name AND t.schema_id=SCHEMA_ID('dbo')
    LEFT JOIN sys.key_constraints kc ON kc.parent_object_id=t.object_id AND kc.type='PK'
    WHERE kc.object_id IS NULL
)
    THROW 51003, N'建置失敗：有資料表缺少 Primary Key。', 1;

SELECT
    t.name AS table_name,
    COUNT(c.column_id) AS column_count,
    CASE WHEN pk.object_id IS NULL THEN N'缺少' ELSE N'正常' END AS primary_key,
    COUNT(DISTINCT fk.object_id) AS foreign_key_count
FROM sys.tables t
JOIN sys.columns c ON c.object_id=t.object_id
LEFT JOIN sys.key_constraints pk ON pk.parent_object_id=t.object_id AND pk.type='PK'
LEFT JOIN sys.foreign_keys fk ON fk.parent_object_id=t.object_id
WHERE t.schema_id=SCHEMA_ID('dbo') AND t.is_ms_shipped=0
GROUP BY t.name,pk.object_id
ORDER BY t.name;

PRINT N'CarERP Schema v3 單檔整合 DDL 執行完成：31 張資料表已確認建立。';
GO
