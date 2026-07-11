/*
========================================================================
LEGACY SQL — 已停用，禁止用於正式部署

本檔為舊版 Schema（Schema v1），僅供歷史比對與資料遷移分析。
正式資料庫請使用：

database/deployment/000_deploy_schema_v3.sql

禁止單獨執行本檔，避免與 Schema v3 建立同名資料表。
========================================================================
*/

CREATE TABLE [dbo].[customer_statuses] (
    [customer_status_id]   TINYINT       IDENTITY (1, 1) NOT NULL,
    [customer_status_name] VARCHAR (50)  NOT NULL,
    [description]          VARCHAR (200) NULL,
    PRIMARY KEY CLUSTERED ([customer_status_id] ASC),
    CONSTRAINT [uq_status_name] UNIQUE NONCLUSTERED ([customer_status_name] ASC)
);


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'???瘞渲? ID', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customer_statuses', @level2type = N'COLUMN', @level2name = N'customer_status_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'摰Ｘ????貉”', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customer_statuses';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'???蝢拇?餈?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customer_statuses', @level2type = N'COLUMN', @level2name = N'description';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'???蝔梧?憒?瞏???脖葉?歇蝪賜???憭梧?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customer_statuses', @level2type = N'COLUMN', @level2name = N'customer_status_name';


GO
