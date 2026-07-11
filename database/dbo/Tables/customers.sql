CREATE TABLE [dbo].[customers] (
    [customer_seq]            INT           IDENTITY (1, 1) NOT NULL,
    [customer_id]             AS            (CONVERT([varchar](6),'CUS'+right('000'+CONVERT([varchar](3),[customer_seq]),(3)))) PERSISTED NOT NULL,
    [customer_name]           VARCHAR (50)  NOT NULL,
    [customer_phone]          VARCHAR (20)  NOT NULL,
    [customer_email]          VARCHAR (100) NULL,
    [customer_status_id]      TINYINT       NOT NULL,
    [source_id]               TINYINT       NOT NULL,
    [assigned_salesperson_id] VARCHAR (6)   NULL,
    [note]                    VARCHAR (500) NULL,
    [created_at]              DATETIME      DEFAULT (getdate()) NOT NULL,
    [updated_at]              DATETIME      DEFAULT (getdate()) NOT NULL,
    PRIMARY KEY CLUSTERED ([customer_id] ASC),
    CONSTRAINT [fk_customers_salesperson] FOREIGN KEY ([assigned_salesperson_id]) REFERENCES [dbo].[salespersons] ([salesperson_id]),
    CONSTRAINT [fk_customers_source] FOREIGN KEY ([source_id]) REFERENCES [dbo].[customer_sources] ([source_id]),
    CONSTRAINT [fk_customers_status] FOREIGN KEY ([customer_status_id]) REFERENCES [dbo].[customer_statuses] ([customer_status_id]),
    CONSTRAINT [uq_customers_phone] UNIQUE NONCLUSTERED ([customer_phone] ASC)
);


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'電子郵件信箱', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customers', @level2type = N'COLUMN', @level2name = N'customer_email';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'客戶主檔表', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customers';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'客戶編號（計算欄位，格式如：CUS001）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customers', @level2type = N'COLUMN', @level2name = N'customer_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'客戶狀態 ID（外鍵）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customers', @level2type = N'COLUMN', @level2name = N'customer_status_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'內部自增流水號', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customers', @level2type = N'COLUMN', @level2name = N'customer_seq';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'客戶喜好偏好備註', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customers', @level2type = N'COLUMN', @level2name = N'note';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'客戶來源 ID（外鍵）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customers', @level2type = N'COLUMN', @level2name = N'source_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'客戶姓名或公司名稱', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customers', @level2type = N'COLUMN', @level2name = N'customer_name';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'建立時間', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customers', @level2type = N'COLUMN', @level2name = N'created_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'負責/指派的業務人員代號（外鍵）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customers', @level2type = N'COLUMN', @level2name = N'assigned_salesperson_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'行動電話（主要聯絡手機）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customers', @level2type = N'COLUMN', @level2name = N'customer_phone';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'資料最後更新時間', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customers', @level2type = N'COLUMN', @level2name = N'updated_at';


GO

