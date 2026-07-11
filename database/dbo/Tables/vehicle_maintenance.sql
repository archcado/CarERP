/*
========================================================================
LEGACY SQL — 已停用，禁止用於正式部署

本檔為舊版 Schema（Schema v1），僅供歷史比對與資料遷移分析。
正式資料庫請使用：

database/deployment/000_deploy_schema_v3.sql

禁止單獨執行本檔，避免與 Schema v3 建立同名資料表。
========================================================================
*/

CREATE TABLE [dbo].[vehicle_maintenance] (
    [maintenance_seq]    INT             IDENTITY (1, 1) NOT NULL,
    [maintenance_id]     AS              (CONVERT([varchar](6),'MNT'+right('000'+CONVERT([varchar](3),[maintenance_seq]),(3)))) PERSISTED NOT NULL,
    [vehicle_id]         VARCHAR (6)     NOT NULL,
    [vendor_name]        VARCHAR (100)   NULL,
    [item_description]   VARCHAR (500)   NOT NULL,
    [cost]               DECIMAL (12, 2) DEFAULT ((0.00)) NOT NULL,
    [start_date]         DATE            NOT NULL,
    [completion_date]    DATE            NULL,
    [maintenance_status] VARCHAR (20)    DEFAULT ('IN_PROGRESS') NOT NULL,
    [created_at]         DATETIME        DEFAULT (getdate()) NOT NULL,
    [updated_at]         DATETIME        DEFAULT (getdate()) NOT NULL,
    PRIMARY KEY CLUSTERED ([maintenance_id] ASC),
    CONSTRAINT [fk_maintenance_vehicle] FOREIGN KEY ([vehicle_id]) REFERENCES [dbo].[vehicles] ([vehicle_id])
);


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?游??脣漲???IN_PROGRESS:?賢極銝? COMPLETED:撌脣?撌伐?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicle_maintenance', @level2type = N'COLUMN', @level2name = N'maintenance_status';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?敺耨?寞???, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicle_maintenance', @level2type = N'COLUMN', @level2name = N'updated_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?耨/?極?交?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicle_maintenance', @level2type = N'COLUMN', @level2name = N'start_date';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'頠??批?鋆???曹耨蝝?”', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicle_maintenance';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'憪????其?靽桀?/蝢捆??蝔?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicle_maintenance', @level2type = N'COLUMN', @level2name = N'vendor_name';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'蝬凋耨蝝???閮?甈?嚗撘?嚗NT001嚗?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicle_maintenance', @level2type = N'COLUMN', @level2name = N'maintenance_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'摰極鈭支??交?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicle_maintenance', @level2type = N'COLUMN', @level2name = N'completion_date';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'撱箇???', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicle_maintenance', @level2type = N'COLUMN', @level2name = N'created_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?折?芸?瘚偌??, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicle_maintenance', @level2type = N'COLUMN', @level2name = N'maintenance_seq';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?梯祥??雁靽株祥?冽???, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicle_maintenance', @level2type = N'COLUMN', @level2name = N'cost';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?游??雁靽桅??格?蝝啗牧??, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicle_maintenance', @level2type = N'COLUMN', @level2name = N'item_description';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?頠?蝺刻?嚗??蛛?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicle_maintenance', @level2type = N'COLUMN', @level2name = N'vehicle_id';


GO
