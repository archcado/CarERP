CREATE TABLE [dbo].[accounting_purchases] (
    [accounting_purchase_seq] INT             IDENTITY (1, 1) NOT NULL,
    [accounting_purchase_id]  AS              (CONVERT([varchar](6),'ACP'+right('000'+CONVERT([varchar](3),[accounting_purchase_seq]),(3)))) PERSISTED NOT NULL,
    [source_type]             VARCHAR (20)    NOT NULL,
    [procurement_id]          VARCHAR (6)     NULL,
    [maintenance_id]          VARCHAR (6)     NULL,
    [total_amount]            DECIMAL (12, 2) NOT NULL,
    [paid_amount]             DECIMAL (12, 2) DEFAULT ((0.00)) NOT NULL,
    [balance_payable]         AS              ([total_amount]-[paid_amount]),
    [payment_status]          VARCHAR (20)    DEFAULT ('UNPAID') NOT NULL,
    [billing_date]            DATE            NOT NULL,
    [due_date]                DATE            NOT NULL,
    [paid_date]               DATE            NULL,
    [finance_employee_id]     VARCHAR (6)     NOT NULL,
    [note]                    VARCHAR (500)   NULL,
    [created_at]              DATETIME        DEFAULT (getdate()) NOT NULL,
    [updated_at]              DATETIME        DEFAULT (getdate()) NOT NULL,
    PRIMARY KEY CLUSTERED ([accounting_purchase_id] ASC),
    CONSTRAINT [ck_accounting_purchases_source] CHECK ([source_type]='PROCUREMENT' AND [procurement_id] IS NOT NULL AND [maintenance_id] IS NULL OR [source_type]='MAINTENANCE' AND [maintenance_id] IS NOT NULL AND [procurement_id] IS NULL),
    CONSTRAINT [fk_accounting_purchases_finance] FOREIGN KEY ([finance_employee_id]) REFERENCES [dbo].[employees] ([employee_id]),
    CONSTRAINT [fk_accounting_purchases_maintenance] FOREIGN KEY ([maintenance_id]) REFERENCES [dbo].[vehicle_maintenance] ([maintenance_id]),
    CONSTRAINT [fk_accounting_purchases_procurement] FOREIGN KEY ([procurement_id]) REFERENCES [dbo].[procurements] ([procurement_id])
);


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'該筆應付支出總金額', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_purchases', @level2type = N'COLUMN', @level2name = N'total_amount';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'財務應付帳款與成本支出管理表（採購與整備端）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_purchases';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'付款細節或廠商匯款帳戶資訊備註', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_purchases', @level2type = N'COLUMN', @level2name = N'note';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'支出款項來源類型（PROCUREMENT:車輛買入款, MAINTENANCE:車輛委外整備修理費）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_purchases', @level2type = N'COLUMN', @level2name = N'source_type';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'應付憑證/發票請款入帳日期', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_purchases', @level2type = N'COLUMN', @level2name = N'billing_date';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'建立時間', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_purchases', @level2type = N'COLUMN', @level2name = N'created_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'審核此項成本放款的財務會計人員工號（外鍵）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_purchases', @level2type = N'COLUMN', @level2name = N'finance_employee_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'應付支用單號（計算欄位，格式如：ACP001）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_purchases', @level2type = N'COLUMN', @level2name = N'accounting_purchase_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'撥款給付狀態（UNPAID:未付款、PARTIAL:部分付訖、PAID:全額付訖結案）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_purchases', @level2type = N'COLUMN', @level2name = N'payment_status';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'財務出納正式執行撥款放款的日期', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_purchases', @level2type = N'COLUMN', @level2name = N'paid_date';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'尚待支付的應付尾款餘額（計算欄位，等於總額減已付）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_purchases', @level2type = N'COLUMN', @level2name = N'balance_payable';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'關聯車輛整備維修紀錄單號（外鍵，可為空值）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_purchases', @level2type = N'COLUMN', @level2name = N'maintenance_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'車行目前已經撥款放款出去的累計金額', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_purchases', @level2type = N'COLUMN', @level2name = N'paid_amount';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'資料修改更新時間', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_purchases', @level2type = N'COLUMN', @level2name = N'updated_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'關聯採購進貨單單號（外鍵，可為空值）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_purchases', @level2type = N'COLUMN', @level2name = N'procurement_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'約定最晚應撥款給對方的到期日', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_purchases', @level2type = N'COLUMN', @level2name = N'due_date';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'內部自增流水號', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_purchases', @level2type = N'COLUMN', @level2name = N'accounting_purchase_seq';


GO

