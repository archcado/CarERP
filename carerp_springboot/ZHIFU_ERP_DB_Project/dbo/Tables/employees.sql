CREATE TABLE [dbo].[employees] (
    [employee_seq]      INT           IDENTITY (1, 1) NOT NULL,
    [employee_id]       AS            (CONVERT([varchar](6),'EMP'+right('000'+CONVERT([varchar](3),[employee_seq]),(3)))) PERSISTED NOT NULL,
    [employee_name]     VARCHAR (50)  NOT NULL,
    [national_id]       CHAR (10)     NOT NULL,
    [employee_phone]    VARCHAR (20)  NULL,
    [employee_email]    VARCHAR (100) NULL,
    [position_id]       TINYINT       NOT NULL,
    [employment_status] VARCHAR (20)  DEFAULT ('ACTIVE') NOT NULL,
    [note]              VARCHAR (500) NULL,
    [created_at]        DATETIME      DEFAULT (getdate()) NOT NULL,
    [updated_at]        DATETIME      DEFAULT (getdate()) NOT NULL,
    PRIMARY KEY CLUSTERED ([employee_id] ASC),
    CONSTRAINT [fk_employees_position] FOREIGN KEY ([position_id]) REFERENCES [dbo].[employee_positions] ([position_id]),
    CONSTRAINT [uq_employees_email] UNIQUE NONCLUSTERED ([employee_email] ASC),
    CONSTRAINT [uq_employees_national_id] UNIQUE NONCLUSTERED ([national_id] ASC)
);


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'啟用狀態', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employees', @level2type = N'COLUMN', @level2name = N'employment_status';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'聯絡電話', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employees', @level2type = N'COLUMN', @level2name = N'employee_phone';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'員工工號（計算欄位，格式如：EMP001）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employees', @level2type = N'COLUMN', @level2name = N'employee_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'資料最後更新時間', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employees', @level2type = N'COLUMN', @level2name = N'updated_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'內部自增流水號', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employees', @level2type = N'COLUMN', @level2name = N'employee_seq';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'身分證字號', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employees', @level2type = N'COLUMN', @level2name = N'national_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'建立時間', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employees', @level2type = N'COLUMN', @level2name = N'created_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'職位對應 ID', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employees', @level2type = N'COLUMN', @level2name = N'position_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'備註欄位', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employees', @level2type = N'COLUMN', @level2name = N'note';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'員工主檔表', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employees';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'電子郵件信箱', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employees', @level2type = N'COLUMN', @level2name = N'employee_email';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'員工真實姓名', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employees', @level2type = N'COLUMN', @level2name = N'employee_name';


GO

