-- =====================================================================
-- 檔案：060_create_sales_dictionaries_v3.sql
-- 版本：Schema v3（正式整合版本）
-- 資料庫：CarERP（SQL Server）
-- 原始依據：智富車庫 ERP 原版 Schema + 既有銷售模組資料模型
-- 整合原則：保留既有業務流程，依 v3 模組路徑與共用資料邊界整理
-- 注意：本檔不是憑空建立；欄位與關聯均由既有 SQL 整合而來
-- =====================================================================

-- ============================================================================
-- 檔案名稱：060_create_sales_dictionaries_v3.sql
-- 資料庫：SQL Server
-- 模組：業務流程／共用字典
--
-- 用途：
--   集中建立業務模組會使用的代碼型字典表與初始資料。
--
-- 包含字典：
--   1. sales_stages：六階段銷售漏斗。
--   2. opportunity_statuses：商機進行中、成交、流失、取消。
--   3. activity_types：電話、訊息、到店、試乘、報價等互動類型。
--   4. assignment_sources：主管指派、自動分配、手動調整、資料轉移。
--   5. lost_reasons：商機流失原因。
--   6. follow_up_statuses：追蹤工作的安排、完成、取消狀態。
--   7. follow_up_priorities：一般、高、緊急。
--
-- 前端相容：
--   所有 code 均沿用 sales-dictionaries.json 的 camelCase 代碼，
--   避免前端與後端使用兩套不同字典值。
--
-- MERGE 說明：
--   MERGE 用於重複執行 seed script 時更新既有顯示名稱並補上缺漏資料。
--   本檔不負責刪除舊代碼，以避免破壞已存在的外鍵資料。
-- ============================================================================

-- 六階段銷售漏斗字典。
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

-- 商機結果字典，與漏斗階段分開管理。
CREATE TABLE [dbo].[opportunity_statuses] (
    [status_code] VARCHAR(20)  NOT NULL,
    [status_name] NVARCHAR(50) NOT NULL,

    CONSTRAINT [pk_opportunity_statuses]
        PRIMARY KEY CLUSTERED ([status_code] ASC),

    CONSTRAINT [uq_opportunity_statuses_name]
        UNIQUE NONCLUSTERED ([status_name] ASC)
);
GO

-- 客戶互動與追蹤工作共用的活動類型字典。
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

-- 客戶分配來源字典，用於稽核分配是由主管、系統或人工產生。
CREATE TABLE [dbo].[assignment_sources] (
    [assignment_source_code] VARCHAR(30)  NOT NULL,
    [assignment_source_name] NVARCHAR(50) NOT NULL,

    CONSTRAINT [pk_assignment_sources]
        PRIMARY KEY CLUSTERED ([assignment_source_code] ASC),

    CONSTRAINT [uq_assignment_sources_name]
        UNIQUE NONCLUSTERED ([assignment_source_name] ASC)
);
GO

-- 商機流失原因字典，供漏斗流失分析使用。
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

-- 追蹤工作生命週期狀態字典。
CREATE TABLE [dbo].[follow_up_statuses] (
    [follow_up_status_code] VARCHAR(20)  NOT NULL,
    [follow_up_status_name] NVARCHAR(50) NOT NULL,

    CONSTRAINT [pk_follow_up_statuses]
        PRIMARY KEY CLUSTERED ([follow_up_status_code] ASC),

    CONSTRAINT [uq_follow_up_statuses_name]
        UNIQUE NONCLUSTERED ([follow_up_status_name] ASC)
);
GO

-- 追蹤工作優先度字典。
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

-- 初始化六個前端既定漏斗階段。
MERGE [dbo].[sales_stages] AS target
USING (
    VALUES
        ('assignedCustomer',          N'已分配客戶', 1),
        ('requirementConfirmed',      N'需求已確認', 2),
        ('storeExperienceCompleted',  N'已到店體驗', 3),
        ('quotationSent',             N'報價已送出', 4),
        ('contractSigned',            N'合約已簽署', 5),
        ('dealCompleted',             N'交易已完成', 6)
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

-- 初始化商機狀態。
MERGE [dbo].[opportunity_statuses] AS target
USING (
    VALUES
        ('open',      N'進行中'),
        ('won',       N'已成交'),
        ('lost',      N'已流失'),
        ('cancelled', N'已取消')
) AS source ([status_code], [status_name])
ON target.[status_code] = source.[status_code]
WHEN MATCHED THEN
    UPDATE SET target.[status_name] = source.[status_name]
WHEN NOT MATCHED THEN
    INSERT ([status_code], [status_name])
    VALUES (source.[status_code], source.[status_name]);
GO

-- 初始化活動類型。
MERGE [dbo].[activity_types] AS target
USING (
    VALUES
        ('phoneCall',          N'電話聯絡'),
        ('message',            N'訊息聯繫'),
        ('vehicleViewing',     N'到店看車'),
        ('testDrive',          N'試乘'),
        ('quotation',          N'報價'),
        ('contractDiscussion', N'合約討論'),
        ('followUp',           N'追蹤')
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

-- 初始化客戶分配來源。
MERGE [dbo].[assignment_sources] AS target
USING (
    VALUES
        ('manager',          N'主管指派'),
        ('autoLoadBalance',  N'自動負載分配'),
        ('manualAdjust',     N'手動調整'),
        ('systemMigration',  N'系統轉移')
) AS source ([assignment_source_code], [assignment_source_name])
ON target.[assignment_source_code] = source.[assignment_source_code]
WHEN MATCHED THEN
    UPDATE SET target.[assignment_source_name] = source.[assignment_source_name]
WHEN NOT MATCHED THEN
    INSERT ([assignment_source_code], [assignment_source_name])
    VALUES (source.[assignment_source_code], source.[assignment_source_name]);
GO

-- 初始化流失原因。
MERGE [dbo].[lost_reasons] AS target
USING (
    VALUES
        ('budget',        N'預算不足'),
        ('timeline',      N'購買時程不符'),
        ('competing',     N'競品比較中'),
        ('interest',      N'客戶興趣不足'),
        ('priceTooHigh',  N'價格因素'),
        ('competitorWon', N'競品成交')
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

-- 初始化追蹤狀態；今日與逾期由日期動態計算，不寫入字典。
MERGE [dbo].[follow_up_statuses] AS target
USING (
    VALUES
        ('scheduled', N'已安排'),
        ('completed', N'已完成'),
        ('cancelled', N'已取消')
) AS source ([follow_up_status_code], [follow_up_status_name])
ON target.[follow_up_status_code] = source.[follow_up_status_code]
WHEN MATCHED THEN
    UPDATE SET target.[follow_up_status_name] = source.[follow_up_status_name]
WHEN NOT MATCHED THEN
    INSERT ([follow_up_status_code], [follow_up_status_name])
    VALUES (source.[follow_up_status_code], source.[follow_up_status_name]);
GO

-- 初始化追蹤優先度。
MERGE [dbo].[follow_up_priorities] AS target
USING (
    VALUES
        ('normal', N'一般', 1),
        ('high',   N'高',   2),
        ('urgent', N'緊急', 3)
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
