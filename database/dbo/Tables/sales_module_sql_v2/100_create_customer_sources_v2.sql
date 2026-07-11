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
-- 瑼??迂嚗?00_create_customer_sources_v2.sql
-- 鞈?摨恬?SQL Server
-- 璅∠?嚗恥?嗉?璆剖?瘚?嚗蝷???
--
-- ?券?
--   撱箇??恥?嗡?皞??貉”嚗?靘恥?嗡蜓瑼? source_code 憭雿輻??
--   ?垢 customers.json ??sales-dictionaries.json 雿輻 website?ine??
--   facebook 蝑摰誨蝣潘??迨鞈?摨怎?交窒?函?誨蝣潘??踹? API 憿?頧???
--
-- ?平閬?嚗?
--   1. source_code ?舐帘摰?蝟餌絞隞?Ⅳ嚗???憿舐內??隤踵???
--   2. source_name ?舐?擃葉?＊蝷箏?蝔梧??臭??垢銝??詨?銵其蝙?具?
--   3. is_active ?冽?靘?嚗?撱箄降?湔?芷撌脰◤摰Ｘ撘????
--
-- ?訾???嚗?
--   ?∪?蝵株??”??
--
-- 鋡思??”雿輻嚗?
--   customers.source_code
-- ============================================================================

-- 撱箇?摰Ｘ靘?摮銝餉”??
CREATE TABLE [dbo].[customer_sources] (
    [source_code] VARCHAR(30)  NOT NULL,
    [source_name] NVARCHAR(50) NOT NULL,
    [description] NVARCHAR(200) NULL,
    [sort_order]  TINYINT      NULL,
    [is_active]   BIT          NOT NULL
        CONSTRAINT [df_customer_sources_is_active] DEFAULT ((1)),

    CONSTRAINT [pk_customer_sources]
        PRIMARY KEY CLUSTERED ([source_code] ASC),

    CONSTRAINT [uq_customer_sources_name]
        UNIQUE NONCLUSTERED ([source_name] ASC)
);
GO

-- 撖怠?桀??垢撌脖蝙?函?靘?隞?Ⅳ嚗?銴銵??湔?迂??摨?
MERGE [dbo].[customer_sources] AS target
USING (
    VALUES
        ('website',   N'摰蝬脩?',       1),
        ('line',      N'LINE 摰撣唾?',  2),
        ('facebook',  N'Facebook 撱??',  3),
        ('google',    N'Google ??',     4),
        ('walkIn',    N'?撣?摰?,        5),
        ('referral',  N'?恥頧?蝝?,      6),
        ('instagram', N'Instagram',       7),
        ('event',     N'瘣餃??',        8)
) AS source ([source_code], [source_name], [sort_order])
ON target.[source_code] = source.[source_code]
WHEN MATCHED THEN
    UPDATE SET
        target.[source_name] = source.[source_name],
        target.[sort_order] = source.[sort_order],
        target.[is_active] = 1
WHEN NOT MATCHED THEN
    INSERT ([source_code], [source_name], [sort_order], [is_active])
    VALUES (source.[source_code], source.[source_name], source.[sort_order], 1);
GO
