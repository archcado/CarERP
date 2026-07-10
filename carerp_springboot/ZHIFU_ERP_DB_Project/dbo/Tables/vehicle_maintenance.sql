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

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'整備進度狀態（IN_PROGRESS:施工中, COMPLETED:已完工）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicle_maintenance', @level2type = N'COLUMN', @level2name = N'maintenance_status';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'最後修改時間', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicle_maintenance', @level2type = N'COLUMN', @level2name = N'updated_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'送修/開工日期', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicle_maintenance', @level2type = N'COLUMN', @level2name = N'start_date';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'車輛內外裝整備與報修紀錄表', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicle_maintenance';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'委託的外部保修廠/美容商名稱', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicle_maintenance', @level2type = N'COLUMN', @level2name = N'vendor_name';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'維修紀錄單號（計算欄位，格式如：MNT001）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicle_maintenance', @level2type = N'COLUMN', @level2name = N'maintenance_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'完工交付日期', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicle_maintenance', @level2type = N'COLUMN', @level2name = N'completion_date';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'建立時間', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicle_maintenance', @level2type = N'COLUMN', @level2name = N'created_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'內部自增流水號', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicle_maintenance', @level2type = N'COLUMN', @level2name = N'maintenance_seq';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'花費的整備維修費用成本', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicle_maintenance', @level2type = N'COLUMN', @level2name = N'cost';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'整備或維修項目明細說明', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicle_maintenance', @level2type = N'COLUMN', @level2name = N'item_description';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'關聯車輛編號（外鍵）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'vehicle_maintenance', @level2type = N'COLUMN', @level2name = N'vehicle_id';


GO

