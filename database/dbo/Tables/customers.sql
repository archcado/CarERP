/*
========================================================================
LEGACY SQL — 已停用，禁止用於正式部署

本檔為舊版 Schema（Schema v1），僅供歷史比對與資料遷移分析。
正式資料庫請使用：

database/deployment/000_deploy_schema_v3.sql

禁止單獨執行本檔，避免與 Schema v3 建立同名資料表。
========================================================================
*/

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

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?餃??萎辣靽∠拳', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customers', @level2type = N'COLUMN', @level2name = N'customer_email';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'摰Ｘ銝餅?銵?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customers';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'摰Ｘ蝺刻?嚗?蝞?雿??澆?憒?CUS001嚗?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customers', @level2type = N'COLUMN', @level2name = N'customer_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'摰Ｘ???ID嚗??蛛?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customers', @level2type = N'COLUMN', @level2name = N'customer_status_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?折?芸?瘚偌??, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customers', @level2type = N'COLUMN', @level2name = N'customer_seq';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'摰Ｘ?末?末?酉', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customers', @level2type = N'COLUMN', @level2name = N'note';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'摰Ｘ靘? ID嚗??蛛?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customers', @level2type = N'COLUMN', @level2name = N'source_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'摰Ｘ憪???詨?蝔?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customers', @level2type = N'COLUMN', @level2name = N'customer_name';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'撱箇???', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customers', @level2type = N'COLUMN', @level2name = N'created_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'鞎痊/?晷?平?犖?∩誨??憭嚗?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customers', @level2type = N'COLUMN', @level2name = N'assigned_salesperson_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'銵??餉店嚗蜓閬蝯⊥?璈?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customers', @level2type = N'COLUMN', @level2name = N'customer_phone';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'鞈??敺?唳???, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customers', @level2type = N'COLUMN', @level2name = N'updated_at';


GO
