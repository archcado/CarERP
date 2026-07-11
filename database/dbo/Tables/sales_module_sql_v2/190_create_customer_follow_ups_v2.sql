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
-- 瑼??迂嚗?90_create_customer_follow_ups_v2.sql
-- 鞈?摨恬?SQL Server
-- 璅∠?嚗平?蕭頩文極雿?銵???
--
-- ?券?
--   靽??芯?餈質馱撌乩??摰?嚗?瘨????舀璆剖?撌乩??啁?????
--   ?望??蕭頩斗??柴??亙??舐窗?暹?餈質馱??勗歇摰? KPI??
--
-- ?????
--   scheduled嚗??芸???completed_at ??cancelled_at 敹???NULL??
--   completed嚗??? completed_at嚗?銝??摮 cancelled_at??
--   cancelled嚗??? cancelled_at嚗?銝??摮 completed_at??
--
-- 瘜冽?嚗?
--   ???乓??暹????航??澈瘞訾?????靘?scheduled_at ?????
--   ??閮?嚗?甇支??曉 follow_up_statuses??
--
-- ?訾???嚗?
--   customers
--   salespersons
--   sales_opportunities
--   activity_types
--   follow_up_statuses
--   follow_up_priorities
-- ============================================================================

-- 撱箇??芯?餈質馱撌乩???鈭?鞈?銵具?
CREATE TABLE [dbo].[customer_follow_ups] (
    -- ?Ｙ? FU001?U002 蝑蕭頩文極雿誨蝣潦?
    [follow_up_seq]       INT            IDENTITY (1, 1) NOT NULL,
    [follow_up_id]        AS (
        CONVERT(
            VARCHAR(10),
            'FU' + RIGHT('000' + CONVERT(VARCHAR(3), [follow_up_seq]), 3)
        )
    ) PERSISTED NOT NULL,

    -- 餈質馱撠情??鞎祆平???豢??批?璈??胯?
    [customer_id]         VARCHAR(6)     NOT NULL,
    [salesperson_id]      VARCHAR(6)     NOT NULL,
    [opportunity_id]      VARCHAR(6)     NULL,
    [follow_up_type_code] VARCHAR(30)    NOT NULL,

    -- ????漲??極雿???
    [scheduled_at]        DATETIME2(0)   NOT NULL,
    [priority_code]       VARCHAR(20)    NOT NULL
        CONSTRAINT [df_customer_follow_ups_priority] DEFAULT ('normal'),
    [status_code]         VARCHAR(20)    NOT NULL
        CONSTRAINT [df_customer_follow_ups_status] DEFAULT ('scheduled'),

    -- ?瑁??批捆??????蝯???
    [purpose]             NVARCHAR(500)  NOT NULL,
    [result]              NVARCHAR(200)  NULL,
    [completion_summary]  NVARCHAR(500)  NULL,
    [completed_at]        DATETIME2(0)   NULL,
    [cancelled_at]        DATETIME2(0)   NULL,
    [note]                NVARCHAR(500)  NULL,

    [created_at]          DATETIME2(0)   NOT NULL
        CONSTRAINT [df_customer_follow_ups_created_at] DEFAULT (SYSDATETIME()),
    [updated_at]          DATETIME2(0)   NOT NULL
        CONSTRAINT [df_customer_follow_ups_updated_at] DEFAULT (SYSDATETIME()),

    CONSTRAINT [pk_customer_follow_ups]
        PRIMARY KEY CLUSTERED ([follow_up_id] ASC),

    CONSTRAINT [fk_customer_follow_ups_customer]
        FOREIGN KEY ([customer_id])
        REFERENCES [dbo].[customers] ([customer_id]),

    CONSTRAINT [fk_customer_follow_ups_salesperson]
        FOREIGN KEY ([salesperson_id])
        REFERENCES [dbo].[salespersons] ([salesperson_id]),

    CONSTRAINT [fk_customer_follow_ups_opportunity]
        FOREIGN KEY ([opportunity_id])
        REFERENCES [dbo].[sales_opportunities] ([opportunity_id]),

    CONSTRAINT [fk_customer_follow_ups_type]
        FOREIGN KEY ([follow_up_type_code])
        REFERENCES [dbo].[activity_types] ([activity_type_code]),

    CONSTRAINT [fk_customer_follow_ups_priority]
        FOREIGN KEY ([priority_code])
        REFERENCES [dbo].[follow_up_priorities] ([priority_code]),

    CONSTRAINT [fk_customer_follow_ups_status]
        FOREIGN KEY ([status_code])
        REFERENCES [dbo].[follow_up_statuses] ([follow_up_status_code]),

    -- ?脫迫??撌乩???鋡急?閮???????
    CONSTRAINT [ck_customer_follow_ups_lifecycle]
        CHECK (
            (
                [status_code] = 'scheduled'
                AND [completed_at] IS NULL
                AND [cancelled_at] IS NULL
            )
            OR
            (
                [status_code] = 'completed'
                AND [completed_at] IS NOT NULL
                AND [cancelled_at] IS NULL
            )
            OR
            (
                [status_code] = 'cancelled'
                AND [cancelled_at] IS NOT NULL
                AND [completed_at] IS NULL
            )
        )
);
GO

-- ?舀璆剖?撌乩??唳閰Ｖ??乓暹???摰?????
CREATE INDEX [ix_customer_follow_ups_salesperson_schedule]
ON [dbo].[customer_follow_ups] (
    [salesperson_id],
    [status_code],
    [scheduled_at]
);
GO

-- ?舀?亦??桐?摰Ｘ?蕭頩斗風?脰?銝?甈⊥?蝔?
CREATE INDEX [ix_customer_follow_ups_customer_schedule]
ON [dbo].[customer_follow_ups] (
    [customer_id],
    [scheduled_at] DESC
);
GO

-- ?芣????臬?璈?餈質馱撌乩????交迨 filtered index??
CREATE INDEX [ix_customer_follow_ups_opportunity]
ON [dbo].[customer_follow_ups] ([opportunity_id])
WHERE [opportunity_id] IS NOT NULL;
GO
