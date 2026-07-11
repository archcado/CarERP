CREATE TABLE [dbo].[customer_sources] (
    [source_id]   TINYINT       IDENTITY (1, 1) NOT NULL,
    [source_name] VARCHAR (50)  NOT NULL,
    [description] VARCHAR (200) NULL,
    PRIMARY KEY CLUSTERED ([source_id] ASC),
    CONSTRAINT [uq_source_name] UNIQUE NONCLUSTERED ([source_name] ASC)
);


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'來源流水號 ID', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customer_sources', @level2type = N'COLUMN', @level2name = N'source_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'客戶來源字典表', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customer_sources';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'來源詳細說明', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customer_sources', @level2type = N'COLUMN', @level2name = N'description';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'來源名稱（如：網路廣告、朋友介紹、展間過路客）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'customer_sources', @level2type = N'COLUMN', @level2name = N'source_name';


GO

