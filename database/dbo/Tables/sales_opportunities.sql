CREATE TABLE [dbo].[sales_opportunities] (
    [opportunity_seq] INT            IDENTITY (1, 1) NOT NULL,
    [opportunity_id]  AS             (CONVERT([varchar](6),'OPP'+right('000'+CONVERT([varchar](3),[opportunity_seq]),(3)))) PERSISTED NOT NULL,
    [customer_id]     VARCHAR (6)    NOT NULL,
    [salesperson_id]  VARCHAR (6)    NOT NULL,
    [probability]     DECIMAL (5, 2) DEFAULT ((0.00)) NULL,
    [note]            VARCHAR (500)  NULL,
    [created_at]      DATETIME       DEFAULT (getdate()) NOT NULL,
    [updated_at]      DATETIME       DEFAULT (getdate()) NOT NULL,
    [order_id]        VARCHAR (6)    NOT NULL,
    PRIMARY KEY CLUSTERED ([opportunity_id] ASC),
    CONSTRAINT [fk_opportunities_customer] FOREIGN KEY ([customer_id]) REFERENCES [dbo].[customers] ([customer_id]),
    CONSTRAINT [fk_opportunities_salesperson] FOREIGN KEY ([salesperson_id]) REFERENCES [dbo].[salespersons] ([salesperson_id]),
    CONSTRAINT [fk_sales_opportunities_orders] FOREIGN KEY ([order_id]) REFERENCES [dbo].[orders] ([order_id])
);


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'最後修改時間', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'sales_opportunities', @level2type = N'COLUMN', @level2name = N'updated_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'關聯客戶編號（外鍵）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'sales_opportunities', @level2type = N'COLUMN', @level2name = N'customer_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'訂單編號', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'sales_opportunities', @level2type = N'COLUMN', @level2name = N'order_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'主責跟進的業務人員（外鍵）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'sales_opportunities', @level2type = N'COLUMN', @level2name = N'salesperson_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'建立時間', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'sales_opportunities', @level2type = N'COLUMN', @level2name = N'created_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'內部自增流水號', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'sales_opportunities', @level2type = N'COLUMN', @level2name = N'opportunity_seq';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'商機案號（計算欄位，格式如：OPP001）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'sales_opportunities', @level2type = N'COLUMN', @level2name = N'opportunity_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'每次洽談細節進度備註', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'sales_opportunities', @level2type = N'COLUMN', @level2name = N'note';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'業務銷售商機跟進紀錄表', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'sales_opportunities';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'預估成交機率百分比 (0.00 ~ 100.00)', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'sales_opportunities', @level2type = N'COLUMN', @level2name = N'probability';


GO

