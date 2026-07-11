/*
========================================================================
LEGACY SQL — 已停用，禁止用於正式部署

本檔為舊版 Schema（Schema v1），僅供歷史比對與資料遷移分析。
正式資料庫請使用：

database/deployment/000_deploy_schema_v3.sql

禁止單獨執行本檔，避免與 Schema v3 建立同名資料表。
========================================================================
*/

CREATE TABLE [dbo].[employee_positions] (
    [position_id]   TINYINT       IDENTITY (1, 1) NOT NULL,
    [position_name] VARCHAR (50)  NOT NULL,
    [description]   VARCHAR (200) NULL,
    PRIMARY KEY CLUSTERED ([position_id] ASC),
    CONSTRAINT [uq_position_name] UNIQUE NONCLUSTERED ([position_name] ASC)
);


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?瑚??瑁痊?膩', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employee_positions', @level2type = N'COLUMN', @level2name = N'description';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?瑚?瘚偌??ID', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employee_positions', @level2type = N'COLUMN', @level2name = N'position_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?瑚??迂嚗?嚗?桃??瓷?雁靽格?撣恬?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employee_positions', @level2type = N'COLUMN', @level2name = N'position_name';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?∪極?瑚?摮銵?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employee_positions';


GO
