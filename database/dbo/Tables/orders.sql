CREATE TABLE [dbo].[orders] (
    [order_seq]      INT             IDENTITY (1, 1) NOT NULL,
    [order_id]       AS              (CONVERT([varchar](6),'ORD'+right('000'+CONVERT([varchar](3),[order_seq]),(3)))) PERSISTED NOT NULL,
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

