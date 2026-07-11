/*
========================================================================
LEGACY SQL — 已停用，禁止用於正式部署

本檔為舊版 Schema（Schema v1），僅供歷史比對與資料遷移分析。
正式資料庫請使用：

database/deployment/000_deploy_schema_v3.sql

禁止單獨執行本檔，避免與 Schema v3 建立同名資料表。
========================================================================
*/

CREATE TABLE [dbo].[documents] (
    [document_seq]   INT           IDENTITY (1, 1) NOT NULL,
    [document_id]    AS            (CONVERT([varchar](6),'DOC'+right('000'+CONVERT([varchar](3),[document_seq]),(3)))) PERSISTED NOT NULL,
    [vehicle_id]     VARCHAR (6)   NULL,
    [customer_id]    VARCHAR (6)   NULL,
    [order_id]       VARCHAR (6)   NULL,
    [procurement_id] VARCHAR (6)   NULL,
    [employee_id]    VARCHAR (6)   NOT NULL,
    [doc_type]       VARCHAR (50)  NOT NULL,
    [file_path]      VARCHAR (255) NOT NULL,
    [note]           VARCHAR (500) NULL,
    [created_at]     DATETIME      DEFAULT (getdate()) NOT NULL,
    [updated_at]     DATETIME      DEFAULT (getdate()) NOT NULL,
    [sign_date]      DATETIME      NOT NULL,
    [customer_sign]  INT           NOT NULL,
    [sale_sign]      INT           NOT NULL,
    PRIMARY KEY CLUSTERED ([document_id] ASC),
    CONSTRAINT [fk_documents_customer] FOREIGN KEY ([customer_id]) REFERENCES [dbo].[customers] ([customer_id]),
    CONSTRAINT [fk_documents_employee] FOREIGN KEY ([employee_id]) REFERENCES [dbo].[employees] ([employee_id]),
    CONSTRAINT [fk_documents_order] FOREIGN KEY ([order_id]) REFERENCES [dbo].[orders] ([order_id]),
    CONSTRAINT [fk_documents_procurement] FOREIGN KEY ([procurement_id]) REFERENCES [dbo].[procurements] ([procurement_id]),
    CONSTRAINT [fk_documents_vehicle] FOREIGN KEY ([vehicle_id]) REFERENCES [dbo].[vehicles] ([vehicle_id])
);


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?亦閮?嚗????瑕閮蝺刻?嚗??蛛?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'order_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?辣蝔桅?蝝啣?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'doc_type';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'摰Ｘ蝪賢?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'customer_sign';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'???????嗡?隤芣?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'note';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?辣?敺耨?寧????, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'updated_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?亦頠??嚗???頠?蝺刻?嚗??蛛?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'vehicle_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'????隞嗅蔣???辣撖阡?瑼?頝臬?蝞∠?銵?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?亦摰Ｘ?嚗???摰Ｘ蝺刻?嚗??蛛?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'customer_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?折?芸?瘚偌??, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'document_seq';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?亦?脰疏?嚗????∟頃?桃楊??憭嚗?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'procurement_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'鞎痊銝????撖拇甇斗?隞嗥??∪極撌亥?嚗??蛛?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'employee_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'璆剖?蝪賢?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'sale_sign';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?辣蝞∠?蝺刻?嚗?蝞?雿??澆?憒?DOC001嚗?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'document_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'隡箸??典祕擃?獢摮楝敺??蝡臬摮局蝬脣? URL嚗?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'file_path';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'瑼?銝撱箇???', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'created_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'蝪賢??交?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'sign_date';


GO
