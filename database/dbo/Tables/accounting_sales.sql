CREATE TABLE [dbo].[accounting_sales] (
    [accounting_sales_seq] INT             IDENTITY (1, 1) NOT NULL,
    [accounting_sales_id]  AS              (CONVERT([varchar](6),'ACS'+right('000'+CONVERT([varchar](3),[accounting_sales_seq]),(3)))) PERSISTED NOT NULL,
    [order_id]             VARCHAR (6)     NOT NULL,
    [total_amount]         DECIMAL (12, 2) NOT NULL,
    [received_amount]      DECIMAL (12, 2) DEFAULT ((0.00)) NOT NULL,
    [balance_due]          AS              ([total_amount]-[received_amount]),
    [invoice_status]       VARCHAR (20)    DEFAULT ('UNPAID') NOT NULL,
    [invoice_number]       VARCHAR (30)    NULL,
    [billing_date]         DATE            NOT NULL,
    [due_date]             DATE            NOT NULL,
    [paid_date]            DATE            NULL,
    [finance_employee_id]  VARCHAR (6)     NOT NULL,
    [note]                 VARCHAR (500)   NULL,
    [created_at]           DATETIME        DEFAULT (getdate()) NOT NULL,
    [updated_at]           DATETIME        DEFAULT (getdate()) NOT NULL,
    PRIMARY KEY CLUSTERED ([accounting_sales_id] ASC),
    CONSTRAINT [fk_accounting_sales_finance] FOREIGN KEY ([finance_employee_id]) REFERENCES [dbo].[employees] ([employee_id]),
    CONSTRAINT [fk_accounting_sales_order] FOREIGN KEY ([order_id]) REFERENCES [dbo].[orders] ([order_id]),
    CONSTRAINT [uq_accounting_sales_order] UNIQUE NONCLUSTERED ([order_id] ASC)
);


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'目前已收到入帳的實收累計金額', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_sales', @level2type = N'COLUMN', @level2name = N'received_amount';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'未付清尾款餘額（計算欄位，等於總額減實收）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_sales', @level2type = N'COLUMN', @level2name = N'balance_due';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'收款開票進度狀態（UNPAID:未付款, PARTIAL:部分付訖, PAID:全額付清）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_sales', @level2type = N'COLUMN', @level2name = N'invoice_status';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'修改更新時間', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_sales', @level2type = N'COLUMN', @level2name = N'updated_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'應收帳單號（計算欄位，格式如：ACS001）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_sales', @level2type = N'COLUMN', @level2name = N'accounting_sales_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'關聯銷售訂單編號（外鍵，一對一關聯）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_sales', @level2type = N'COLUMN', @level2name = N'order_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'帳單應收總金額（等於合約車價）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_sales', @level2type = N'COLUMN', @level2name = N'total_amount';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'財務應收帳款管理表（銷售端）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_sales';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'內部自增流水號', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_sales', @level2type = N'COLUMN', @level2name = N'accounting_sales_seq';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'出納或財務匯款備註（如匯款銀行與後五碼）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_sales', @level2type = N'COLUMN', @level2name = N'note';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'請款/入帳單開立日期', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_sales', @level2type = N'COLUMN', @level2name = N'billing_date';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'負責審核、核銷此筆帳款的財務會計人員工號（外鍵）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_sales', @level2type = N'COLUMN', @level2name = N'finance_employee_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'建立時間', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_sales', @level2type = N'COLUMN', @level2name = N'created_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'開立的統一發票號碼', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_sales', @level2type = N'COLUMN', @level2name = N'invoice_number';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'合約付款截止寬限期限日', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_sales', @level2type = N'COLUMN', @level2name = N'due_date';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'最後款項收清入帳的日期', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_sales', @level2type = N'COLUMN', @level2name = N'paid_date';


GO

