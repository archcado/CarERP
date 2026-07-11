CREATE TABLE [dbo].[salespersons] (
    [salesperson_seq]          INT           IDENTITY (1, 1) NOT NULL,
    [salesperson_id]           AS            (CONVERT([varchar](6),'SAL'+right('000'+CONVERT([varchar](3),[salesperson_seq]),(3)))) PERSISTED NOT NULL,
    [employee_id]              VARCHAR (6)   NOT NULL,
    [max_active_opportunities] INT           NULL,
    [accepting_assignments]    BIT           DEFAULT ((1)) NOT NULL,
    [note]                     VARCHAR (500) NULL,
    [created_at]               DATETIME      DEFAULT (getdate()) NOT NULL,
    [updated_at]               DATETIME      DEFAULT (getdate()) NOT NULL,
    PRIMARY KEY CLUSTERED ([salesperson_id] ASC),
    CONSTRAINT [fk_salespersons_employee] FOREIGN KEY ([employee_id]) REFERENCES [dbo].[employees] ([employee_id]),
    CONSTRAINT [uq_salespersons_employee] UNIQUE NONCLUSTERED ([employee_id] ASC)
);


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'備註欄位', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'salespersons', @level2type = N'COLUMN', @level2name = N'note';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'最後更新時間', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'salespersons', @level2type = N'COLUMN', @level2name = N'updated_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'目前是否接受新商機指派（1:接受, 0:暫停）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'salespersons', @level2type = N'COLUMN', @level2name = N'accepting_assignments';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'業務代號（計算欄位，格式如：SAL001）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'salespersons', @level2type = N'COLUMN', @level2name = N'salesperson_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'建立時間', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'salespersons', @level2type = N'COLUMN', @level2name = N'created_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'最大同時跟進商機上限數量', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'salespersons', @level2type = N'COLUMN', @level2name = N'max_active_opportunities';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'內部自增流水號', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'salespersons', @level2type = N'COLUMN', @level2name = N'salesperson_seq';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'對應員工工號（外鍵）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'salespersons', @level2type = N'COLUMN', @level2name = N'employee_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'業務人員延伸資料表', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'salespersons';


GO

