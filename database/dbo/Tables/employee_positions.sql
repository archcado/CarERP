CREATE TABLE [dbo].[employee_positions] (
    [position_id]   TINYINT       IDENTITY (1, 1) NOT NULL,
    [position_name] VARCHAR (50)  NOT NULL,
    [description]   VARCHAR (200) NULL,
    PRIMARY KEY CLUSTERED ([position_id] ASC),
    CONSTRAINT [uq_position_name] UNIQUE NONCLUSTERED ([position_name] ASC)
);


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'職位職責描述', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employee_positions', @level2type = N'COLUMN', @level2name = N'description';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'職位流水號 ID', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employee_positions', @level2type = N'COLUMN', @level2name = N'position_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'職位名稱（如：銷售經理、財務、維修技師）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employee_positions', @level2type = N'COLUMN', @level2name = N'position_name';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'員工職位字典表', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employee_positions';


GO

