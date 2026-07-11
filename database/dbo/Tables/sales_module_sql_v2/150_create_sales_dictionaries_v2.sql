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
-- 瑼??迂嚗?50_create_sales_dictionaries_v2.sql
-- 鞈?摨恬?SQL Server
-- 璅∠?嚗平??蝔??梁摮
--
-- ?券?
--   ?葉撱箇?璆剖?璅∠??蝙?函?隞?Ⅳ???貉”??憪???
--
-- ?摮嚗?
--   1. sales_stages嚗?挾?瑕瞍???
--   2. opportunity_statuses嚗?璈脰?銝准?鈭扎?憭晞?瘨?
--   3. activity_types嚗閰晞??胯摨岫銋?寧?鈭?憿???
--   4. assignment_sources嚗蜓蝞⊥?瘣整?????矽?氬???蝘颯?
--   5. lost_reasons嚗?璈?憭勗???
--   6. follow_up_statuses嚗蕭頩文極雿?摰?????瘨???
--   7. follow_up_priorities嚗??研????乓?
--
-- ?垢?詨捆嚗?
--   ???code ?窒??sales-dictionaries.json ??camelCase 隞?Ⅳ嚗?
--   ?踹??垢??蝡臭蝙?典憟????詨潦?
--
-- MERGE 隤芣?嚗?
--   MERGE ?冽???瑁? seed script ??唳?＊蝷箏?蝔曹蒂鋆?蝻箸?鞈???
--   ?祆?銝?鞎砍?方?隞?Ⅳ嚗誑?踹??游?撌脣??函?憭鞈???
-- ============================================================================

-- ?剝?畾菟?格????詻?
CREATE TABLE [dbo].[sales_stages] (
    [stage_code]  VARCHAR(40)  NOT NULL,
    [stage_name]  NVARCHAR(50) NOT NULL,
    [sort_order]  TINYINT      NOT NULL,
    [is_active]   BIT          NOT NULL
        CONSTRAINT [df_sales_stages_is_active] DEFAULT ((1)),

    CONSTRAINT [pk_sales_stages]
        PRIMARY KEY CLUSTERED ([stage_code] ASC),

    CONSTRAINT [uq_sales_stages_name]
        UNIQUE NONCLUSTERED ([stage_name] ASC),

    CONSTRAINT [uq_sales_stages_sort_order]
        UNIQUE NONCLUSTERED ([sort_order] ASC)
);
GO

-- ??蝯?摮嚗?瞍??挾??蝞∠???
CREATE TABLE [dbo].[opportunity_statuses] (
    [status_code] VARCHAR(20)  NOT NULL,
    [status_name] NVARCHAR(50) NOT NULL,

    CONSTRAINT [pk_opportunity_statuses]
        PRIMARY KEY CLUSTERED ([status_code] ASC),

    CONSTRAINT [uq_opportunity_statuses_name]
        UNIQUE NONCLUSTERED ([status_name] ASC)
);
GO

-- 摰Ｘ鈭??蕭頩文極雿?函?瘣餃?憿?摮??
CREATE TABLE [dbo].[activity_types] (
    [activity_type_code] VARCHAR(30)  NOT NULL,
    [activity_type_name] NVARCHAR(50) NOT NULL,
    [is_active]          BIT          NOT NULL
        CONSTRAINT [df_activity_types_is_active] DEFAULT ((1)),

    CONSTRAINT [pk_activity_types]
        PRIMARY KEY CLUSTERED ([activity_type_code] ASC),

    CONSTRAINT [uq_activity_types_name]
        UNIQUE NONCLUSTERED ([activity_type_name] ASC)
);
GO

-- 摰Ｘ??靘?摮嚗?潛里?詨???曹蜓蝞～頂蝯望?鈭箏極?Ｙ???
CREATE TABLE [dbo].[assignment_sources] (
    [assignment_source_code] VARCHAR(30)  NOT NULL,
    [assignment_source_name] NVARCHAR(50) NOT NULL,

    CONSTRAINT [pk_assignment_sources]
        PRIMARY KEY CLUSTERED ([assignment_source_code] ASC),

    CONSTRAINT [uq_assignment_sources_name]
        UNIQUE NONCLUSTERED ([assignment_source_name] ASC)
);
GO

-- ??瘚仃??摮嚗?瞍?瘚仃??雿輻??
CREATE TABLE [dbo].[lost_reasons] (
    [lost_reason_code] VARCHAR(30)  NOT NULL,
    [lost_reason_name] NVARCHAR(50) NOT NULL,
    [is_active]        BIT          NOT NULL
        CONSTRAINT [df_lost_reasons_is_active] DEFAULT ((1)),

    CONSTRAINT [pk_lost_reasons]
        PRIMARY KEY CLUSTERED ([lost_reason_code] ASC),

    CONSTRAINT [uq_lost_reasons_name]
        UNIQUE NONCLUSTERED ([lost_reason_name] ASC)
);
GO

-- 餈質馱撌乩???望?????詻?
CREATE TABLE [dbo].[follow_up_statuses] (
    [follow_up_status_code] VARCHAR(20)  NOT NULL,
    [follow_up_status_name] NVARCHAR(50) NOT NULL,

    CONSTRAINT [pk_follow_up_statuses]
        PRIMARY KEY CLUSTERED ([follow_up_status_code] ASC),

    CONSTRAINT [uq_follow_up_statuses_name]
        UNIQUE NONCLUSTERED ([follow_up_status_name] ASC)
);
GO

-- 餈質馱撌乩??芸?摨血??詻?
CREATE TABLE [dbo].[follow_up_priorities] (
    [priority_code] VARCHAR(20)  NOT NULL,
    [priority_name] NVARCHAR(50) NOT NULL,
    [sort_order]    TINYINT      NOT NULL,

    CONSTRAINT [pk_follow_up_priorities]
        PRIMARY KEY CLUSTERED ([priority_code] ASC),

    CONSTRAINT [uq_follow_up_priorities_name]
        UNIQUE NONCLUSTERED ([priority_name] ASC),

    CONSTRAINT [uq_follow_up_priorities_order]
        UNIQUE NONCLUSTERED ([sort_order] ASC)
);
GO

-- ?????蝡舀摰???畾萸?
MERGE [dbo].[sales_stages] AS target
USING (
    VALUES
        ('assignedCustomer',          N'撌脣??恥??, 1),
        ('requirementConfirmed',      N'?瘙歇蝣箄?', 2),
        ('storeExperienceCompleted',  N'撌脣摨?撽?, 3),
        ('quotationSent',             N'?勗撌脤', 4),
        ('contractSigned',            N'??撌脩偷蝵?, 5),
        ('dealCompleted',             N'鈭斗?撌脣???, 6)
) AS source ([stage_code], [stage_name], [sort_order])
ON target.[stage_code] = source.[stage_code]
WHEN MATCHED THEN
    UPDATE SET
        target.[stage_name] = source.[stage_name],
        target.[sort_order] = source.[sort_order],
        target.[is_active] = 1
WHEN NOT MATCHED THEN
    INSERT ([stage_code], [stage_name], [sort_order], [is_active])
    VALUES (source.[stage_code], source.[stage_name], source.[sort_order], 1);
GO

-- ????璈???
MERGE [dbo].[opportunity_statuses] AS target
USING (
    VALUES
        ('open',      N'?脰?銝?),
        ('won',       N'撌脫?鈭?),
        ('lost',      N'撌脫?憭?),
        ('cancelled', N'撌脣?瘨?)
) AS source ([status_code], [status_name])
ON target.[status_code] = source.[status_code]
WHEN MATCHED THEN
    UPDATE SET target.[status_name] = source.[status_name]
WHEN NOT MATCHED THEN
    INSERT ([status_code], [status_name])
    VALUES (source.[status_code], source.[status_name]);
GO

-- ???暑????
MERGE [dbo].[activity_types] AS target
USING (
    VALUES
        ('phoneCall',          N'?餉店?舐窗'),
        ('message',            N'閮?舐鼠'),
        ('vehicleViewing',     N'?啣???'),
        ('testDrive',          N'閰虫?'),
        ('quotation',          N'?勗'),
        ('contractDiscussion', N'??閮?'),
        ('followUp',           N'餈質馱')
) AS source ([activity_type_code], [activity_type_name])
ON target.[activity_type_code] = source.[activity_type_code]
WHEN MATCHED THEN
    UPDATE SET
        target.[activity_type_name] = source.[activity_type_name],
        target.[is_active] = 1
WHEN NOT MATCHED THEN
    INSERT ([activity_type_code], [activity_type_name], [is_active])
    VALUES (source.[activity_type_code], source.[activity_type_name], 1);
GO

-- ???恥?嗅???皞?
MERGE [dbo].[assignment_sources] AS target
USING (
    VALUES
        ('manager',          N'銝餌恣?晷'),
        ('autoLoadBalance',  N'?芸?鞎???'),
        ('manualAdjust',     N'??隤踵'),
        ('systemMigration',  N'蝟餌絞頧宏')
) AS source ([assignment_source_code], [assignment_source_name])
ON target.[assignment_source_code] = source.[assignment_source_code]
WHEN MATCHED THEN
    UPDATE SET target.[assignment_source_name] = source.[assignment_source_name]
WHEN NOT MATCHED THEN
    INSERT ([assignment_source_code], [assignment_source_name])
    VALUES (source.[assignment_source_code], source.[assignment_source_name]);
GO

-- ????憭勗???
MERGE [dbo].[lost_reasons] AS target
USING (
    VALUES
        ('budget',        N'??銝雲'),
        ('timeline',      N'鞈潸眺??銝泵'),
        ('competing',     N'蝡嗅?瘥?銝?),
        ('interest',      N'摰Ｘ?閎銝雲'),
        ('priceTooHigh',  N'?寞??'),
        ('competitorWon', N'蝡嗅??漱')
) AS source ([lost_reason_code], [lost_reason_name])
ON target.[lost_reason_code] = source.[lost_reason_code]
WHEN MATCHED THEN
    UPDATE SET
        target.[lost_reason_name] = source.[lost_reason_name],
        target.[is_active] = 1
WHEN NOT MATCHED THEN
    INSERT ([lost_reason_code], [lost_reason_name], [is_active])
    VALUES (source.[lost_reason_code], source.[lost_reason_name], 1);
GO

-- ???蕭頩斤???隞?暹??望????蝞?銝神?亙??詻?
MERGE [dbo].[follow_up_statuses] AS target
USING (
    VALUES
        ('scheduled', N'撌脣???),
        ('completed', N'撌脣???),
        ('cancelled', N'撌脣?瘨?)
) AS source ([follow_up_status_code], [follow_up_status_name])
ON target.[follow_up_status_code] = source.[follow_up_status_code]
WHEN MATCHED THEN
    UPDATE SET target.[follow_up_status_name] = source.[follow_up_status_name]
WHEN NOT MATCHED THEN
    INSERT ([follow_up_status_code], [follow_up_status_name])
    VALUES (source.[follow_up_status_code], source.[follow_up_status_name]);
GO

-- ???蕭頩文?漲??
MERGE [dbo].[follow_up_priorities] AS target
USING (
    VALUES
        ('normal', N'銝??, 1),
        ('high',   N'擃?,   2),
        ('urgent', N'蝺?, 3)
) AS source ([priority_code], [priority_name], [sort_order])
ON target.[priority_code] = source.[priority_code]
WHEN MATCHED THEN
    UPDATE SET
        target.[priority_name] = source.[priority_name],
        target.[sort_order] = source.[sort_order]
WHEN NOT MATCHED THEN
    INSERT ([priority_code], [priority_name], [sort_order])
    VALUES (source.[priority_code], source.[priority_name], source.[sort_order]);
GO
