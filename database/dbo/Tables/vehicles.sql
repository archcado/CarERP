/*
========================================================================
LEGACY SQL — 已停用，禁止用於正式部署

本檔為舊版 Schema（Schema v1），僅供歷史比對與資料遷移分析。
正式資料庫請使用：

database/deployment/000_deploy_schema_v3.sql

禁止單獨執行本檔，避免與 Schema v3 建立同名資料表。
========================================================================
*/

CREATE TABLE [dbo].[vehicles] (
    [vehicle_seq]      INT           IDENTITY (1, 1) NOT NULL,
    [vehicle_id]       AS            (CONVERT([varchar](6),'VEH'+right('000'+CONVERT([varchar](3),[vehicle_seq]),(3)))) PERSISTED NOT NULL,
    [vin]              VARCHAR (17)  NOT NULL,
    [license_plate]    VARCHAR (15)  NULL,
    [brand]            VARCHAR (50)  NOT NULL,
    [model_name]       VARCHAR (50)  NOT NULL,
    [manufacture_year] SMALLINT      NOT NULL,
    [color]            VARCHAR (20)  NULL,
    [displacement]     INT           NULL,
    [mileage]          INT           DEFAULT ((0)) NOT NULL,
    [current_status]   VARCHAR (30)  DEFAULT ('STOCK') NOT NULL,
    [note]             VARCHAR (500) NULL,
    [created_at]       DATETIME      DEFAULT (getdate()) NOT NULL,
    [updated_at]       DATETIME      DEFAULT (getdate()) NOT NULL,
    [price]            INT           NOT NULL,
    PRIMARY KEY CLUSTERED ([vehicle_id] ASC),
    CONSTRAINT [uq_vehicles_vin] UNIQUE NONCLUSTERED ([vin] ASC)
);


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?酉嚗?頠??之?隤芣?嚗?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicles', @level2type = N'COLUMN', @level2name = N'note';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?除??(cc)', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicles', @level2type = N'COLUMN', @level2name = N'displacement';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'頠??迂/閬', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicles', @level2type = N'COLUMN', @level2name = N'model_name';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?折?芸?瘚偌??, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicles', @level2type = N'COLUMN', @level2name = N'vehicle_seq';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'頠??Ⅳ', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicles', @level2type = N'COLUMN', @level2name = N'license_plate';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'頠?摨怠????潔蜓瑼”', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicles';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?桀?銵?????, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicles', @level2type = N'COLUMN', @level2name = N'mileage';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?箏?撟港遢', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicles', @level2type = N'COLUMN', @level2name = N'manufacture_year';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'頠?蝺刻?嚗?蝞?雿??澆?憒?VEH001嚗?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicles', @level2type = N'COLUMN', @level2name = N'vehicle_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'鞈??亙澈撱箇???', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicles', @level2type = N'COLUMN', @level2name = N'created_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'頠澈?Ⅳ (VIN)', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicles', @level2type = N'COLUMN', @level2name = N'vin';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?嗅?頠????STOCK:?典澈, PREPARING:?游?銝? SOLD:撌脣?綽?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicles', @level2type = N'COLUMN', @level2name = N'current_status';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'頠', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicles', @level2type = N'COLUMN', @level2name = N'color';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?敺?唳???, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicles', @level2type = N'COLUMN', @level2name = N'updated_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'瘙質???', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicles', @level2type = N'COLUMN', @level2name = N'brand';


GO


USE CarERP
GO

SELECT * FROM vehicles
