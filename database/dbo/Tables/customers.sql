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

    [customer_loan_assistance_required] BIT
        CONSTRAINT [df_customers_loan_assistance_required]
        DEFAULT (0) NOT NULL,

    [customer_trade_in_required] BIT
        CONSTRAINT [df_customers_trade_in_required]
        DEFAULT (0) NOT NULL,

    [customer_note] NVARCHAR(MAX) NULL,

    [customer_created_at] DATETIME2(0)
        CONSTRAINT [df_customers_created_at]
        DEFAULT (SYSDATETIME()) NOT NULL,

    [updated_at] DATETIME
        CONSTRAINT [df_customers_updated_at]
        DEFAULT (GETDATE()) NOT NULL,

    [customer_deleted_at] DATETIME2(0) NULL,

    [customer_is_deleted] BIT
        CONSTRAINT [df_customers_is_deleted]
        DEFAULT (0) NOT NULL,

    CONSTRAINT [pk_customers]
        PRIMARY KEY CLUSTERED ([customer_id] ASC),

    CONSTRAINT [uq_customers_phone]
        UNIQUE NONCLUSTERED ([customer_phone] ASC),

    CONSTRAINT [fk_customers_salesperson]
        FOREIGN KEY ([assigned_salesperson_id])
        REFERENCES [dbo].[salespersons] ([salesperson_id]),

    CONSTRAINT [fk_customers_source]
        FOREIGN KEY ([source_id])
        REFERENCES [dbo].[customer_sources] ([source_id]),

    CONSTRAINT [fk_customers_status]
        FOREIGN KEY ([customer_status_id])
        REFERENCES [dbo].[customer_statuses] ([customer_status_id]),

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
