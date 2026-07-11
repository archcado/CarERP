/*
========================================================================
LEGACY SQL — 已停用，禁止用於正式部署

本檔為舊版 Schema（Sales Schema v2），僅供歷史比對與資料遷移分析。
正式資料庫請使用：

database/deployment/000_deploy_schema_v3.sql

禁止單獨執行本檔，避免與 Schema v3 建立同名資料表。
========================================================================
*/

-- ============================================================================
-- 瑼??迂嚗?40_create_customers_v2.sql
-- 鞈?摨恬?SQL Server
-- 璅∠?嚗恥?嗥恣??CRM
--
-- ?券?
--   撱箇?摰Ｘ銝餅?嚗?摮恥?嗅?祈???皞???蝞??末頠???
--
-- ?垢撠?嚗?
--   customers.json?ustomer-distribute.js ??salesperson-customers.js
--   雿輻 budgetMin?udgetMax?referredBrand?referredModel 蝑?雿?
--
-- ??閮剛?嚗?
--   1. customer_id 雿輻 C001 ?澆?嚗?亙????蝡航???
--   2. ?祈”銝?乩?摮??鞎祆平???箏銝甈?靘???
--   3. 摰Ｘ?桀?鞎痊璆剖?? customer_assignments 銝?is_current = 1 ??
--      蝝??敺??靽????甇瑕??
--   4. customer_status_code ??sales opportunity ??status_code 銝???
--
-- ?訾???嚗?
--   customer_sources
--   customer_statuses
-- ============================================================================

-- 撱箇?摰Ｘ銝餅???
CREATE TABLE [dbo].[customers] (
    -- ?Ｙ??垢雿輻??C001?002 蝑恥?嗡誨蝣潦?
    [customer_seq]         INT            IDENTITY (1, 1) NOT NULL,
    [customer_id]          AS (
        CONVERT(
            VARCHAR(6),
            'C' + RIGHT('000' + CONVERT(VARCHAR(3), [customer_seq]), 3)
        )
    ) PERSISTED NOT NULL,

    -- 摰Ｘ?舐窗鞈???
    [customer_name]        NVARCHAR(100)  NOT NULL,
    [customer_phone]       VARCHAR(20)    NOT NULL,
    [customer_email]       VARCHAR(100)   NULL,

    -- 摰Ｘ銝餅????靘??誑摮憭蝞∠???
    [customer_status_code] VARCHAR(30)    NOT NULL,
    [source_code]          VARCHAR(30)    NOT NULL,

    -- 璆剖??瘙???撌乩??唬蝙?函?????憟質???
    [budget_min]           DECIMAL(12, 2) NULL,
    [budget_max]           DECIMAL(12, 2) NULL,
    [preferred_brand]      NVARCHAR(50)   NULL,
    [preferred_model]      NVARCHAR(100)  NULL,

    [note]                 NVARCHAR(500)  NULL,
    [created_at]           DATETIME2(0)   NOT NULL
        CONSTRAINT [df_customers_created_at] DEFAULT (SYSDATETIME()),
    [updated_at]           DATETIME2(0)   NOT NULL
        CONSTRAINT [df_customers_updated_at] DEFAULT (SYSDATETIME()),

    CONSTRAINT [pk_customers]
        PRIMARY KEY CLUSTERED ([customer_id] ASC),

    CONSTRAINT [fk_customers_status]
        FOREIGN KEY ([customer_status_code])
        REFERENCES [dbo].[customer_statuses] ([customer_status_code]),

    CONSTRAINT [fk_customers_source]
        FOREIGN KEY ([source_code])
        REFERENCES [dbo].[customer_sources] ([source_code]),

    CONSTRAINT [uq_customers_phone]
        UNIQUE NONCLUSTERED ([customer_phone] ASC),

    CONSTRAINT [ck_customers_budget]
        CHECK (
            ([budget_min] IS NULL OR [budget_min] >= 0)
            AND
            ([budget_max] IS NULL OR [budget_max] >= 0)
            AND
            (
                [budget_min] IS NULL
                OR [budget_max] IS NULL
                OR [budget_min] <= [budget_max]
            )
        )
);
GO

-- ?舀靘恥?嗥???撱箇????亥岷?啣恥?嗚??恥?嗚?
CREATE INDEX [ix_customers_status_created]
ON [dbo].[customers] ([customer_status_code], [created_at] DESC);
GO

-- ?舀摰Ｘ靘?蝯梯???BI ????
CREATE INDEX [ix_customers_source]
ON [dbo].[customers] ([source_code]);
GO
