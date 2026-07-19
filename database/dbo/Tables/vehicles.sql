CREATE TABLE [dbo].[vehicles] (
    [vehicle_seq]      INT            IDENTITY (1, 1) NOT NULL,
    [vehicle_id]       AS (
        CONVERT(
            [varchar](6),
            'VEH' + RIGHT(
                '000' + CONVERT([varchar](3), [vehicle_seq]),
                (3)
            )
        )
    ) PERSISTED NOT NULL,
    [vin]              VARCHAR (17)   NOT NULL,
    [license_plate]    VARCHAR (15)   NULL,
    [brand]            VARCHAR (50)   NOT NULL,
    [model_name]       VARCHAR (50)   NOT NULL,
    [manufacture_year] SMALLINT       NOT NULL,
    [color]            VARCHAR (20)   NULL,
    [displacement]     INT            NULL,
    [mileage]          INT            DEFAULT ((0)) NOT NULL,
    [current_status]   VARCHAR (30)   DEFAULT ('STOCK') NOT NULL,
    [note]             VARCHAR (500)  NULL,
    [created_at]       DATETIME       DEFAULT (GETDATE()) NOT NULL,
    [updated_at]       DATETIME       DEFAULT (GETDATE()) NOT NULL,
    [suggested_price]  DECIMAL (12,0) NOT NULL,

    PRIMARY KEY CLUSTERED ([vehicle_id] ASC),

    CONSTRAINT [uq_vehicles_vin]
        UNIQUE NONCLUSTERED ([vin] ASC),

    CONSTRAINT [ck_vehicles_suggested_price]
        CHECK ([suggested_price] >= 0)
);
GO

EXECUTE sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'備註（如車況重大瑕疵說明）',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'vehicles',
    @level2type = N'COLUMN',
    @level2name = N'note';
GO

EXECUTE sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'排氣量（cc）',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'vehicles',
    @level2type = N'COLUMN',
    @level2name = N'displacement';
GO

EXECUTE sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'車型名稱或規格',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'vehicles',
    @level2type = N'COLUMN',
    @level2name = N'model_name';
GO

EXECUTE sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'內部自增流水號',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'vehicles',
    @level2type = N'COLUMN',
    @level2name = N'vehicle_seq';
GO

EXECUTE sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'車牌號碼',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'vehicles',
    @level2type = N'COLUMN',
    @level2name = N'license_plate';
GO

EXECUTE sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'車輛庫存與規格主檔表',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'vehicles';
GO

EXECUTE sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'目前行駛里程數',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'vehicles',
    @level2type = N'COLUMN',
    @level2name = N'mileage';
GO

EXECUTE sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'出廠年份',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'vehicles',
    @level2type = N'COLUMN',
    @level2name = N'manufacture_year';
GO

EXECUTE sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'車輛編號（計算欄位，格式如 VEH001）',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'vehicles',
    @level2type = N'COLUMN',
    @level2name = N'vehicle_id';
GO

EXECUTE sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'資料入庫建立時間',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'vehicles',
    @level2type = N'COLUMN',
    @level2name = N'created_at';
GO

EXECUTE sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'車身號碼（VIN）',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'vehicles',
    @level2type = N'COLUMN',
    @level2name = N'vin';
GO

EXECUTE sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'當前車輛狀態（STOCK：在庫、PREPARING：整備中、SOLD：已售出）',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'vehicles',
    @level2type = N'COLUMN',
    @level2name = N'current_status';
GO

EXECUTE sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'車色',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'vehicles',
    @level2type = N'COLUMN',
    @level2name = N'color';
GO

EXECUTE sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'最後更新時間',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'vehicles',
    @level2type = N'COLUMN',
    @level2name = N'updated_at';
GO

EXECUTE sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'汽車品牌',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'vehicles',
    @level2type = N'COLUMN',
    @level2name = N'brand';
GO

EXECUTE sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'車輛對外建議售價，金額單位為新台幣元，不保留小數',
    @level0type = N'SCHEMA',
    @level0name = N'dbo',
    @level1type = N'TABLE',
    @level1name = N'vehicles',
    @level2type = N'COLUMN',
    @level2name = N'suggested_price';
GO