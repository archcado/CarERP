/*
========================================================================
LEGACY SQL — 已停用，禁止用於正式部署

本檔為舊版 Schema（Schema v1），僅供歷史比對與資料遷移分析。
正式資料庫請使用：

database/deployment/000_deploy_schema_v3.sql

禁止單獨執行本檔，避免與 Schema v3 建立同名資料表。
========================================================================
*/

CREATE TABLE [dbo].[salespersons] (
    [salesperson_seq]          INT           IDENTITY (1, 1) NOT NULL,
    [salesperson_id]           AS            (CONVERT([varchar](6),'SAL'+right('000'+CONVERT([varchar](3),[salesperson_seq]),(3)))) PERSISTED NOT NULL,
    [employee_id]              VARCHAR (6)   NOT NULL,
    [max_active_opportunities] INT           NULL,
    [accepting_assignments]    BIT           DEFAULT ((1)) NOT NULL,
    [note]                     VARCHAR (500) NULL,
    [created_at]               DATETIME      DEFAULT (getdate()) NOT NULL,
    [updated_at]               DATETIME      DEFAULT (getdate()) NOT NULL,
    PRIMARY KEY CLUSTERED ([salesperson_id] ASC),
    CONSTRAINT [fk_salespersons_employee] FOREIGN KEY ([employee_id]) REFERENCES [dbo].[employees] ([employee_id]),
    CONSTRAINT [uq_salespersons_employee] UNIQUE NONCLUSTERED ([employee_id] ASC)
);


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?酉甈?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'salespersons', @level2type = N'COLUMN', @level2name = N'note';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?敺?唳???, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'salespersons', @level2type = N'COLUMN', @level2name = N'updated_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?桀??臬?亙??啣?璈?瘣橘?1:?亙?, 0:?怠?嚗?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'salespersons', @level2type = N'COLUMN', @level2name = N'accepting_assignments';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'璆剖?隞??嚗?蝞?雿??澆?憒?SAL001嚗?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'salespersons', @level2type = N'COLUMN', @level2name = N'salesperson_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'撱箇???', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'salespersons', @level2type = N'COLUMN', @level2name = N'created_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?憭批????脣?璈????, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'salespersons', @level2type = N'COLUMN', @level2name = N'max_active_opportunities';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?折?芸?瘚偌??, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'salespersons', @level2type = N'COLUMN', @level2name = N'salesperson_seq';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'撠??∪極撌亥?嚗??蛛?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'salespersons', @level2type = N'COLUMN', @level2name = N'employee_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'璆剖?鈭箏撱嗡撓鞈?銵?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'salespersons';


GO
