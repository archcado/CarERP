/*
========================================================================
LEGACY SQL — 已停用，禁止用於正式部署

本檔為舊版 Schema（Schema v1），僅供歷史比對與資料遷移分析。
正式資料庫請使用：

database/deployment/000_deploy_schema_v3.sql

禁止單獨執行本檔，避免與 Schema v3 建立同名資料表。
========================================================================
*/

CREATE TABLE [dbo].[orders] (
    [order_seq]      INT             IDENTITY (1, 1) NOT NULL,
    [order_id]       AS              (CONVERT([varchar](6),'ORD'+right('000'+CONVERT([varchar](3),[order_seq]),(3)))) PERSISTED NOT NULL,
    [customer_id]    VARCHAR (6)     NOT NULL,
    [vehicle_id]     VARCHAR (6)     NOT NULL,
    [salesperson_id] VARCHAR (6)     NOT NULL,
    [deposit_amount] DECIMAL (12, 2) DEFAULT ((0.00)) NOT NULL,
    [payment_method] VARCHAR (30)    NOT NULL,
    [order_status]   VARCHAR (20)    DEFAULT ('PENDING') NOT NULL,
    [delivery_date]  DATE            NULL,
    [note]           VARCHAR (500)   NULL,
    [created_at]     DATETIME        DEFAULT (getdate()) NOT NULL,
    [updated_at]     DATETIME        DEFAULT (getdate()) NOT NULL,
    PRIMARY KEY CLUSTERED ([order_id] ASC),
    CONSTRAINT [fk_orders_customer] FOREIGN KEY ([customer_id]) REFERENCES [dbo].[customers] ([customer_id]),
    CONSTRAINT [fk_orders_salesperson] FOREIGN KEY ([salesperson_id]) REFERENCES [dbo].[salespersons] ([salesperson_id]),
    CONSTRAINT [fk_orders_vehicle] FOREIGN KEY ([vehicle_id]) REFERENCES [dbo].[vehicles] ([vehicle_id]),
    CONSTRAINT [uq_orders_vehicle] UNIQUE NONCLUSTERED ([vehicle_id] ASC)
);


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'撌脫摰?/?潮???', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'orders', @level2type = N'COLUMN', @level2name = N'deposit_amount';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'隞狡蝞⊿??芋撘?憒?CASH:?暸??券?, LOAN:?券?鞎豢狡?ARTIAL_LOAN:?典?鞎豢狡嚗?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'orders', @level2type = N'COLUMN', @level2name = N'payment_method';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?折?芸?瘚偌??, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'orders', @level2type = N'COLUMN', @level2name = N'order_seq';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'鋡怠?箇?頠?蝺刻?嚗??蛛?銝撠??嚗?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'orders', @level2type = N'COLUMN', @level2name = N'vehicle_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?輯齒?漱?平?誨??憭嚗?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'orders', @level2type = N'COLUMN', @level2name = N'salesperson_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'瘙質??瑕?漱閮銝餅?銵?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'orders';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?辣韐??箸隢曄??嗡????寧?蝝?蝝圈??酉', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'orders', @level2type = N'COLUMN', @level2name = N'note';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'撱箇???', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'orders', @level2type = N'COLUMN', @level2name = N'created_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'鞈潸?摰Ｘ蝺刻?嚗??蛛?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'orders', @level2type = N'COLUMN', @level2name = N'customer_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?敺耨?寞???, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'orders', @level2type = N'COLUMN', @level2name = N'updated_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'閮撅亥????PENDING:撖拇銝? PROCESSING:?隞?齒銝? COMPLETED:撌脖漱頠?獢? CANCELLED:閫??嚗?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'orders', @level2type = N'COLUMN', @level2name = N'order_status';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'閮??蝺刻?嚗?蝞?雿??澆?憒?ORD001嚗?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'orders', @level2type = N'COLUMN', @level2name = N'order_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'??鈭方??交?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'orders', @level2type = N'COLUMN', @level2name = N'delivery_date';


GO
