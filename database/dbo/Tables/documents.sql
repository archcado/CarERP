CREATE TABLE [dbo].[documents] (
    [document_seq]   INT           IDENTITY (1, 1) NOT NULL,
    [document_id]    AS            (CONVERT([varchar](6),'DOC'+right('000'+CONVERT([varchar](3),[document_seq]),(3)))) PERSISTED NOT NULL,
    [vehicle_id]     VARCHAR (6)   NULL,
    [customer_id]    VARCHAR (6)   NULL,
    [order_id]       VARCHAR (6)   NULL,
    [procurement_id] VARCHAR (12)   NULL,
    [employee_id]    VARCHAR (6)   NOT NULL,
    [doc_type]       VARCHAR (50)  NOT NULL,
    [file_path]      VARCHAR (255) NOT NULL,
    [note]           VARCHAR (500) NULL,
    [created_at]     DATETIME      DEFAULT (getdate()) NOT NULL,
    [updated_at]     DATETIME      DEFAULT (getdate()) NOT NULL,
    [sign_date]      DATETIME      NOT NULL,
    [customer_sign]  INT           NOT NULL,
    [sale_sign]      INT           NOT NULL,
    PRIMARY KEY CLUSTERED ([document_id] ASC),
    CONSTRAINT [fk_documents_customer] FOREIGN KEY ([customer_id]) REFERENCES [dbo].[customers] ([customer_id]),
    CONSTRAINT [fk_documents_employee] FOREIGN KEY ([employee_id]) REFERENCES [dbo].[employees] ([employee_id]),
    CONSTRAINT [fk_documents_order] FOREIGN KEY ([order_id]) REFERENCES [dbo].[orders] ([order_id]),
    CONSTRAINT [fk_documents_procurement] FOREIGN KEY ([procurement_id]) REFERENCES [dbo].[procurements] ([procurement_id]),
    CONSTRAINT [fk_documents_vehicle] FOREIGN KEY ([vehicle_id]) REFERENCES [dbo].[vehicles] ([vehicle_id])
);


CREATE UNIQUE NONCLUSTERED INDEX [uq_documents_order]
ON [dbo].[documents] ([order_id])
WHERE [order_id] IS NOT NULL;

CREATE UNIQUE NONCLUSTERED INDEX [uq_documents_procurement]
ON [dbo].[documents] ([procurement_id])
WHERE [procurement_id] IS NOT NULL;

GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'若為訂單關聯，對應的銷售訂單編號（外鍵）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'order_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'文件種類細分', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'doc_type';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'客戶簽名', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'customer_sign';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'合約備忘錄或其他說明', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'note';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'文件最後修改異動時間', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'updated_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'若為車輛關聯，對應的車輛編號（外鍵）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'vehicle_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'合約、證件影像與文件實體檔案路徑管理表', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'若為客戶關聯，對應的客戶編號（外鍵）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'customer_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'內部自增流水號', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'document_seq';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'若為進貨關聯，對應的採購單編號（外鍵）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'procurement_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'負責上傳、經手或審核此文件的員工工號（外鍵）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'employee_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'業務簽名', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'sale_sign';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'文件管理編號（計算欄位，格式如：DOC001）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'document_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'伺服器實體檔案儲存路徑（或雲端儲存槽網址 URL）', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'file_path';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'檔案上傳建立時間', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'created_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'簽名日期', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'documents', @level2type = N'COLUMN', @level2name = N'sign_date';


GO

