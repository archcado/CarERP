USE [CarERP];
GO

SET ANSI_NULLS ON;
GO

SET QUOTED_IDENTIFIER ON;
GO

SET XACT_ABORT ON;
GO

SET NOCOUNT ON;
GO

IF OBJECT_ID(N'dbo.employees', N'U') IS NULL
    THROW 51010, N'Missing required table dbo.employees in CarERP.', 1;
GO

IF OBJECT_ID(N'dbo.salespersons', N'U') IS NULL
    THROW 51011, N'Missing required table dbo.salespersons in CarERP.', 1;
GO

DECLARE @schema_mismatch TABLE (
    issue NVARCHAR(400) NOT NULL
);

IF NOT EXISTS (
    SELECT 1
    FROM sys.columns
    WHERE object_id = OBJECT_ID(N'dbo.employees')
      AND name = N'employee_id'
      AND TYPE_NAME(user_type_id) = N'varchar'
      AND max_length = 6
)
BEGIN
    INSERT INTO @schema_mismatch(issue)
    VALUES (N'dbo.employees.employee_id must be VARCHAR(6).');
END;

IF NOT EXISTS (
    SELECT 1
    FROM sys.columns
    WHERE object_id = OBJECT_ID(N'dbo.salespersons')
      AND name = N'salesperson_id'
      AND TYPE_NAME(user_type_id) = N'varchar'
      AND max_length = 6
)
BEGIN
    INSERT INTO @schema_mismatch(issue)
    VALUES (N'dbo.salespersons.salesperson_id must be VARCHAR(6).');
END;

IF EXISTS (SELECT 1 FROM @schema_mismatch)
BEGIN
    DECLARE @mismatch_message NVARCHAR(2000) =
        (
            SELECT STRING_AGG(issue, N' ')
            FROM @schema_mismatch
        );
    THROW 51012, @mismatch_message, 1;
END;
GO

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

CREATE OR ALTER VIEW [dbo].[vw_sales_employees_frontend]
AS
SELECT
    s.[salesperson_id] AS [employeeId],
    s.[salesperson_id] AS [employeeCode],
    e.[employee_name] AS [name],
    p.[position_name] AS [jobTitle],
    CAST('sales' AS VARCHAR(20)) AS [department],
    e.[employment_status] AS [employmentStatus],
    e.[employee_phone] AS [phone],
    e.[employee_email] AS [email],
    e.[hire_date] AS [hireDate],
    e.[birth_date] AS [birthDate],
    e.[avatar_url] AS [avatarUrl],
    e.[note] AS [note],
    e.[terminated_at] AS [terminatedAt],
    s.[max_active_opportunities] AS [maxActiveOpportunities],
    s.[accepting_assignments] AS [acceptingAssignments]
FROM [dbo].[salespersons] s
INNER JOIN [dbo].[employees] e
    ON e.[employee_id] = s.[employee_id]
INNER JOIN [dbo].[employee_positions] p
    ON p.[position_id] = e.[position_id];
GO

CREATE OR ALTER VIEW [dbo].[vw_customers_frontend]
AS
SELECT
    c.[customer_id] AS [customerId],
    c.[customer_name] AS [name],
    c.[customer_phone] AS [phone],
    c.[customer_email] AS [email],
    c.[source_code] AS [customerSource],
    c.[budget_min] AS [budgetMin],
    c.[budget_max] AS [budgetMax],
    c.[preferred_brand] AS [preferredBrand],
    c.[preferred_model] AS [preferredModel],
    c.[customer_status_code] AS [customerStatus],
    c.[created_at] AS [createdAt],
    c.[updated_at] AS [updatedAt],
    c.[note] AS [note]
FROM [dbo].[customers] c;
GO

CREATE OR ALTER VIEW [dbo].[vw_customer_assignments_frontend]
AS
SELECT
    a.[assignment_id] AS [assignmentId],
    a.[salesperson_id] AS [employeeId],
    a.[customer_id] AS [customerId],
    a.[assigned_at] AS [assignedAt],
    a.[is_current] AS [isCurrent],
    a.[note] AS [note],
    a.[assignment_source_code] AS [assignmentSource],
    a.[unassigned_at] AS [unassignedAt]
FROM [dbo].[customer_assignments] a;
GO

CREATE OR ALTER VIEW [dbo].[vw_sales_opportunities_frontend]
AS
SELECT
    o.[opportunity_id] AS [opportunityId],
    o.[customer_id] AS [customerId],
    o.[salesperson_id] AS [ownerEmployeeId],
    o.[stage_code] AS [stage],
    o.[status_code] AS [status],
    o.[expected_amount] AS [expectedAmount],
    o.[quoted_amount] AS [quotedAmount],
    o.[probability] AS [probability],
    o.[created_at] AS [createdAt],
    o.[expected_close_date] AS [expectedCloseDate],
    o.[completed_at] AS [completedAt],
    o.[lost_at] AS [lostAt],
    o.[lost_stage_code] AS [lostStage],
    o.[closed_at] AS [closedAt],
    o.[lost_reason_code] AS [lostReasonCode],
    o.[note] AS [note]
FROM [dbo].[sales_opportunities] o;
GO

CREATE OR ALTER VIEW [dbo].[vw_sales_activities_frontend]
AS
SELECT
    a.[activity_id] AS [activityId],
    a.[customer_id] AS [customerId],
    a.[salesperson_id] AS [employeeId],
    a.[opportunity_id] AS [opportunityId],
    a.[activity_type_code] AS [activityType],
    a.[summary] AS [description],
    a.[activity_at] AS [activityDate],
    a.[result] AS [result],
    a.[note] AS [note],
    a.[activity_at] AS [activityAt],
    a.[summary] AS [summary],
    CAST(NULL AS DATETIME2(0)) AS [nextFollowUpAt]
FROM [dbo].[sales_activities] a;
GO

CREATE OR ALTER VIEW [dbo].[vw_customer_follow_ups_frontend]
AS
SELECT
    f.[follow_up_id] AS [followUpId],
    f.[customer_id] AS [customerId],
    f.[opportunity_id] AS [opportunityId],
    f.[salesperson_id] AS [employeeId],
    f.[scheduled_at] AS [scheduledAt],
    f.[follow_up_type_code] AS [followUpType],
    f.[purpose] AS [purpose],
    f.[priority_code] AS [priority],
    f.[status_code] AS [status],
    f.[completed_at] AS [completedAt],
    f.[cancelled_at] AS [cancelledAt],
    f.[result] AS [result],
    f.[completion_summary] AS [completionSummary],
    f.[note] AS [note],
    f.[created_at] AS [createdAt],
    f.[updated_at] AS [updatedAt]
FROM [dbo].[customer_follow_ups] f;
GO

IF OBJECT_ID(N'dbo.orders', N'U') IS NOT NULL
BEGIN
    EXEC('
        CREATE OR ALTER VIEW [dbo].[vw_salesperson_performance]
        AS
        WITH assignment_summary AS (
            SELECT salesperson_id, COUNT(*) AS current_customer_count
            FROM dbo.customer_assignments
            WHERE is_current = 1
            GROUP BY salesperson_id
        ),
        opportunity_summary AS (
            SELECT salesperson_id, COUNT(*) AS won_opportunity_count
            FROM dbo.sales_opportunities
            WHERE status_code = ''won''
            GROUP BY salesperson_id
        ),
        order_summary AS (
            SELECT salesperson_id,
                   COUNT(*) AS completed_order_count,
                   SUM(total_amount) AS completed_order_amount
            FROM dbo.orders
            WHERE order_status = ''COMPLETED''
            GROUP BY salesperson_id
        )
        SELECT
            s.salesperson_id,
            e.employee_name,
            COALESCE(a.current_customer_count, 0) AS current_customer_count,
            COALESCE(o.won_opportunity_count, 0) AS won_opportunity_count,
            COALESCE(ord.completed_order_count, 0) AS completed_order_count,
            COALESCE(ord.completed_order_amount, 0) AS completed_order_amount
        FROM dbo.salespersons s
        INNER JOIN dbo.employees e
            ON e.employee_id = s.employee_id
        LEFT JOIN assignment_summary a
            ON a.salesperson_id = s.salesperson_id
        LEFT JOIN opportunity_summary o
            ON o.salesperson_id = s.salesperson_id
        LEFT JOIN order_summary ord
            ON ord.salesperson_id = s.salesperson_id;
    ');
END;
GO

IF NOT EXISTS (SELECT 1 FROM dbo.salespersons WHERE salesperson_id = 'S003')
    THROW 51013, N'Required salesperson S003 does not exist in CarERP.', 1;
GO

IF NOT EXISTS (
    SELECT 1
    FROM dbo.customers
    WHERE customer_phone = '0900-API-001'
)
BEGIN
    INSERT INTO dbo.customers (
        customer_name,
        customer_phone,
        customer_email,
        customer_status_code,
        source_code,
        budget_min,
        budget_max,
        preferred_brand,
        preferred_model,
        note
    )
    VALUES (
        N'API測試客戶',
        '0900-API-001',
        'api.customer001@carerp.test',
        'FOLLOWING',
        'website',
        900000,
        1200000,
        N'Toyota',
        N'RAV4',
        N'API runtime deployment test seed'
    );
END;
GO

DECLARE @api_customer_id VARCHAR(6);
SELECT @api_customer_id = customer_id
FROM dbo.customers
WHERE customer_phone = '0900-API-001';

IF @api_customer_id IS NULL
    THROW 51014, N'Failed to resolve API test customer ID.', 1;

IF NOT EXISTS (
    SELECT 1
    FROM dbo.customer_assignments
    WHERE customer_id = @api_customer_id
      AND salesperson_id = 'S003'
      AND is_current = 1
)
BEGIN
    UPDATE dbo.customer_assignments
    SET is_current = 0,
        unassigned_at = SYSDATETIME()
    WHERE customer_id = @api_customer_id
      AND is_current = 1;

    INSERT INTO dbo.customer_assignments (
        customer_id,
        salesperson_id,
        assignment_source_code,
        assigned_at,
        is_current,
        note
    )
    VALUES (
        @api_customer_id,
        'S003',
        'manualAdjust',
        SYSDATETIME(),
        1,
        N'API runtime test assignment'
    );
END;
GO

DECLARE @api_customer_id_op VARCHAR(6);
SELECT @api_customer_id_op = customer_id
FROM dbo.customers
WHERE customer_phone = '0900-API-001';

IF NOT EXISTS (
    SELECT 1
    FROM dbo.sales_opportunities
    WHERE customer_id = @api_customer_id_op
      AND salesperson_id = 'S003'
      AND status_code = 'open'
)
BEGIN
    INSERT INTO dbo.sales_opportunities (
        customer_id,
        salesperson_id,
        stage_code,
        status_code,
        expected_amount,
        quoted_amount,
        probability,
        expected_close_date,
        note
    )
    VALUES (
        @api_customer_id_op,
        'S003',
        'assignedCustomer',
        'open',
        980000,
        950000,
        35,
        DATEADD(DAY, 30, CAST(GETDATE() AS DATE)),
        N'API runtime test opportunity'
    );
END;
GO

DECLARE @api_customer_id_act VARCHAR(6);
DECLARE @api_opportunity_id VARCHAR(6);

SELECT @api_customer_id_act = customer_id
FROM dbo.customers
WHERE customer_phone = '0900-API-001';

SELECT TOP (1) @api_opportunity_id = opportunity_id
FROM dbo.sales_opportunities
WHERE customer_id = @api_customer_id_act
  AND salesperson_id = 'S003'
ORDER BY
    CASE WHEN status_code = 'open' THEN 0 ELSE 1 END,
    created_at DESC,
    opportunity_id DESC;

IF @api_opportunity_id IS NULL
    THROW 51015, N'Failed to resolve API test opportunity ID.', 1;

IF NOT EXISTS (
    SELECT 1
    FROM dbo.sales_activities
    WHERE customer_id = @api_customer_id_act
      AND salesperson_id = 'S003'
      AND summary = N'API初始化活動'
)
BEGIN
    INSERT INTO dbo.sales_activities (
        customer_id,
        salesperson_id,
        opportunity_id,
        activity_type_code,
        activity_at,
        summary,
        result,
        note
    )
    VALUES (
        @api_customer_id_act,
        'S003',
        @api_opportunity_id,
        'phoneCall',
        SYSDATETIME(),
        N'API初始化活動',
        N'已聯絡',
        N'由 020_deploy_sales_runtime_to_carerp.sql 建立'
    );
END;
GO

DECLARE @api_customer_id_fu VARCHAR(6);
DECLARE @api_opportunity_id_fu VARCHAR(6);

SELECT @api_customer_id_fu = customer_id
FROM dbo.customers
WHERE customer_phone = '0900-API-001';

SELECT TOP (1) @api_opportunity_id_fu = opportunity_id
FROM dbo.sales_opportunities
WHERE customer_id = @api_customer_id_fu
  AND salesperson_id = 'S003'
ORDER BY
    CASE WHEN status_code = 'open' THEN 0 ELSE 1 END,
    created_at DESC,
    opportunity_id DESC;

IF NOT EXISTS (
    SELECT 1
    FROM dbo.customer_follow_ups
    WHERE customer_id = @api_customer_id_fu
      AND salesperson_id = 'S003'
      AND status_code = 'scheduled'
      AND purpose = N'API初始化追蹤'
)
BEGIN
    INSERT INTO dbo.customer_follow_ups (
        customer_id,
        salesperson_id,
        opportunity_id,
        follow_up_type_code,
        scheduled_at,
        priority_code,
        status_code,
        purpose,
        note
    )
    VALUES (
        @api_customer_id_fu,
        'S003',
        @api_opportunity_id_fu,
        'phoneCall',
        DATEADD(HOUR, 24, SYSDATETIME()),
        'normal',
        'scheduled',
        N'API初始化追蹤',
        N'由 020_deploy_sales_runtime_to_carerp.sql 建立'
    );
END;
GO
