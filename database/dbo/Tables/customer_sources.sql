/*
========================================================================
LEGACY SQL — 已停用，禁止用於正式部署

本檔為舊版 Schema（Schema v1），僅供歷史比對與資料遷移分析。
正式資料庫請使用：

database/deployment/000_deploy_schema_v3.sql

禁止單獨執行本檔，避免與 Schema v3 建立同名資料表。
========================================================================
*/

CREATE TABLE [dbo].[customer_sources] (
    [source_id]   TINYINT       IDENTITY (1, 1) NOT NULL,
    [source_name] VARCHAR (50)  NOT NULL,
    [description] VARCHAR (200) NULL,
    PRIMARY KEY CLUSTERED ([source_id] ASC),
    CONSTRAINT [uq_source_name] UNIQUE NONCLUSTERED ([source_name] ASC)
);


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'靘?瘚偌??ID', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customer_sources', @level2type = N'COLUMN', @level2name = N'source_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'摰Ｘ靘?摮銵?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customer_sources';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'靘?閰喟敦隤芣?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customer_sources', @level2type = N'COLUMN', @level2name = N'description';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'靘??迂嚗?嚗雯頝臬誨????蝝嫘???頝臬恥嚗?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customer_sources', @level2type = N'COLUMN', @level2name = N'source_name';


GO
