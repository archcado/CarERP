/*
========================================================================
LEGACY SQL — 已停用，禁止用於正式部署

本檔為舊版 Schema（Schema v1），僅供歷史比對與資料遷移分析。
正式資料庫請使用：

database/deployment/000_deploy_schema_v3.sql

禁止單獨執行本檔，避免與 Schema v3 建立同名資料表。
========================================================================
*/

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

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'閰脩????臬蝮賡?憿?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_purchases', @level2type = N'COLUMN', @level2name = N'total_amount';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'鞎∪???撣單狡???祆?箇恣?”嚗鞈潸??游?蝡荔?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_purchases';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'隞狡蝝啁????甈曉董?嗉?閮?閮?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_purchases', @level2type = N'COLUMN', @level2name = N'note';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?臬甈暸?靘?憿?嚗ROCUREMENT:頠?鞎瑕甈? MAINTENANCE:頠?憪??游?靽桃?鞎鳴?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_purchases', @level2type = N'COLUMN', @level2name = N'source_type';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'????/?潛巨隢狡?亙董?交?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_purchases', @level2type = N'COLUMN', @level2name = N'billing_date';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'撱箇???', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_purchases', @level2type = N'COLUMN', @level2name = N'created_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'撖拇甇日???暹狡?瓷??閮犖?∪極??憭嚗?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_purchases', @level2type = N'COLUMN', @level2name = N'finance_employee_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'???舐?株?嚗?蝞?雿??澆?憒?ACP001嚗?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_purchases', @level2type = N'COLUMN', @level2name = N'accounting_purchase_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?交狡蝯虫????UNPAID:?芯?甈整ARTIAL:?典?隞??AID:?券?隞?蝯?嚗?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_purchases', @level2type = N'COLUMN', @level2name = N'payment_status';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'鞎∪??箇?甇???瑁??交狡?暹狡???, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_purchases', @level2type = N'COLUMN', @level2name = N'paid_date';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'撠??臭???隞偏甈暸?憿?閮?甈?嚗??潛蜇憿?撌脖?嚗?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_purchases', @level2type = N'COLUMN', @level2name = N'balance_payable';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?頠??游?蝬凋耨蝝???憭嚗?箇征?潘?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_purchases', @level2type = N'COLUMN', @level2name = N'maintenance_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'頠??桀?撌脩??交狡?暹狡?箏?敞閮?憿?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_purchases', @level2type = N'COLUMN', @level2name = N'paid_amount';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'鞈?靽格?湔??', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_purchases', @level2type = N'COLUMN', @level2name = N'updated_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'??∟頃?脰疏?桀??憭嚗?箇征?潘?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_purchases', @level2type = N'COLUMN', @level2name = N'procurement_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'蝝?????交狡蝯血??寧??唳???, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_purchases', @level2type = N'COLUMN', @level2name = N'due_date';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?折?芸?瘚偌??, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_purchases', @level2type = N'COLUMN', @level2name = N'accounting_purchase_seq';


GO
