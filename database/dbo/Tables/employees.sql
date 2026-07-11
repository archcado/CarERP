/*
========================================================================
LEGACY SQL — 已停用，禁止用於正式部署

本檔為舊版 Schema（Schema v1），僅供歷史比對與資料遷移分析。
正式資料庫請使用：

database/deployment/000_deploy_schema_v3.sql

禁止單獨執行本檔，避免與 Schema v3 建立同名資料表。
========================================================================
*/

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

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'????, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employees', @level2type = N'COLUMN', @level2name = N'employment_status';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?舐窗?餉店', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employees', @level2type = N'COLUMN', @level2name = N'employee_phone';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?∪極撌亥?嚗?蝞?雿??澆?憒?EMP001嚗?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employees', @level2type = N'COLUMN', @level2name = N'employee_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'鞈??敺?唳???, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employees', @level2type = N'COLUMN', @level2name = N'updated_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?折?芸?瘚偌??, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employees', @level2type = N'COLUMN', @level2name = N'employee_seq';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'頨怠?霅???, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employees', @level2type = N'COLUMN', @level2name = N'national_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'撱箇???', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employees', @level2type = N'COLUMN', @level2name = N'created_at';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?瑚?撠? ID', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employees', @level2type = N'COLUMN', @level2name = N'position_id';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?酉甈?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employees', @level2type = N'COLUMN', @level2name = N'note';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?∪極銝餅?銵?, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employees';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?餃??萎辣靽∠拳', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employees', @level2type = N'COLUMN', @level2name = N'employee_email';


GO

EXECUTE sp_addextendedproperty @name = N'MS_Description', @value = N'?∪極?祕憪?', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'employees', @level2type = N'COLUMN', @level2name = N'employee_name';


GO
