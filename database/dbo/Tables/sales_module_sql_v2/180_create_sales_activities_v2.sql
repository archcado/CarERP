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
-- 瑼??迂嚗?80_create_sales_activities_v2.sql
-- 鞈?摨恬?SQL Server
-- 璅∠?嚗恥?嗡???瘣餃?蝝??
--
-- ?券?
--   靽?撌脩??潛??恥?嗡???靘??餉店???胯摨岫銋?嫘?
--   ??閮????祈蕭頩扎?
--
-- ??customer_follow_ups ?榆?堆?
--   sales_activities ?胯歇?潛??風?脩???
--   customer_follow_ups ?胯?摰?敺???撌乩?????
--
-- ?垢?詨捆嚗?
--   JSON ?曉?????activityDate嚗ctivityAt ??description嚗ummary??
--   鞈?摨怠靽? activity_at ??summary嚗?蝡舐摰?View ?撓?箏蝯??
--   ?踹????脣??詨?鞈???
--
-- ?訾???嚗?
--   customers
--   salespersons
--   sales_opportunities
--   activity_types
-- ============================================================================

-- 撱箇?撌脩??摰Ｘ鈭?甇瑕銵具?
CREATE TABLE [dbo].[sales_activities] (
    -- ?Ｙ? ACT0001?CT0002 蝑暑?誨蝣潦?
    [activity_seq]       INT            IDENTITY (1, 1) NOT NULL,
    [activity_id]        AS (
        CONVERT(
            VARCHAR(10),
            'ACT' + RIGHT('0000' + CONVERT(VARCHAR(4), [activity_seq]), 4)
        )
    ) PERSISTED NOT NULL,

    -- 瘥?瘣餃?敹?閮?摰Ｘ?銵平?????航??????
    [customer_id]        VARCHAR(6)     NOT NULL,
    [salesperson_id]     VARCHAR(6)     NOT NULL,
    [opportunity_id]     VARCHAR(6)     NULL,
    [activity_type_code] VARCHAR(30)    NOT NULL,

    -- 瘣餃?撖阡??潛?????閬?蝯???
    [activity_at]        DATETIME2(0)   NOT NULL,
    [summary]            NVARCHAR(500)  NOT NULL,
    [result]             NVARCHAR(200)  NULL,
    [note]               NVARCHAR(500)  NULL,

    [created_at]         DATETIME2(0)   NOT NULL
        CONSTRAINT [df_sales_activities_created_at] DEFAULT (SYSDATETIME()),

    CONSTRAINT [pk_sales_activities]
        PRIMARY KEY CLUSTERED ([activity_id] ASC),

    CONSTRAINT [fk_sales_activities_customer]
        FOREIGN KEY ([customer_id])
        REFERENCES [dbo].[customers] ([customer_id]),

    CONSTRAINT [fk_sales_activities_salesperson]
        FOREIGN KEY ([salesperson_id])
        REFERENCES [dbo].[salespersons] ([salesperson_id]),

    CONSTRAINT [fk_sales_activities_opportunity]
        FOREIGN KEY ([opportunity_id])
        REFERENCES [dbo].[sales_opportunities] ([opportunity_id]),

    CONSTRAINT [fk_sales_activities_type]
        FOREIGN KEY ([activity_type_code])
        REFERENCES [dbo].[activity_types] ([activity_type_code])
);
GO

-- ?舀??摰Ｘ?餈蝯∠???鈭?甇瑕??
CREATE INDEX [ix_sales_activities_customer_time]
ON [dbo].[sales_activities] (
    [customer_id],
    [activity_at] DESC
);
GO

-- ?舀?亥岷璆剖??犖瘣餃?蝝??撌乩???
CREATE INDEX [ix_sales_activities_salesperson_time]
ON [dbo].[sales_activities] (
    [salesperson_id],
    [activity_at] DESC
);
GO

-- ?芣????臬?璈?瘣餃????交迨 filtered index??
CREATE INDEX [ix_sales_activities_opportunity]
ON [dbo].[sales_activities] ([opportunity_id])
WHERE [opportunity_id] IS NOT NULL;
GO
