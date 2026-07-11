/*
========================================================================
LEGACY SQL — 已停用，禁止用於正式部署

本檔為舊版 Schema（Schema v1），僅供歷史比對與資料遷移分析。
正式資料庫請使用：

database/deployment/000_deploy_schema_v3.sql

禁止單獨執行本檔，避免與 Schema v3 建立同名資料表。
========================================================================
*/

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

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?桀?撌脫?啣撣喟?撖行蝝航???', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_sales', @level2type = N'COLUMN', @level2name = N'received_amount';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?芯?皜偏甈暸?憿?閮?甈?嚗??潛蜇憿?撖行嚗?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_sales', @level2type = N'COLUMN', @level2name = N'balance_due';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?嗆狡?巨?脣漲???UNPAID:?芯?甈? PARTIAL:?典?隞?, PAID:?券?隞?嚗?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_sales', @level2type = N'COLUMN', @level2name = N'invoice_status';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'靽格?湔??', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_sales', @level2type = N'COLUMN', @level2name = N'updated_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?撣喳??閮?甈?嚗撘?嚗CS001嚗?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_sales', @level2type = N'COLUMN', @level2name = N'accounting_sales_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'??瑕閮蝺刻?嚗??蛛?銝撠??嚗?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_sales', @level2type = N'COLUMN', @level2name = N'order_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'撣喳?蝮賡?憿?蝑??頠嚗?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_sales', @level2type = N'COLUMN', @level2name = N'total_amount';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'鞎∪??撣單狡蝞∠?銵剁??瑕蝡荔?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_sales';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?折?芸?瘚偌??, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_sales', @level2type = N'COLUMN', @level2name = N'accounting_sales_seq';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?箇??瓷?甈曉?閮鳴?憒甈暸?銵?敺?蝣潘?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_sales', @level2type = N'COLUMN', @level2name = N'note';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'隢狡/?亙董?桅?蝡??, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_sales', @level2type = N'COLUMN', @level2name = N'billing_date';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'鞎痊撖拇??瑟迨蝑董甈曄?鞎∪???鈭箏撌亥?嚗??蛛?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_sales', @level2type = N'COLUMN', @level2name = N'finance_employee_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'撱箇???', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_sales', @level2type = N'COLUMN', @level2name = N'created_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'???絞銝?潛巨?Ⅳ', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_sales', @level2type = N'COLUMN', @level2name = N'invoice_number';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'??隞狡?芣迫撖祇?????, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_sales', @level2type = N'COLUMN', @level2name = N'due_date';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?敺狡?皜撣喟??交?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'accounting_sales', @level2type = N'COLUMN', @level2name = N'paid_date';


GO
