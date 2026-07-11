/*
========================================================================
LEGACY SQL — 已停用，禁止用於正式部署

本檔為舊版 Schema（Schema v1），僅供歷史比對與資料遷移分析。
正式資料庫請使用：

database/deployment/000_deploy_schema_v3.sql

禁止單獨執行本檔，避免與 Schema v3 建立同名資料表。
========================================================================
*/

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

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?敺耨?寞???, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'sales_opportunities', @level2type = N'COLUMN', @level2name = N'updated_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?摰Ｘ蝺刻?嚗??蛛?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'sales_opportunities', @level2type = N'COLUMN', @level2name = N'customer_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'閮蝺刻?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'sales_opportunities', @level2type = N'COLUMN', @level2name = N'order_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'銝餉痊頝脩?璆剖?鈭箏嚗??蛛?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'sales_opportunities', @level2type = N'COLUMN', @level2name = N'salesperson_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'撱箇???', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'sales_opportunities', @level2type = N'COLUMN', @level2name = N'created_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?折?芸?瘚偌??, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'sales_opportunities', @level2type = N'COLUMN', @level2name = N'opportunity_seq';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'??獢?嚗?蝞?雿??澆?憒?OPP001嚗?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'sales_opportunities', @level2type = N'COLUMN', @level2name = N'opportunity_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'瘥活瘣質?蝝啁??脣漲?酉', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'sales_opportunities', @level2type = N'COLUMN', @level2name = N'note';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'璆剖??瑕??頝脩??”', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'sales_opportunities';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?摯?漱璈??曉?瘥?(0.00 ~ 100.00)', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'sales_opportunities', @level2type = N'COLUMN', @level2name = N'probability';


GO
