/*
========================================================================
LEGACY SQL — 已停用，禁止用於正式部署

本檔為舊版 Schema（Schema v1），僅供歷史比對與資料遷移分析。
正式資料庫請使用：

database/deployment/000_deploy_schema_v3.sql

禁止單獨執行本檔，避免與 Schema v3 建立同名資料表。
========================================================================
*/

CREATE TABLE [dbo].[procurements] (
    [procurement_seq]   INT           IDENTITY (1, 1) NOT NULL,
    [procurement_id]    AS            (CONVERT([varchar](6),'PUR'+right('000'+CONVERT([varchar](3),[procurement_seq]),(3)))) PERSISTED NOT NULL,
    [vehicle_id]        VARCHAR (6)   NOT NULL,
    [supplier_name]     VARCHAR (100) NOT NULL,
    [procurement_date]  DATE          NOT NULL,
    [purchase_price]    INT           NOT NULL,
    [buyer_employee_id] VARCHAR (6)   NOT NULL,
    [note]              VARCHAR (500) NULL,
    [created_at]        DATETIME      DEFAULT (getdate()) NOT NULL,
    [updated_at]        DATETIME      DEFAULT (getdate()) NOT NULL,
    PRIMARY KEY CLUSTERED ([procurement_id] ASC),
    CONSTRAINT [fk_procurements_buyer] FOREIGN KEY ([buyer_employee_id]) REFERENCES [dbo].[employees] ([employee_id]),
    CONSTRAINT [fk_procurements_vehicle] FOREIGN KEY ([vehicle_id]) REFERENCES [dbo].[vehicles] ([vehicle_id]),
    CONSTRAINT [uq_procurements_vehicle] UNIQUE NONCLUSTERED ([vehicle_id] ASC)
);


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'靽格?湔??', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'procurements', @level2type = N'COLUMN', @level2name = N'updated_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?嗉頃撠??頠鞈澆銝餅?銵?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'procurements';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?折?芸?瘚偌??, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'procurements', @level2type = N'COLUMN', @level2name = N'procurement_seq';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?∟頃?脰疏?株?嚗?蝞?雿??澆?憒?PUR001嚗?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'procurements', @level2type = N'COLUMN', @level2name = N'procurement_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'鞈澆??頛楊??憭嚗?撠??嚗?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'procurements', @level2type = N'COLUMN', @level2name = N'vehicle_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'??銝餃????方??平??', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'procurements', @level2type = N'COLUMN', @level2name = N'supplier_name';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?∟頃?漱?交?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'procurements', @level2type = N'COLUMN', @level2name = N'procurement_date';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'???∟頃?脣蝮賡?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'procurements', @level2type = N'COLUMN', @level2name = N'purchase_price';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'鞎痊暺漱???鞈潔犖?∪極??憭嚗?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'procurements', @level2type = N'COLUMN', @level2name = N'buyer_employee_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?酉鞈?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'procurements', @level2type = N'COLUMN', @level2name = N'note';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'撱箇???', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'procurements', @level2type = N'COLUMN', @level2name = N'created_at';


GO
