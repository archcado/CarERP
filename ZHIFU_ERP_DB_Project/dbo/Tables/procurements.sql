CREATE TABLE [dbo].[procurements] (
    [procurement_seq]   INT           IDENTITY (1, 1) NOT NULL,
    [procurement_id]    AS            (CONVERT([varchar](6),'PUR'+right('000'+CONVERT([varchar](3),[procurement_seq]),(3)))) PERSISTED NOT NULL,
    [vehicle_id]        VARCHAR (6)   NOT NULL,
    [supplier_name]     VARCHAR (100) NOT NULL,
    [procurement_date]  DATE          NOT NULL,
    [purchase_price]    INT           NOT NULL,
    [buyer_employee_id] VARCHAR (6)   NOT NULL,
    [note]              VARCHAR (500) NULL,
    [created_at]        DATETIME      DEFAULT (getdate()) NOT NULL,
    [updated_at]        DATETIME      DEFAULT (getdate()) NOT NULL,
    PRIMARY KEY CLUSTERED ([procurement_id] ASC),
    CONSTRAINT [fk_procurements_buyer] FOREIGN KEY ([buyer_employee_id]) REFERENCES [dbo].[employees] ([employee_id]),
    CONSTRAINT [fk_procurements_vehicle] FOREIGN KEY ([vehicle_id]) REFERENCES [dbo].[vehicles] ([vehicle_id]),
    CONSTRAINT [uq_procurements_vehicle] UNIQUE NONCLUSTERED ([vehicle_id] ASC)
);


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'修改更新時間', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'procurements', @level2type = N'COLUMN', @level2name = N'updated_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'收購尋車與盤車採購單主檔表', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'procurements';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'內部自增流水號', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'procurements', @level2type = N'COLUMN', @level2name = N'procurement_seq';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'採購進貨單號（計算欄位，格式如：PUR001）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'procurements', @level2type = N'COLUMN', @level2name = N'procurement_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'購入的車輛編號（外鍵，一對一關聯）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'procurements', @level2type = N'COLUMN', @level2name = N'vehicle_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'原車主姓名或盤車同業商號', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'procurements', @level2type = N'COLUMN', @level2name = N'supplier_name';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'採購成交日期', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'procurements', @level2type = N'COLUMN', @level2name = N'procurement_date';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'合約採購進價總額', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'procurements', @level2type = N'COLUMN', @level2name = N'purchase_price';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'負責點交看車的採購人員工號（外鍵）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'procurements', @level2type = N'COLUMN', @level2name = N'buyer_employee_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'備註資訊', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'procurements', @level2type = N'COLUMN', @level2name = N'note';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'建立時間', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'procurements', @level2type = N'COLUMN', @level2name = N'created_at';


GO

