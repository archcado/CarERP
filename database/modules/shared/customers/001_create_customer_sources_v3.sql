-- =====================================================================
-- 檔案：001_create_customer_sources_v3.sql
-- 版本：Schema v3（正式整合版本）
-- 資料庫：CarERP（SQL Server）
-- 原始依據：智富車庫 ERP 原版 Schema + 既有銷售模組資料模型
-- 整合原則：保留既有業務流程，依 v3 模組路徑與共用資料邊界整理
-- 注意：本檔不是憑空建立；欄位與關聯均由既有 SQL 整合而來
-- =====================================================================

-- ============================================================================
-- 檔案名稱：001_create_customer_sources_v3.sql
-- 資料庫：SQL Server
-- 模組：客戶與業務流程／基礎字典
--
-- 用途：
--   建立「客戶來源」字典表，提供客戶主檔的 source_code 外鍵使用。
--   前端 customers.json 與 sales-dictionaries.json 使用 website、line、
--   facebook 等固定代碼，因此資料庫直接沿用相同代碼，避免 API 額外轉換。
--
-- 商業規則：
--   1. source_code 是穩定的系統代碼，不應因顯示文字調整而改名。
--   2. source_name 是繁體中文顯示名稱，可供前端下拉選單或報表使用。
--   3. is_active 用於停用來源，不建議直接刪除已被客戶引用的資料。
--
-- 相依關係：
--   無前置資料表。
--
-- 被下列表使用：
--   customers.source_code
-- ============================================================================

-- 建立客戶來源字典主表。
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

-- 寫入目前前端已使用的來源代碼；重複執行時更新名稱與排序。
MERGE [dbo].[customer_sources] AS target
USING (
    VALUES
        ('website',   N'官方網站',       1),
        ('line',      N'LINE 官方帳號',  2),
        ('facebook',  N'Facebook 廣告',  3),
        ('google',    N'Google 搜尋',     4),
        ('walkIn',    N'門市來客',        5),
        ('referral',  N'舊客轉介紹',      6),
        ('instagram', N'Instagram',       7),
        ('event',     N'活動名單',        8)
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
