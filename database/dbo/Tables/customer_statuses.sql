CREATE TABLE [dbo].[customer_statuses] (
    [customer_status_id]   TINYINT       IDENTITY (1, 1) NOT NULL,
    [customer_status_name] VARCHAR (50)  NOT NULL,
    [description]          VARCHAR (200) NULL,
    PRIMARY KEY CLUSTERED ([customer_status_id] ASC),
    CONSTRAINT [uq_status_name] UNIQUE NONCLUSTERED ([customer_status_name] ASC)
);


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'狀態流水號 ID', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customer_statuses', @level2type = N'COLUMN', @level2name = N'customer_status_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'客戶狀態字典表', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customer_statuses';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'狀態定義描述', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customer_statuses', @level2type = N'COLUMN', @level2name = N'description';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'狀態名稱（如：潛在、跟進中、已簽約、流失）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customer_statuses', @level2type = N'COLUMN', @level2name = N'customer_status_name';


GO

