/* ============================================================================
    智富車庫 CarERP｜完整跨模組 Demo Seed v4
    檔名：001_full_demo_seed_v4.sql

   唯一前置：先執行 database/dbo/000_rebuild_carerp_schema_v6.sql

   本檔整合並取代標準測試流程中的舊分散 Seed：
   - 010_sales_demo_seed.sql
   - 012_local_auth_demo_seed.sql
   - 015_vehicle_procurement_accounting_demo_seed_v6.sql
   - 020_dashboard_demo_seed_v1.sql

   執行結果：
   - 固定 S001～S005 五位業務
   - 80 位客戶、60 筆分配、60 筆商機、100 筆活動、45 筆追蹤
   - 50 輛車、50 筆車源、65 筆整備
    - 28 筆訂單：20 完成、4 待處理、4 取消
    - 40 筆文件：20 售車、20 收車
   - 跨 2026-01～2026-07 的銷售、採購、帳務與佣金資料
   - 2026-07-01～2026-07-31 具備客戶、商機、活動、訂單、採購與帳務資料
   - 大量基礎資料採集合式 INSERT，避免逐筆 WHILE 造成執行時間過長

   注意：
   1. 本檔只新增 Demo 資料，不建立、不刪除、不修改資料表或 View。
   2. 請在剛執行完 000 的乾淨 CarERP 資料庫上執行。
   3. 不需再執行 021_migrate_customer_sources_camel_case.sql。
   4. 任一階段驗證失敗會中止；各主要區段均使用交易保護。

   v4 調整：
   - 補齊全部 50 輛 Demo 車籍的 vehicles.fuel_type。
   - vehicles.suggested_price 維持車輛建議售價。
   - vehicles.purchase_price 維持實際收車價格，並作為採購查詢的價格來源。
   - 採購查詢以 vehicle_id 關聯 vehicles，不以 procurements.purchase_price 作為價格來源。
   ============================================================================ */

/* ============================================================================
   CarERP 銷售模組 Demo Seed
   來源：前端 JSON 範例資料；欄位依 000_rebuild_carerp_schema_v6.sql 轉換
   適用：已完成 V3 重建、核心業務資料表仍為空的 CarERP 資料庫

   重要映射：
   - JSON C001..C056 -> SQL Server 計算欄位 CUS001..CUS056
   - 業務代號維持 S001..S005
   - preferredBrand + preferredModel 合併寫入 customer_preferred_model
   - JSON 的 hireDate/birthDate/avatarUrl/terminatedAt 因目前 employees 無對應欄位，不寫入
   - +08:00 時區資料以台灣本地時間寫入 DATETIME2(0)
   ============================================================================ */

USE [CarERP];
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;
GO

/* ---------- 前置檢查：避免把 Demo Seed 疊加到既有正式資料 ---------- */
IF EXISTS (SELECT 1 FROM [dbo].[employees])
BEGIN
    THROW 52001, N'Seed 中止：dbo.employees 已有資料，請使用全新重建的空資料庫。', 1;
END;

IF EXISTS (SELECT 1 FROM [dbo].[salespersons])
BEGIN
    THROW 52001, N'Seed 中止：dbo.salespersons 已有資料，請使用全新重建的空資料庫。', 1;
END;

IF EXISTS (SELECT 1 FROM [dbo].[customers])
BEGIN
    THROW 52001, N'Seed 中止：dbo.customers 已有資料，請使用全新重建的空資料庫。', 1;
END;

IF EXISTS (SELECT 1 FROM [dbo].[customer_assignments])
BEGIN
    THROW 52001, N'Seed 中止：dbo.customer_assignments 已有資料，請使用全新重建的空資料庫。', 1;
END;

IF EXISTS (SELECT 1 FROM [dbo].[sales_opportunities])
BEGIN
    THROW 52001, N'Seed 中止：dbo.sales_opportunities 已有資料，請使用全新重建的空資料庫。', 1;
END;

IF EXISTS (SELECT 1 FROM [dbo].[sales_activities])
BEGIN
    THROW 52001, N'Seed 中止：dbo.sales_activities 已有資料，請使用全新重建的空資料庫。', 1;
END;

IF EXISTS (SELECT 1 FROM [dbo].[customer_follow_ups])
BEGIN
    THROW 52001, N'Seed 中止：dbo.customer_follow_ups 已有資料，請使用全新重建的空資料庫。', 1;
END;

BEGIN TRY
    BEGIN TRANSACTION;

    /* ---------- 1. 補齊前端 Demo 所需字典 ---------- */
    MERGE [dbo].[customer_statuses] AS target
    USING (VALUES
    ('active', N'有效客戶', 1),
    ('won', N'已成交客戶', 1),
    ('lost', N'已流失客戶', 1),
    ('dormant', N'沉睡客戶', 1),
    ('inactive', N'停用客戶', 1)
    ) AS source ([status_name], [description], [is_active])
      ON LOWER(target.[status_name]) = LOWER(source.[status_name])
    WHEN MATCHED THEN
      UPDATE SET target.[status_name] = source.[status_name],
                 target.[description] = CONVERT(VARCHAR(200), source.[description]),
                 target.[is_active] = source.[is_active]
    WHEN NOT MATCHED THEN
      INSERT ([status_name], [description], [is_active])
      VALUES (source.[status_name], CONVERT(VARCHAR(200), source.[description]), source.[is_active]);

    MERGE [dbo].[customer_sources] AS target
    USING (VALUES
    ('officialWebsite', N'官方網站', 1),
    ('googleSearch', N'Google 搜尋', 1),
    ('facebook', N'Facebook', 1),
    ('instagram', N'Instagram', 1),
    ('lineOfficial', N'LINE 官方帳號', 1),
    ('walkIn', N'門市來客', 1),
    ('customerReferral', N'客戶轉介', 1),
    ('event', N'活動名單', 1),
    ('other', N'其他', 1),
    ('auto8891', N'8891 汽車平台', 1),
    ('sumPlatform', N'SUM 汽車平台', 1),
    ('hotPlatform', N'HOT 大聯盟', 1),
    ('phoneInquiry', N'電話來詢', 1)
    ) AS source ([source_name], [description], [is_active])
      ON target.[source_name] = source.[source_name]
    WHEN MATCHED THEN
      UPDATE SET target.[source_name] = source.[source_name],
                 target.[description] = CONVERT(VARCHAR(200), source.[description]),
                 target.[is_active] = source.[is_active]
    WHEN NOT MATCHED THEN
      INSERT ([source_name], [description], [is_active])
      VALUES (source.[source_name], CONVERT(VARCHAR(200), source.[description]), source.[is_active]);

    MERGE [dbo].[employee_positions] AS target
    USING (VALUES
    (N'資深銷售顧問', N'銷售部職位'),
    (N'銷售顧問', N'銷售部職位'),
    (N'系統管理員', N'系統管理職位'),
    (N'帳務人員', N'帳務部職位')
    ) AS source ([position_name], [description])
      ON target.[position_name] = CONVERT(VARCHAR(50), source.[position_name])
    WHEN MATCHED THEN
      UPDATE SET target.[description] = CONVERT(VARCHAR(200), source.[description])
    WHEN NOT MATCHED THEN
      INSERT ([position_name], [description])
      VALUES (CONVERT(VARCHAR(50), source.[position_name]), CONVERT(VARCHAR(200), source.[description]));

    /* ---------- 2. 員工與業務 ---------- */
    CREATE TABLE #employee_seed (
        [seed_order] INT NOT NULL PRIMARY KEY,
        [source_salesperson_id] VARCHAR(6) NOT NULL,
        [employee_name] NVARCHAR(50) NOT NULL,
        [national_id] CHAR(10) NOT NULL,
        [employee_phone] VARCHAR(20) NULL,
        [employee_email] VARCHAR(100) NULL,
        [position_name] NVARCHAR(50) NOT NULL,
        [employment_status] VARCHAR(20) NOT NULL,
        [max_active_opportunities] INT NULL,
        [accepting_assignments] BIT NOT NULL,
        [note] NVARCHAR(500) NULL
    );

    INSERT INTO #employee_seed
        ([seed_order], [source_salesperson_id], [employee_name], [national_id], [employee_phone], [employee_email], [position_name], [employment_status], [max_active_opportunities], [accepting_assignments], [note])
    VALUES
    (1, 'S001', N'王大明', 'E000000001', '0900000001', 'sales01@carerp.test', N'資深銷售顧問', 'ACTIVE', 20, 1, N'Demo salesperson data'),
    (2, 'S002', N'李佳穎', 'E000000002', '0900000002', 'sales02@carerp.test', N'銷售顧問', 'ACTIVE', 20, 1, N'Demo salesperson data'),
    (3, 'S003', N'陳建宏', 'E000000003', '0900000003', 'sales03@carerp.test', N'銷售顧問', 'ACTIVE', 20, 1, N'Demo salesperson data'),
    (4, 'S004', N'林雅婷', 'E000000004', '0900000004', 'sales04@carerp.test', N'銷售顧問', 'ACTIVE', 20, 1, N'Demo salesperson data'),
    (5, 'S005', N'張家豪', 'E000000005', '0900000005', 'sales05@carerp.test', N'銷售顧問', 'ACTIVE', 20, 1, N'Demo salesperson data');

    DECLARE @i INT = 1;
    INSERT INTO [dbo].[employees]
        ([employee_name], [national_id], [employee_phone], [employee_email], [position_id], [employment_status], [note])
    SELECT TOP (2147483647)
        CONVERT(VARCHAR(50), es.[employee_name]), es.[national_id], es.[employee_phone], es.[employee_email],
        ep.[position_id], es.[employment_status], CONVERT(VARCHAR(500), es.[note])
    FROM #employee_seed es
    INNER JOIN [dbo].[employee_positions] ep
        ON ep.[position_name] = CONVERT(VARCHAR(50), es.[position_name])
    ORDER BY es.[seed_order];

    CREATE TABLE #employee_map (
        [source_salesperson_id] VARCHAR(6) NOT NULL PRIMARY KEY,
        [employee_id] VARCHAR(6) NOT NULL
    );

    INSERT INTO #employee_map ([source_salesperson_id], [employee_id])
    SELECT es.[source_salesperson_id], e.[employee_id]
    FROM #employee_seed es
    INNER JOIN [dbo].[employees] e ON e.[employee_email] = es.[employee_email];

    INSERT INTO [dbo].[salespersons]
        ([employee_id], [max_active_opportunities], [accepting_assignments], [note])
    SELECT TOP (2147483647)
        em.[employee_id], es.[max_active_opportunities], es.[accepting_assignments], es.[note]
    FROM #employee_seed es
    INNER JOIN #employee_map em ON em.[source_salesperson_id] = es.[source_salesperson_id]
    ORDER BY es.[seed_order];

    /* ---------- 3. 本機管理員與帳務員工 ---------- */
    INSERT INTO [dbo].[employees]
        ([employee_name], [national_id], [employee_phone], [employee_email], [position_id], [employment_status], [note])
    SELECT N'系統管理員', 'A100000001', '0900000101', 'admin@carerp.test', ep.[position_id], 'ACTIVE', N'Local auth demo'
    FROM [dbo].[employee_positions] ep
    WHERE ep.[position_name] = CONVERT(VARCHAR(50), N'系統管理員');

    INSERT INTO [dbo].[employees]
        ([employee_name], [national_id], [employee_phone], [employee_email], [position_id], [employment_status], [note])
    SELECT N'帳務人員', 'A200000002', '0900000102', 'accounting@carerp.test', ep.[position_id], 'ACTIVE', N'Local auth demo'
    FROM [dbo].[employee_positions] ep
    WHERE ep.[position_name] = CONVERT(VARCHAR(50), N'帳務人員');

    /* ---------- 4. 七個本機登入帳號 ---------- */
    MERGE [dbo].[roles] AS target
    USING (VALUES
        ('ADMIN', N'系統管理員', N'全部系統權限', 1),
        ('ACCOUNTING', N'帳務人員', N'帳務與訂單權限', 1),
        ('SALES', N'業務人員', N'業務與客戶管理權限', 1)
    ) AS source ([role_code], [role_name], [description], [is_active])
      ON target.[role_code] = source.[role_code]
    WHEN MATCHED THEN UPDATE SET
        target.[role_name] = CONVERT(VARCHAR(50), source.[role_name]),
        target.[description] = CONVERT(VARCHAR(200), source.[description]),
        target.[is_active] = source.[is_active]
    WHEN NOT MATCHED THEN
      INSERT ([role_code], [role_name], [description], [is_active])
      VALUES (source.[role_code], CONVERT(VARCHAR(50), source.[role_name]),
              CONVERT(VARCHAR(200), source.[description]), source.[is_active]);

    CREATE TABLE #sales_account_seed (
        [seed_order] INT NOT NULL PRIMARY KEY,
        [account] VARCHAR(100) NOT NULL UNIQUE,
        [password_hash] VARCHAR(255) NOT NULL
    );

    INSERT INTO #sales_account_seed ([seed_order], [account], [password_hash])
    VALUES
    (1, 'sales01', '$2a$10$vGjEhajokw1v6qOpvSqMDOpmXNBI7XQG1YpD0nYF5Mb56Kbx4Sode'),
    (2, 'sales02', '$2a$10$VjfryZCWGh3BQl1OXT85G.bzWBdZvV2oMn7zOwGNlANNbQLYGrdZS'),
    (3, 'sales03', '$2a$10$sez68/hxI0AMKmkpfcYQr.mJ1vOA0hj1XkczzpQhz3jAgLYpTMKWO'),
    (4, 'sales04', '$2a$10$ZsbI0RXTqEFASBJr7mk5oeQAv5jK21aMAEV6jhSV0JeohOdkP4eC6'),
    (5, 'sales05', '$2a$10$4i7CTU4T.H7AXvS4yY.ZBeT8aZo18IKZb6frg9ovSRFIn.yqkFdv2');

    INSERT INTO [dbo].[user_accounts]
        ([employee_id], [account], [password], [role_id], [is_active])
    SELECT
        em.[employee_id],
        account_seed.[account],
        account_seed.[password_hash],
        role_row.[role_id],
        1
    FROM #sales_account_seed account_seed
    INNER JOIN #employee_seed employee_seed
        ON employee_seed.[seed_order] = account_seed.[seed_order]
    INNER JOIN #employee_map em
        ON em.[source_salesperson_id] = employee_seed.[source_salesperson_id]
    INNER JOIN [dbo].[roles] role_row
        ON role_row.[role_code] = 'SALES';

    MERGE [dbo].[user_accounts] AS target
    USING (
        SELECT e.[employee_id], v.[account], v.[password_hash], r.[role_id]
        FROM (VALUES
            ('admin@carerp.test', 'admin', '$2a$10$NbHoQiFZBLG/N6G3hcqz/uV0fxvRc/KC1g1YmjXj4XaATXujzwXWq', 'ADMIN'),
            ('accounting@carerp.test', 'accounting', '$2a$10$84/cPFVcrUXVc8NAI7Co/.LDhp9juu2YZ3n73ryLWfGSRf1MUDEB.', 'ACCOUNTING')
        ) v ([employee_email], [account], [password_hash], [role_code])
        INNER JOIN [dbo].[employees] e ON e.[employee_email] = v.[employee_email]
        INNER JOIN [dbo].[roles] r ON r.[role_code] = v.[role_code]
    ) AS source ([employee_id], [account], [password_hash], [role_id])
      ON target.[account] = source.[account]
    WHEN MATCHED THEN UPDATE SET
        target.[employee_id] = source.[employee_id],
        target.[password] = source.[password_hash],
        target.[role_id] = source.[role_id],
        target.[is_active] = 1,
        target.[updated_at] = SYSDATETIME()
    WHEN NOT MATCHED THEN
      INSERT ([employee_id], [account], [password], [role_id], [is_active])
      VALUES (source.[employee_id], source.[account], source.[password_hash], source.[role_id], 1);

    CREATE TABLE #salesperson_map (
        [source_salesperson_id] VARCHAR(6) NOT NULL PRIMARY KEY,
        [salesperson_id] VARCHAR(6) NOT NULL
    );

    INSERT INTO #salesperson_map ([source_salesperson_id], [salesperson_id])
    SELECT es.[source_salesperson_id], s.[salesperson_id]
    FROM #employee_seed es
    INNER JOIN #employee_map em ON em.[source_salesperson_id] = es.[source_salesperson_id]
    INNER JOIN [dbo].[salespersons] s ON s.[employee_id] = em.[employee_id];

    /* ---------- 5. 客戶 ---------- */
    CREATE TABLE #customer_seed (
        [seed_order] INT NOT NULL PRIMARY KEY,
        [source_customer_id] VARCHAR(6) NOT NULL UNIQUE,
        [customer_name] NVARCHAR(50) NOT NULL,
        [customer_phone] VARCHAR(20) NOT NULL,
        [customer_email] NVARCHAR(100) NULL,
        [customer_national_id] VARCHAR(10) NOT NULL,
        [customer_status_code] VARCHAR(50) NOT NULL,
        [source_code] VARCHAR(50) NOT NULL,
        [source_salesperson_id] VARCHAR(6) NULL,
        [customer_preferred_model] NVARCHAR(100) NULL,
        [customer_budget_min] DECIMAL(12,0) NULL,
        [customer_budget_max] DECIMAL(12,0) NULL,
        [customer_note] NVARCHAR(MAX) NULL,
        [customer_created_at] DATETIME2(0) NOT NULL
    );

    INSERT INTO #customer_seed
        ([seed_order], [source_customer_id], [customer_name], [customer_phone], [customer_email], [customer_national_id], [customer_status_code], [source_code], [source_salesperson_id], [customer_preferred_model], [customer_budget_min], [customer_budget_max], [customer_note], [customer_created_at])
    VALUES
    (1, 'C001', N'林冠宇', '0911-111-111', N'guanyu.lin@example.com', 'D000000001', 'active', 'officialWebsite', 'S001', N'Toyota RAV4', 800000, 1200000, N'', CAST('2026-06-03T09:30:00' AS DATETIME2(0))),
    (2, 'C002', N'陳品妤', '0912-222-222', N'pinyu.chen@example.com', 'D000000002', 'active', 'lineOfficial', 'S001', N'Honda HR-V', 700000, 950000, N'', CAST('2026-06-05T11:20:00' AS DATETIME2(0))),
    (3, 'C003', N'王柏翔', '0913-333-333', N'boxiang.wang@example.com', 'D000000003', 'active', 'facebook', 'S001', N'BMW 320i', 1200000, 1500000, N'歷史上有第二次商機。', CAST('2026-02-20T14:10:00' AS DATETIME2(0))),
    (4, 'C004', N'吳采庭', '0914-444-444', N'caiting.wu@example.com', 'D000000004', 'active', 'customerReferral', 'S001', N'Mazda CX-5', 950000, 1300000, N'曾重新分配業務。', CAST('2026-06-01T10:00:00' AS DATETIME2(0))),
    (5, 'C005', N'張家豪', '0915-555-555', N'jiahao.chang@example.com', 'D000000005', 'active', 'googleSearch', 'S001', N'Lexus NX', 1500000, 1800000, N'', CAST('2026-06-06T16:45:00' AS DATETIME2(0))),
    (6, 'C006', N'李宜珊', '0916-666-666', NULL, 'D000000006', 'active', 'walkIn', 'S001', N'Nissan Kicks', 600000, 850000, N'尚未提供 Email。', CAST('2026-06-09T13:40:00' AS DATETIME2(0))),
    (7, 'C007', N'黃建成', '0917-777-777', N'jiancheng.huang@example.com', 'D000000007', 'active', 'instagram', 'S001', N'Tesla Model 3', 1000000, 1400000, N'長時間未追蹤。', CAST('2026-05-10T10:10:00' AS DATETIME2(0))),
    (8, 'C008', N'周雅雯', '0918-888-888', N'yawen.chou@example.com', 'D000000008', 'active', 'event', 'S001', N'Toyota Corolla Cross', 700000, 980000, N'', CAST('2026-06-11T15:30:00' AS DATETIME2(0))),
    (9, 'C009', N'鄭凱文', '0919-999-999', N'kaiwen.zheng@example.com', 'D000000009', 'won', 'officialWebsite', 'S002', N'Toyota Yaris Cross', 650000, 800000, N'已成交客戶。', CAST('2026-04-18T09:50:00' AS DATETIME2(0))),
    (10, 'C010', N'許庭瑜', '0920-101-101', N'tingyu.hsu@example.com', 'D000000010', 'lost', 'lineOfficial', 'S002', N'Ford Kuga', 850000, 1100000, N'已流失客戶。', CAST('2026-04-25T18:20:00' AS DATETIME2(0))),
    (11, 'C011', N'蔡宗翰', '0921-202-202', N'zonghan.tsai@example.com', 'D000000011', 'active', 'googleSearch', 'S002', N'Mercedes-Benz A200', 1100000, 1400000, N'曾由離職業務轉移。', CAST('2026-06-02T12:00:00' AS DATETIME2(0))),
    (12, 'C012', N'郭欣怡', '0922-303-303', N'xinyi.kuo@example.com', 'D000000012', 'active', 'facebook', 'S002', N'Hyundai Tucson', 900000, 1300000, N'', CAST('2026-06-12T17:30:00' AS DATETIME2(0))),
    (13, 'C013', N'楊博鈞', '0923-404-404', N'bojun.yang@example.com', 'D000000013', 'active', 'customerReferral', 'S002', N'Audi A4', 1300000, 1600000, N'', CAST('2026-03-15T08:30:00' AS DATETIME2(0))),
    (14, 'C014', N'林詩涵', '0924-505-505', N'shihan.lin@example.com', 'D000000014', 'active', 'officialWebsite', 'S002', N'Suzuki Vitara', 750000, 900000, N'尚未分配。', CAST('2026-06-25T11:10:00' AS DATETIME2(0))),
    (15, 'C015', N'陳柏宇', '0925-606-606', NULL, 'D000000015', 'dormant', 'googleSearch', 'S002', N'Mitsubishi Colt Plus', 500000, 700000, N'尚無活動紀錄。', CAST('2026-01-08T14:00:00' AS DATETIME2(0))),
    (16, 'C016', N'吳美玲', '0926-707-707', N'meiling.wu@example.com', 'D000000016', 'inactive', 'event', 'S003', N'Subaru Forester', 1000000, 1250000, N'目前無有效分配。', CAST('2025-11-21T10:25:00' AS DATETIME2(0))),
    (17, 'C017', N'劉俊傑', '0917-887-661', N'劉俊傑@example.com', 'D000000017', 'active', 'customerReferral', 'S003', N'Honda CR-V', 770000, 1155000, N'', CAST('2026-06-18T17:59:00' AS DATETIME2(0))),
    (18, 'C018', N'吳思涵', '0918-998-994', N'吳思涵@example.com', 'D000000018', 'active', 'googleSearch', 'S003', N'Mazda CX-5', 780000, 1170000, N'', CAST('2026-06-19T18:06:00' AS DATETIME2(0))),
    (19, 'C019', N'徐子軒', '0919-109-327', N'徐子軒@example.com', 'D000000019', 'active', 'walkIn', 'S003', N'BMW 320i', 790000, 1185000, N'', CAST('2026-06-20T19:13:00' AS DATETIME2(0))),
    (20, 'C020', N'蘇郁涵', '0910-220-660', N'蘇郁涵@example.com', 'D000000020', 'active', 'instagram', 'S003', N'Lexus RX', 800000, 1200000, N'', CAST('2026-06-21T10:20:00' AS DATETIME2(0))),
    (21, 'C021', N'丁健祐', '0911-331-993', N'丁健祐@example.com', 'D000000021', 'active', 'officialWebsite', 'S003', N'Tesla Model 3', 810000, 1215000, N'', CAST('2026-06-22T11:27:00' AS DATETIME2(0))),
    (22, 'C022', N'葉祐銘', '0912-442-326', N'葉祐銘@example.com', 'D000000022', 'active', 'lineOfficial', 'S003', N'Nissan Altima', 820000, 1230000, N'', CAST('2026-06-23T12:34:00' AS DATETIME2(0))),
    (23, 'C023', N'鄭雨欣', '0913-553-659', N'鄭雨欣@example.com', 'D000000023', 'active', 'facebook', 'S004', N'Hyundai Ioniq', 830000, 1245000, N'', CAST('2026-06-24T13:41:00' AS DATETIME2(0))),
    (24, 'C024', N'何昀庭', '0914-664-992', N'何昀庭@example.com', 'D000000024', 'active', 'customerReferral', 'S004', N'Toyota RAV4', 840000, 1260000, N'', CAST('2026-06-25T14:48:00' AS DATETIME2(0))),
    (25, 'C025', N'簡韻君', '0915-775-325', N'簡韻君@example.com', 'D000000025', 'active', 'googleSearch', 'S004', N'Honda CR-V', 850000, 1275000, N'', CAST('2026-06-26T15:55:00' AS DATETIME2(0))),
    (26, 'C026', N'馬宜庭', '0916-886-658', N'馬宜庭@example.com', 'D000000026', 'active', 'walkIn', 'S004', N'Mazda CX-5', 860000, 1290000, N'', CAST('2026-06-27T16:02:00' AS DATETIME2(0))),
    (27, 'C027', N'邱郁恩', '0917-997-991', N'邱郁恩@example.com', 'D000000027', 'active', 'instagram', 'S004', N'BMW 320i', 870000, 1305000, N'', CAST('2026-06-28T17:09:00' AS DATETIME2(0))),
    (28, 'C028', N'顏傅康', '0918-108-324', N'顏傅康@example.com', 'D000000028', 'active', 'officialWebsite', 'S004', N'Lexus RX', 880000, 1320000, N'', CAST('2026-06-01T18:16:00' AS DATETIME2(0))),
    (29, 'C029', N'馮培翔', '0919-219-657', N'馮培翔@example.com', 'D000000029', 'active', 'lineOfficial', 'S004', N'Tesla Model 3', 890000, 1335000, N'', CAST('2026-06-02T19:23:00' AS DATETIME2(0))),
    (30, 'C030', N'賈政宸', '0910-330-990', N'賈政宸@example.com', 'D000000030', 'active', 'facebook', 'S005', N'Nissan Altima', 900000, 1350000, N'', CAST('2026-06-03T10:30:00' AS DATETIME2(0))),
    (31, 'C031', N'樂昊恩', '0911-441-323', N'樂昊恩@example.com', 'D000000031', 'active', 'customerReferral', 'S005', N'Hyundai Ioniq', 910000, 1365000, N'', CAST('2026-06-04T11:37:00' AS DATETIME2(0))),
    (32, 'C032', N'聞昊軒', '0912-552-656', N'聞昊軒@example.com', 'D000000032', 'active', 'googleSearch', 'S005', N'Toyota RAV4', 920000, 1380000, N'', CAST('2026-06-05T12:44:00' AS DATETIME2(0))),
    (33, 'C033', N'卓家緯', '0913-663-989', N'卓家緯@example.com', 'D000000033', 'active', 'walkIn', 'S005', N'Honda CR-V', 930000, 1395000, N'', CAST('2026-06-06T13:51:00' AS DATETIME2(0))),
    (34, 'C034', N'段旺恩', '0914-774-322', N'段旺恩@example.com', 'D000000034', 'active', 'instagram', 'S005', N'Mazda CX-5', 940000, 1410000, N'', CAST('2026-06-07T14:58:00' AS DATETIME2(0))),
    (35, 'C035', N'羅晨紘', '0915-885-655', N'羅晨紘@example.com', 'D000000035', 'active', 'officialWebsite', 'S005', N'BMW 320i', 950000, 1425000, N'', CAST('2026-06-08T15:05:00' AS DATETIME2(0))),
    (36, 'C036', N'邱梓謙', '0916-996-988', N'邱梓謙@example.com', 'D000000036', 'active', 'lineOfficial', 'S005', N'Lexus RX', 960000, 1440000, N'', CAST('2026-06-09T16:12:00' AS DATETIME2(0))),
    (37, 'C037', N'林冠宇', '0917-107-321', N'guanyu.lin.2@example.com', 'D000000037', 'active', 'facebook', NULL, N'Tesla Model 3', 970000, 1455000, N'訂單一鍵帶入測試用同名客戶。', CAST('2026-06-10T17:19:00' AS DATETIME2(0))),
    (38, 'C038', N'陳品妤', '0918-218-654', N'pinyu.chen.2@example.com', 'D000000038', 'active', 'customerReferral', NULL, N'Nissan Altima', 980000, 1470000, N'訂單一鍵帶入測試用同名客戶。', CAST('2026-06-11T18:26:00' AS DATETIME2(0))),
    (39, 'C039', N'王柏翔', '0919-329-987', N'boxiang.wang.2@example.com', 'D000000039', 'active', 'googleSearch', NULL, N'Hyundai Ioniq', 990000, 1485000, N'訂單一鍵帶入測試用同名客戶。', CAST('2026-06-12T19:33:00' AS DATETIME2(0))),
    (40, 'C040', N'鄒汝昇', '0910-440-320', NULL, 'D000000040', 'active', 'walkIn', NULL, N'Toyota RAV4', 1000000, 1500000, N'', CAST('2026-06-13T10:40:00' AS DATETIME2(0))),
    (41, 'C041', N'成振瑋', '0911-551-653', NULL, 'D000000041', 'active', 'instagram', NULL, N'Honda CR-V', 1010000, 1515000, N'', CAST('2026-06-14T11:47:00' AS DATETIME2(0))),
    (42, 'C042', N'古宇庭', '0912-662-986', NULL, 'D000000042', 'active', 'officialWebsite', NULL, N'Mazda CX-5', 1020000, 1530000, N'', CAST('2026-06-15T12:54:00' AS DATETIME2(0))),
    (43, 'C043', N'楊欣昂', '0913-773-319', NULL, 'D000000043', 'active', 'lineOfficial', NULL, N'BMW 320i', 1030000, 1545000, N'', CAST('2026-06-16T13:01:00' AS DATETIME2(0))),
    (44, 'C044', N'邱柏翔', '0914-884-652', NULL, 'D000000044', 'active', 'facebook', NULL, N'Lexus RX', 1040000, 1560000, N'', CAST('2026-06-17T14:08:00' AS DATETIME2(0))),
    (45, 'C045', N'陳昀昀', '0915-995-985', NULL, 'D000000045', 'active', 'customerReferral', NULL, N'Tesla Model 3', 1050000, 1575000, N'', CAST('2026-06-18T15:15:00' AS DATETIME2(0))),
    (46, 'C046', N'馬子恆', '0916-106-318', NULL, 'D000000046', 'active', 'googleSearch', NULL, N'Nissan Altima', 1060000, 1590000, N'', CAST('2026-06-19T16:22:00' AS DATETIME2(0))),
    (47, 'C047', N'劉奕均', '0917-217-651', NULL, 'D000000047', 'active', 'walkIn', NULL, N'Hyundai Ioniq', 1070000, 1605000, N'', CAST('2026-06-20T17:29:00' AS DATETIME2(0))),
    (48, 'C048', N'楊昀昀', '0918-328-984', NULL, 'D000000048', 'active', 'instagram', NULL, N'Toyota RAV4', 1080000, 1620000, N'', CAST('2026-06-21T18:36:00' AS DATETIME2(0))),
    (49, 'C049', N'黃聖軒', '0919-439-317', NULL, 'D000000049', 'active', 'officialWebsite', NULL, N'Honda CR-V', 1090000, 1635000, N'', CAST('2026-06-22T19:43:00' AS DATETIME2(0))),
    (50, 'C050', N'何昀恩', '0910-550-650', NULL, 'D000000050', 'active', 'lineOfficial', NULL, N'Mazda CX-5', 1100000, 1650000, N'', CAST('2026-06-23T10:50:00' AS DATETIME2(0))),
    (51, 'C051', N'王柏軒', '0911-661-983', NULL, 'D000000051', 'active', 'facebook', NULL, N'BMW 320i', 1110000, 1665000, N'', CAST('2026-06-24T11:57:00' AS DATETIME2(0))),
    (52, 'C052', N'簡昀庭', '0912-772-316', NULL, 'D000000052', 'active', 'customerReferral', NULL, N'Lexus RX', 1120000, 1680000, N'', CAST('2026-06-25T12:04:00' AS DATETIME2(0))),
    (53, 'C053', N'馬昀昀', '0913-883-649', NULL, 'D000000053', 'active', 'googleSearch', NULL, N'Tesla Model 3', 1130000, 1695000, N'', CAST('2026-06-26T13:11:00' AS DATETIME2(0))),
    (54, 'C054', N'吳郁昀', '0914-994-982', NULL, 'D000000054', 'active', 'walkIn', NULL, N'Nissan Altima', 1140000, 1710000, N'', CAST('2026-06-27T14:18:00' AS DATETIME2(0))),
    (55, 'C055', N'徐昀庭', '0915-105-315', NULL, 'D000000055', 'active', 'instagram', NULL, N'Hyundai Ioniq', 1150000, 1725000, N'', CAST('2026-06-28T15:25:00' AS DATETIME2(0))),
    (56, 'C056', N'葉昀昀', '0916-216-648', NULL, 'D000000056', 'active', 'officialWebsite', NULL, N'Toyota RAV4', 1160000, 1740000, N'', CAST('2026-06-01T16:32:00' AS DATETIME2(0)));

    INSERT INTO [dbo].[customers]
            ([customer_name], [customer_phone], [customer_email], [customer_national_id], [customer_type],
             [customer_status_id], [source_id], [assigned_salesperson_id], [customer_preferred_model],
             [customer_budget_min], [customer_budget_max], [customer_preferred_year_from],
             [customer_preferred_year_to], [customer_preferred_color], [customer_payment_method],
             [customer_loan_assistance_required], [customer_trade_in_required], [customer_note],
             [customer_created_at], [updated_at], [customer_deleted_at], [customer_is_deleted])
        SELECT TOP (2147483647)
            CONVERT(VARCHAR(50), cs.[customer_name]), cs.[customer_phone], CONVERT(VARCHAR(100), cs.[customer_email]),
            cs.[customer_national_id], N'個人客戶', cst.[customer_status_id], src.[source_id], spm.[salesperson_id],
            cs.[customer_preferred_model], cs.[customer_budget_min], cs.[customer_budget_max],
            NULL, NULL, NULL, NULL, 0, 0, cs.[customer_note], cs.[customer_created_at],
            cs.[customer_created_at], NULL, 0
        FROM #customer_seed cs
        INNER JOIN [dbo].[customer_statuses] cst
            ON LOWER(cst.[status_name]) = LOWER(cs.[customer_status_code])
        INNER JOIN [dbo].[customer_sources] src
            ON LOWER(src.[source_name]) = LOWER(cs.[source_code])
        LEFT JOIN #salesperson_map spm
            ON spm.[source_salesperson_id] = cs.[source_salesperson_id]
        ORDER BY cs.[seed_order];


    CREATE TABLE #customer_map (
        [source_customer_id] VARCHAR(6) NOT NULL PRIMARY KEY,
        [customer_id] VARCHAR(6) NOT NULL
    );

    INSERT INTO #customer_map ([source_customer_id], [customer_id])
    SELECT cs.[source_customer_id], c.[customer_id]
    FROM #customer_seed cs
    INNER JOIN [dbo].[customers] c ON c.[customer_phone] = cs.[customer_phone];

    /* ---------- 6. 客戶分配 ---------- */
    CREATE TABLE #assignment_seed (
        [seed_order] INT NOT NULL PRIMARY KEY,
        [source_assignment_id] VARCHAR(6) NOT NULL,
        [source_customer_id] VARCHAR(6) NOT NULL,
        [source_salesperson_id] VARCHAR(6) NOT NULL,
        [assignment_source_code] VARCHAR(30) NOT NULL,
        [assigned_at] DATETIME2(0) NOT NULL,
        [unassigned_at] DATETIME2(0) NULL,
        [is_current] BIT NOT NULL,
        [note] NVARCHAR(500) NULL
    );

    INSERT INTO #assignment_seed
        ([seed_order], [source_assignment_id], [source_customer_id], [source_salesperson_id], [assignment_source_code], [assigned_at], [unassigned_at], [is_current], [note])
    VALUES
    (1, 'A001', 'C001', 'S001', 'systemMigration', CAST('2026-05-08T10:00:00' AS DATETIME2(0)), NULL, 1, N''),
    (2, 'A002', 'C002', 'S001', 'systemMigration', CAST('2026-05-15T10:00:00' AS DATETIME2(0)), NULL, 1, N''),
    (3, 'A003', 'C003', 'S001', 'systemMigration', CAST('2026-05-22T10:00:00' AS DATETIME2(0)), NULL, 1, N''),
    (4, 'A004', 'C004', 'S001', 'systemMigration', CAST('2026-05-01T10:00:00' AS DATETIME2(0)), NULL, 1, N''),
    (5, 'A005', 'C005', 'S001', 'systemMigration', CAST('2026-05-08T10:00:00' AS DATETIME2(0)), NULL, 1, N''),
    (6, 'A006', 'C006', 'S001', 'systemMigration', CAST('2026-05-15T10:00:00' AS DATETIME2(0)), NULL, 1, N''),
    (7, 'A007', 'C007', 'S001', 'systemMigration', CAST('2026-05-22T10:00:00' AS DATETIME2(0)), NULL, 1, N''),
    (8, 'A008', 'C008', 'S001', 'systemMigration', CAST('2026-05-01T10:00:00' AS DATETIME2(0)), NULL, 1, N''),
    (9, 'A009', 'C009', 'S002', 'systemMigration', CAST('2026-05-08T10:00:00' AS DATETIME2(0)), NULL, 1, N''),
    (10, 'A010', 'C010', 'S002', 'systemMigration', CAST('2026-05-15T10:00:00' AS DATETIME2(0)), NULL, 1, N''),
    (11, 'A011', 'C011', 'S002', 'systemMigration', CAST('2026-05-22T10:00:00' AS DATETIME2(0)), NULL, 1, N''),
    (12, 'A012', 'C012', 'S002', 'systemMigration', CAST('2026-05-01T10:00:00' AS DATETIME2(0)), NULL, 1, N''),
    (13, 'A013', 'C013', 'S002', 'systemMigration', CAST('2026-05-08T10:00:00' AS DATETIME2(0)), NULL, 1, N''),
    (14, 'A014', 'C014', 'S002', 'systemMigration', CAST('2026-05-15T10:00:00' AS DATETIME2(0)), NULL, 1, N''),
    (15, 'A015', 'C015', 'S002', 'systemMigration', CAST('2026-05-22T10:00:00' AS DATETIME2(0)), NULL, 1, N''),
    (16, 'A016', 'C016', 'S003', 'systemMigration', CAST('2026-05-01T10:00:00' AS DATETIME2(0)), NULL, 1, N''),
    (17, 'A017', 'C017', 'S003', 'systemMigration', CAST('2026-05-08T10:00:00' AS DATETIME2(0)), NULL, 1, N''),
    (18, 'A018', 'C018', 'S003', 'systemMigration', CAST('2026-05-15T10:00:00' AS DATETIME2(0)), NULL, 1, N''),
    (19, 'A019', 'C019', 'S003', 'systemMigration', CAST('2026-05-22T10:00:00' AS DATETIME2(0)), NULL, 1, N''),
    (20, 'A020', 'C020', 'S003', 'systemMigration', CAST('2026-05-01T10:00:00' AS DATETIME2(0)), NULL, 1, N''),
    (21, 'A021', 'C021', 'S003', 'systemMigration', CAST('2026-05-08T10:00:00' AS DATETIME2(0)), NULL, 1, N''),
    (22, 'A022', 'C022', 'S003', 'systemMigration', CAST('2026-05-15T10:00:00' AS DATETIME2(0)), NULL, 1, N''),
    (23, 'A023', 'C023', 'S004', 'systemMigration', CAST('2026-05-22T10:00:00' AS DATETIME2(0)), NULL, 1, N''),
    (24, 'A024', 'C024', 'S004', 'systemMigration', CAST('2026-05-01T10:00:00' AS DATETIME2(0)), NULL, 1, N''),
    (25, 'A025', 'C025', 'S004', 'systemMigration', CAST('2026-05-08T10:00:00' AS DATETIME2(0)), NULL, 1, N''),
    (26, 'A026', 'C026', 'S004', 'systemMigration', CAST('2026-05-15T10:00:00' AS DATETIME2(0)), NULL, 1, N''),
    (27, 'A027', 'C027', 'S004', 'systemMigration', CAST('2026-05-22T10:00:00' AS DATETIME2(0)), NULL, 1, N''),
    (28, 'A028', 'C028', 'S004', 'systemMigration', CAST('2026-05-01T10:00:00' AS DATETIME2(0)), NULL, 1, N''),
    (29, 'A029', 'C029', 'S004', 'systemMigration', CAST('2026-05-08T10:00:00' AS DATETIME2(0)), NULL, 1, N''),
    (30, 'A030', 'C030', 'S005', 'systemMigration', CAST('2026-05-15T10:00:00' AS DATETIME2(0)), NULL, 1, N''),
    (31, 'A031', 'C031', 'S005', 'systemMigration', CAST('2026-05-22T10:00:00' AS DATETIME2(0)), NULL, 1, N''),
    (32, 'A032', 'C032', 'S005', 'systemMigration', CAST('2026-05-01T10:00:00' AS DATETIME2(0)), NULL, 1, N''),
    (33, 'A033', 'C033', 'S005', 'systemMigration', CAST('2026-05-08T10:00:00' AS DATETIME2(0)), NULL, 1, N''),
    (34, 'A034', 'C034', 'S005', 'systemMigration', CAST('2026-05-15T10:00:00' AS DATETIME2(0)), NULL, 1, N''),
    (35, 'A035', 'C035', 'S005', 'systemMigration', CAST('2026-05-22T10:00:00' AS DATETIME2(0)), NULL, 1, N''),
    (36, 'A036', 'C036', 'S005', 'systemMigration', CAST('2026-05-01T10:00:00' AS DATETIME2(0)), NULL, 1, N'');

    INSERT INTO [dbo].[customer_assignments]
            ([customer_id], [salesperson_id], [assignment_source_code], [assigned_at], [unassigned_at], [is_current], [note], [created_at])
        SELECT TOP (2147483647) cm.[customer_id], sm.[salesperson_id], a.[assignment_source_code], a.[assigned_at],
               a.[unassigned_at], a.[is_current], a.[note], a.[assigned_at]
        FROM #assignment_seed a
        INNER JOIN #customer_map cm ON cm.[source_customer_id] = a.[source_customer_id]
        INNER JOIN #salesperson_map sm ON sm.[source_salesperson_id] = a.[source_salesperson_id]
        ORDER BY a.[seed_order];

    /* ---------- 7. 銷售商機 ---------- */
    CREATE TABLE #opportunity_seed (
        [seed_order] INT NOT NULL PRIMARY KEY,
        [source_opportunity_id] VARCHAR(6) NOT NULL UNIQUE,
        [source_customer_id] VARCHAR(6) NOT NULL,
        [source_salesperson_id] VARCHAR(6) NOT NULL,
        [stage_code] VARCHAR(40) NOT NULL,
        [status_code] VARCHAR(20) NOT NULL,
        [expected_amount] DECIMAL(12,0) NULL,
        [quoted_amount] DECIMAL(12,0) NULL,
        [probability] DECIMAL(5,2) NOT NULL,
        [expected_close_date] DATE NULL,
        [completed_at] DATETIME2(0) NULL,
        [lost_at] DATETIME2(0) NULL,
        [lost_stage_code] VARCHAR(40) NULL,
        [closed_at] DATETIME2(0) NULL,
        [lost_reason_code] VARCHAR(30) NULL,
        [note] NVARCHAR(500) NULL,
        [created_at] DATETIME2(0) NOT NULL
    );

    INSERT INTO #opportunity_seed
        ([seed_order], [source_opportunity_id], [source_customer_id], [source_salesperson_id], [stage_code], [status_code], [expected_amount], [quoted_amount], [probability], [expected_close_date], [completed_at], [lost_at], [lost_stage_code], [closed_at], [lost_reason_code], [note], [created_at])
    VALUES
    (1, 'OPP001', 'C001', 'S001', 'assignedCustomer', 'open', 900000, 850000, 30, CAST('2026-07-31' AS DATE), NULL, NULL, NULL, NULL, NULL, N'', CAST('2026-06-01T09:00:00' AS DATETIME2(0))),
    (2, 'OPP002', 'C002', 'S001', 'assignedCustomer', 'open', 950000, 895000, 35, CAST('2026-07-31' AS DATE), NULL, NULL, NULL, NULL, NULL, N'', CAST('2026-06-02T09:00:00' AS DATETIME2(0))),
    (3, 'OPP003', 'C003', 'S001', 'requirementConfirmed', 'open', 1000000, 940000, 40, CAST('2026-07-31' AS DATE), NULL, NULL, NULL, NULL, NULL, N'', CAST('2026-06-03T09:00:00' AS DATETIME2(0))),
    (4, 'OPP004', 'C004', 'S001', 'requirementConfirmed', 'open', 1050000, 985000, 45, CAST('2026-07-31' AS DATE), NULL, NULL, NULL, NULL, NULL, N'', CAST('2026-06-04T09:00:00' AS DATETIME2(0))),
    (5, 'OPP005', 'C005', 'S001', 'storeExperienceCompleted', 'open', 1100000, 1030000, 50, CAST('2026-07-31' AS DATE), NULL, NULL, NULL, NULL, NULL, N'', CAST('2026-06-05T09:00:00' AS DATETIME2(0))),
    (6, 'OPP006', 'C006', 'S001', 'storeExperienceCompleted', 'lost', 1150000, 1075000, 55, CAST('2026-07-31' AS DATE), NULL, CAST('2026-06-22T11:00:00' AS DATETIME2(0)), 'storeExperienceCompleted', CAST('2026-06-22T11:00:00' AS DATETIME2(0)), 'timeline', N'', CAST('2026-06-06T09:00:00' AS DATETIME2(0))),
    (7, 'OPP007', 'C007', 'S001', 'quotationSent', 'lost', 1200000, 1120000, 60, CAST('2026-07-31' AS DATE), NULL, CAST('2026-06-20T10:00:00' AS DATETIME2(0)), 'quotationSent', CAST('2026-06-20T10:00:00' AS DATETIME2(0)), 'budget', N'', CAST('2026-06-07T09:00:00' AS DATETIME2(0))),
    (8, 'OPP008', 'C008', 'S001', 'quotationSent', 'open', 1250000, 1165000, 65, CAST('2026-07-31' AS DATE), NULL, NULL, NULL, NULL, NULL, N'', CAST('2026-06-08T09:00:00' AS DATETIME2(0))),
    (9, 'OPP009', 'C009', 'S002', 'quotationSent', 'open', 1300000, 1210000, 70, CAST('2026-07-31' AS DATE), NULL, NULL, NULL, NULL, NULL, N'', CAST('2026-06-09T09:00:00' AS DATETIME2(0))),
    (10, 'OPP010', 'C010', 'S002', 'contractSigned', 'open', 1350000, 1255000, 75, CAST('2026-07-31' AS DATE), NULL, NULL, NULL, NULL, NULL, N'', CAST('2026-06-10T09:00:00' AS DATETIME2(0))),
    (11, 'OPP011', 'C011', 'S002', 'contractSigned', 'open', 900000, 1300000, 80, CAST('2026-07-31' AS DATE), NULL, NULL, NULL, NULL, NULL, N'', CAST('2026-06-11T09:00:00' AS DATETIME2(0))),
    (12, 'OPP012', 'C012', 'S002', 'dealCompleted', 'won', 950000, 1345000, 85, CAST('2026-07-31' AS DATE), CAST('2026-06-25T14:30:00' AS DATETIME2(0)), NULL, NULL, CAST('2026-06-25T14:30:00' AS DATETIME2(0)), NULL, N'', CAST('2026-06-12T09:00:00' AS DATETIME2(0))),
    (13, 'OPP013', 'C013', 'S002', 'assignedCustomer', 'open', 900000, 850000, 30, CAST('2026-07-31' AS DATE), NULL, NULL, NULL, NULL, NULL, N'', CAST('2026-06-01T09:00:00' AS DATETIME2(0))),
    (14, 'OPP014', 'C014', 'S002', 'assignedCustomer', 'open', 950000, 895000, 35, CAST('2026-07-31' AS DATE), NULL, NULL, NULL, NULL, NULL, N'', CAST('2026-06-02T09:00:00' AS DATETIME2(0))),
    (15, 'OPP015', 'C015', 'S002', 'assignedCustomer', 'open', 1000000, 940000, 40, CAST('2026-07-31' AS DATE), NULL, NULL, NULL, NULL, NULL, N'', CAST('2026-06-03T09:00:00' AS DATETIME2(0))),
    (16, 'OPP016', 'C016', 'S003', 'requirementConfirmed', 'lost', 1050000, 985000, 45, CAST('2026-07-31' AS DATE), NULL, CAST('2026-06-18T13:00:00' AS DATETIME2(0)), 'requirementConfirmed', CAST('2026-06-18T13:00:00' AS DATETIME2(0)), 'competing', N'', CAST('2026-06-04T09:00:00' AS DATETIME2(0))),
    (17, 'OPP017', 'C017', 'S003', 'requirementConfirmed', 'open', 1100000, 1030000, 50, CAST('2026-07-31' AS DATE), NULL, NULL, NULL, NULL, NULL, N'', CAST('2026-06-05T09:00:00' AS DATETIME2(0))),
    (18, 'OPP018', 'C018', 'S003', 'storeExperienceCompleted', 'open', 1150000, 1075000, 55, CAST('2026-07-31' AS DATE), NULL, NULL, NULL, NULL, NULL, N'', CAST('2026-06-06T09:00:00' AS DATETIME2(0))),
    (19, 'OPP019', 'C019', 'S003', 'storeExperienceCompleted', 'open', 1200000, 1120000, 60, CAST('2026-07-31' AS DATE), NULL, NULL, NULL, NULL, NULL, N'', CAST('2026-06-07T09:00:00' AS DATETIME2(0))),
    (20, 'OPP020', 'C020', 'S003', 'quotationSent', 'open', 1250000, 1165000, 65, CAST('2026-07-31' AS DATE), NULL, NULL, NULL, NULL, NULL, N'', CAST('2026-06-08T09:00:00' AS DATETIME2(0))),
    (21, 'OPP021', 'C021', 'S003', 'quotationSent', 'lost', 1300000, 1210000, 70, CAST('2026-07-31' AS DATE), NULL, CAST('2026-06-19T09:00:00' AS DATETIME2(0)), 'quotationSent', CAST('2026-06-19T09:00:00' AS DATETIME2(0)), 'interest', N'', CAST('2026-06-09T09:00:00' AS DATETIME2(0))),
    (22, 'OPP022', 'C022', 'S003', 'quotationSent', 'open', 1350000, 1255000, 75, CAST('2026-07-31' AS DATE), NULL, NULL, NULL, NULL, NULL, N'', CAST('2026-06-10T09:00:00' AS DATETIME2(0))),
    (23, 'OPP023', 'C023', 'S004', 'contractSigned', 'open', 900000, 1300000, 80, CAST('2026-07-31' AS DATE), NULL, NULL, NULL, NULL, NULL, N'', CAST('2026-06-11T09:00:00' AS DATETIME2(0))),
    (24, 'OPP024', 'C024', 'S004', 'contractSigned', 'open', 950000, 1345000, 85, CAST('2026-07-31' AS DATE), NULL, NULL, NULL, NULL, NULL, N'', CAST('2026-06-12T09:00:00' AS DATETIME2(0))),
    (25, 'OPP025', 'C025', 'S004', 'assignedCustomer', 'open', 900000, 850000, 30, CAST('2026-07-31' AS DATE), NULL, NULL, NULL, NULL, NULL, N'', CAST('2026-06-01T09:00:00' AS DATETIME2(0))),
    (26, 'OPP026', 'C026', 'S004', 'requirementConfirmed', 'open', 950000, 895000, 35, CAST('2026-07-31' AS DATE), NULL, NULL, NULL, NULL, NULL, N'', CAST('2026-06-02T09:00:00' AS DATETIME2(0))),
    (27, 'OPP027', 'C027', 'S004', 'requirementConfirmed', 'open', 1000000, 940000, 40, CAST('2026-07-31' AS DATE), NULL, NULL, NULL, NULL, NULL, N'', CAST('2026-06-03T09:00:00' AS DATETIME2(0))),
    (28, 'OPP028', 'C028', 'S004', 'storeExperienceCompleted', 'open', 1050000, 985000, 45, CAST('2026-07-31' AS DATE), NULL, NULL, NULL, NULL, NULL, N'', CAST('2026-06-04T09:00:00' AS DATETIME2(0))),
    (29, 'OPP029', 'C029', 'S004', 'storeExperienceCompleted', 'open', 1100000, 1030000, 50, CAST('2026-07-31' AS DATE), NULL, NULL, NULL, NULL, NULL, N'', CAST('2026-06-05T09:00:00' AS DATETIME2(0))),
    (30, 'OPP030', 'C030', 'S005', 'quotationSent', 'lost', 1150000, 1075000, 55, CAST('2026-07-31' AS DATE), NULL, CAST('2026-06-21T10:00:00' AS DATETIME2(0)), 'quotationSent', CAST('2026-06-21T10:00:00' AS DATETIME2(0)), 'budget', N'', CAST('2026-06-06T09:00:00' AS DATETIME2(0))),
    (31, 'OPP031', 'C031', 'S005', 'quotationSent', 'lost', 1200000, 1120000, 60, CAST('2026-07-31' AS DATE), NULL, CAST('2026-06-21T10:00:00' AS DATETIME2(0)), 'quotationSent', CAST('2026-06-21T10:00:00' AS DATETIME2(0)), 'budget', N'', CAST('2026-06-07T09:00:00' AS DATETIME2(0))),
    (32, 'OPP032', 'C032', 'S005', 'quotationSent', 'open', 1250000, 1165000, 65, CAST('2026-07-31' AS DATE), NULL, NULL, NULL, NULL, NULL, N'', CAST('2026-06-08T09:00:00' AS DATETIME2(0))),
    (33, 'OPP033', 'C033', 'S005', 'contractSigned', 'open', 1300000, 1210000, 70, CAST('2026-07-31' AS DATE), NULL, NULL, NULL, NULL, NULL, N'', CAST('2026-06-09T09:00:00' AS DATETIME2(0))),
    (34, 'OPP034', 'C034', 'S005', 'contractSigned', 'open', 1350000, 1255000, 75, CAST('2026-07-31' AS DATE), NULL, NULL, NULL, NULL, NULL, N'', CAST('2026-06-10T09:00:00' AS DATETIME2(0))),
    (35, 'OPP035', 'C035', 'S005', 'dealCompleted', 'won', 900000, 1300000, 80, CAST('2026-07-31' AS DATE), CAST('2026-06-25T14:30:00' AS DATETIME2(0)), NULL, NULL, CAST('2026-06-25T14:30:00' AS DATETIME2(0)), NULL, N'', CAST('2026-06-11T09:00:00' AS DATETIME2(0))),
    (36, 'OPP036', 'C036', 'S005', 'dealCompleted', 'won', 950000, 1345000, 85, CAST('2026-07-31' AS DATE), CAST('2026-06-25T14:30:00' AS DATETIME2(0)), NULL, NULL, CAST('2026-06-25T14:30:00' AS DATETIME2(0)), NULL, N'', CAST('2026-06-12T09:00:00' AS DATETIME2(0)));

    INSERT INTO [dbo].[sales_opportunities]
            ([customer_id], [salesperson_id], [stage_code], [status_code], [expected_amount], [quoted_amount],
             [probability], [expected_close_date], [completed_at], [lost_at], [lost_stage_code],
             [closed_at], [lost_reason_code], [note], [created_at], [updated_at])
        SELECT TOP (2147483647) cm.[customer_id], sm.[salesperson_id], o.[stage_code], o.[status_code], o.[expected_amount],
               o.[quoted_amount], o.[probability], o.[expected_close_date], o.[completed_at], o.[lost_at],
               o.[lost_stage_code], o.[closed_at], o.[lost_reason_code], o.[note], o.[created_at],
               COALESCE(o.[closed_at], o.[completed_at], o.[lost_at], o.[created_at])
        FROM #opportunity_seed o
        INNER JOIN #customer_map cm ON cm.[source_customer_id] = o.[source_customer_id]
        INNER JOIN #salesperson_map sm ON sm.[source_salesperson_id] = o.[source_salesperson_id]
        ORDER BY o.[seed_order];


    CREATE TABLE #opportunity_map (
        [source_opportunity_id] VARCHAR(6) NOT NULL PRIMARY KEY,
        [opportunity_id] VARCHAR(6) NOT NULL
    );

    INSERT INTO #opportunity_map ([source_opportunity_id], [opportunity_id])
    SELECT os.[source_opportunity_id], o.[opportunity_id]
    FROM #opportunity_seed os
    INNER JOIN #customer_map cm ON cm.[source_customer_id] = os.[source_customer_id]
    INNER JOIN [dbo].[sales_opportunities] o ON o.[customer_id] = cm.[customer_id];

    /* ---------- 8. 銷售活動 ---------- */
    CREATE TABLE #activity_seed (
        [seed_order] INT NOT NULL PRIMARY KEY,
        [source_activity_id] VARCHAR(10) NOT NULL,
        [source_customer_id] VARCHAR(6) NOT NULL,
        [source_salesperson_id] VARCHAR(6) NOT NULL,
        [source_opportunity_id] VARCHAR(6) NULL,
        [activity_type_code] VARCHAR(30) NOT NULL,
        [activity_at] DATETIME2(0) NOT NULL,
        [summary] NVARCHAR(500) NOT NULL,
        [result] NVARCHAR(200) NULL,
        [note] NVARCHAR(500) NULL
    );

    INSERT INTO #activity_seed
        ([seed_order], [source_activity_id], [source_customer_id], [source_salesperson_id], [source_opportunity_id], [activity_type_code], [activity_at], [summary], [result], [note])
    VALUES
    (1, 'ACT0001', 'C001', 'S001', 'OPP001', 'phoneCall', CAST('2026-06-02T09:00:00' AS DATETIME2(0)), N'待跟進', N'待跟進', N''),
    (2, 'ACT0002', 'C002', 'S001', 'OPP002', 'phoneCall', CAST('2026-06-03T09:00:00' AS DATETIME2(0)), N'待跟進', N'待跟進', N''),
    (3, 'ACT0003', 'C003', 'S001', 'OPP003', 'message', CAST('2026-06-04T09:00:00' AS DATETIME2(0)), N'車型討論', N'待跟進', N''),
    (4, 'ACT0004', 'C003', 'S001', 'OPP003', 'message', CAST('2026-06-04T11:00:00' AS DATETIME2(0)), N'車型討論', N'待跟進', N''),
    (5, 'ACT0005', 'C004', 'S001', 'OPP004', 'message', CAST('2026-06-05T09:00:00' AS DATETIME2(0)), N'需求確認', N'待跟進', N''),
    (6, 'ACT0006', 'C005', 'S001', 'OPP005', 'vehicleViewing', CAST('2026-06-06T09:00:00' AS DATETIME2(0)), N'試乘測試', N'待跟進', N''),
    (7, 'ACT0007', 'C005', 'S001', 'OPP005', 'vehicleViewing', CAST('2026-06-06T11:00:00' AS DATETIME2(0)), N'試乘測試', N'待跟進', N''),
    (8, 'ACT0008', 'C006', 'S001', 'OPP006', 'vehicleViewing', CAST('2026-06-07T09:00:00' AS DATETIME2(0)), N'試乘測試', N'流失', N''),
    (9, 'ACT0009', 'C007', 'S001', 'OPP007', 'quotation', CAST('2026-06-08T09:00:00' AS DATETIME2(0)), N'方案提交', N'流失', N''),
    (10, 'ACT0010', 'C007', 'S001', 'OPP007', 'quotation', CAST('2026-06-08T11:00:00' AS DATETIME2(0)), N'方案提交', N'流失', N''),
    (11, 'ACT0011', 'C008', 'S001', 'OPP008', 'quotation', CAST('2026-06-09T09:00:00' AS DATETIME2(0)), N'報價', N'待跟進', N''),
    (12, 'ACT0012', 'C008', 'S001', 'OPP008', 'quotation', CAST('2026-06-09T11:00:00' AS DATETIME2(0)), N'報價', N'待跟進', N''),
    (13, 'ACT0013', 'C009', 'S002', 'OPP009', 'quotation', CAST('2026-06-10T09:00:00' AS DATETIME2(0)), N'方案提交', N'待跟進', N''),
    (14, 'ACT0014', 'C009', 'S002', 'OPP009', 'quotation', CAST('2026-06-10T11:00:00' AS DATETIME2(0)), N'方案提交', N'待跟進', N''),
    (15, 'ACT0015', 'C010', 'S002', 'OPP010', 'contractDiscussion', CAST('2026-06-11T09:00:00' AS DATETIME2(0)), N'簽署程序', N'待跟進', N''),
    (16, 'ACT0016', 'C011', 'S002', 'OPP011', 'contractDiscussion', CAST('2026-06-12T09:00:00' AS DATETIME2(0)), N'簽署程序', N'待跟進', N''),
    (17, 'ACT0017', 'C011', 'S002', 'OPP011', 'contractDiscussion', CAST('2026-06-12T11:00:00' AS DATETIME2(0)), N'簽署程序', N'待跟進', N''),
    (18, 'ACT0018', 'C012', 'S002', 'OPP012', 'followUp', CAST('2026-06-13T09:00:00' AS DATETIME2(0)), N'交車完成', N'成交', N''),
    (19, 'ACT0019', 'C013', 'S002', 'OPP013', 'phoneCall', CAST('2026-06-14T09:00:00' AS DATETIME2(0)), N'待跟進', N'待跟進', N''),
    (20, 'ACT0020', 'C014', 'S002', 'OPP014', 'phoneCall', CAST('2026-06-15T09:00:00' AS DATETIME2(0)), N'初次聯絡', N'待跟進', N''),
    (21, 'ACT0021', 'C015', 'S002', 'OPP015', 'phoneCall', CAST('2026-06-16T09:00:00' AS DATETIME2(0)), N'初次聯絡', N'待跟進', N''),
    (22, 'ACT0022', 'C016', 'S003', 'OPP016', 'message', CAST('2026-06-17T09:00:00' AS DATETIME2(0)), N'需求確認', N'流失', N''),
    (23, 'ACT0023', 'C016', 'S003', 'OPP016', 'message', CAST('2026-06-17T11:00:00' AS DATETIME2(0)), N'需求確認', N'流失', N''),
    (24, 'ACT0024', 'C017', 'S003', 'OPP017', 'message', CAST('2026-06-18T09:00:00' AS DATETIME2(0)), N'需求確認', N'待跟進', N''),
    (25, 'ACT0025', 'C018', 'S003', 'OPP018', 'vehicleViewing', CAST('2026-06-19T09:00:00' AS DATETIME2(0)), N'試乘測試', N'待跟進', N''),
    (26, 'ACT0026', 'C018', 'S003', 'OPP018', 'vehicleViewing', CAST('2026-06-19T11:00:00' AS DATETIME2(0)), N'試乘測試', N'待跟進', N''),
    (27, 'ACT0027', 'C019', 'S003', 'OPP019', 'vehicleViewing', CAST('2026-06-20T09:00:00' AS DATETIME2(0)), N'到店賞車', N'待跟進', N''),
    (28, 'ACT0028', 'C019', 'S003', 'OPP019', 'vehicleViewing', CAST('2026-06-20T11:00:00' AS DATETIME2(0)), N'到店賞車', N'待跟進', N''),
    (29, 'ACT0029', 'C020', 'S003', 'OPP020', 'quotation', CAST('2026-06-21T09:00:00' AS DATETIME2(0)), N'報價', N'待跟進', N''),
    (30, 'ACT0030', 'C021', 'S003', 'OPP021', 'quotation', CAST('2026-06-22T09:00:00' AS DATETIME2(0)), N'方案提交', N'流失', N''),
    (31, 'ACT0031', 'C021', 'S003', 'OPP021', 'quotation', CAST('2026-06-22T11:00:00' AS DATETIME2(0)), N'方案提交', N'流失', N''),
    (32, 'ACT0032', 'C022', 'S003', 'OPP022', 'quotation', CAST('2026-06-23T09:00:00' AS DATETIME2(0)), N'報價', N'待跟進', N''),
    (33, 'ACT0033', 'C022', 'S003', 'OPP022', 'quotation', CAST('2026-06-23T11:00:00' AS DATETIME2(0)), N'報價', N'待跟進', N''),
    (34, 'ACT0034', 'C023', 'S004', 'OPP023', 'contractDiscussion', CAST('2026-06-24T09:00:00' AS DATETIME2(0)), N'合約簽署', N'待跟進', N''),
    (35, 'ACT0035', 'C023', 'S004', 'OPP023', 'contractDiscussion', CAST('2026-06-24T11:00:00' AS DATETIME2(0)), N'合約簽署', N'待跟進', N''),
    (36, 'ACT0036', 'C024', 'S004', 'OPP024', 'contractDiscussion', CAST('2026-06-25T09:00:00' AS DATETIME2(0)), N'簽署程序', N'待跟進', N''),
    (37, 'ACT0037', 'C024', 'S004', 'OPP024', 'contractDiscussion', CAST('2026-06-25T11:00:00' AS DATETIME2(0)), N'簽署程序', N'待跟進', N''),
    (38, 'ACT0038', 'C025', 'S004', 'OPP025', 'phoneCall', CAST('2026-06-26T09:00:00' AS DATETIME2(0)), N'待跟進', N'待跟進', N''),
    (39, 'ACT0039', 'C026', 'S004', 'OPP026', 'message', CAST('2026-06-27T09:00:00' AS DATETIME2(0)), N'需求確認', N'待跟進', N''),
    (40, 'ACT0040', 'C026', 'S004', 'OPP026', 'message', CAST('2026-06-27T11:00:00' AS DATETIME2(0)), N'需求確認', N'待跟進', N''),
    (41, 'ACT0041', 'C027', 'S004', 'OPP027', 'message', CAST('2026-06-28T09:00:00' AS DATETIME2(0)), N'車型討論', N'待跟進', N''),
    (42, 'ACT0042', 'C028', 'S004', 'OPP028', 'vehicleViewing', CAST('2026-06-01T09:00:00' AS DATETIME2(0)), N'試乘測試', N'待跟進', N''),
    (43, 'ACT0043', 'C028', 'S004', 'OPP028', 'vehicleViewing', CAST('2026-06-01T11:00:00' AS DATETIME2(0)), N'試乘測試', N'待跟進', N''),
    (44, 'ACT0044', 'C029', 'S004', 'OPP029', 'vehicleViewing', CAST('2026-06-02T09:00:00' AS DATETIME2(0)), N'試乘測試', N'待跟進', N''),
    (45, 'ACT0045', 'C030', 'S005', 'OPP030', 'quotation', CAST('2026-06-03T09:00:00' AS DATETIME2(0)), N'方案提交', N'流失', N''),
    (46, 'ACT0046', 'C030', 'S005', 'OPP030', 'quotation', CAST('2026-06-03T11:00:00' AS DATETIME2(0)), N'方案提交', N'流失', N''),
    (47, 'ACT0047', 'C031', 'S005', 'OPP031', 'quotation', CAST('2026-06-04T09:00:00' AS DATETIME2(0)), N'方案提交', N'流失', N''),
    (48, 'ACT0048', 'C031', 'S005', 'OPP031', 'quotation', CAST('2026-06-04T11:00:00' AS DATETIME2(0)), N'方案提交', N'流失', N''),
    (49, 'ACT0049', 'C032', 'S005', 'OPP032', 'quotation', CAST('2026-06-05T09:00:00' AS DATETIME2(0)), N'方案提交', N'待跟進', N''),
    (50, 'ACT0050', 'C033', 'S005', 'OPP033', 'contractDiscussion', CAST('2026-06-06T09:00:00' AS DATETIME2(0)), N'簽署程序', N'待跟進', N''),
    (51, 'ACT0051', 'C033', 'S005', 'OPP033', 'contractDiscussion', CAST('2026-06-06T11:00:00' AS DATETIME2(0)), N'簽署程序', N'待跟進', N''),
    (52, 'ACT0052', 'C034', 'S005', 'OPP034', 'contractDiscussion', CAST('2026-06-07T09:00:00' AS DATETIME2(0)), N'合約簽署', N'待跟進', N''),
    (53, 'ACT0053', 'C034', 'S005', 'OPP034', 'contractDiscussion', CAST('2026-06-07T11:00:00' AS DATETIME2(0)), N'合約簽署', N'待跟進', N''),
    (54, 'ACT0054', 'C035', 'S005', 'OPP035', 'followUp', CAST('2026-06-08T09:00:00' AS DATETIME2(0)), N'交車', N'成交', N''),
    (55, 'ACT0055', 'C036', 'S005', 'OPP036', 'followUp', CAST('2026-06-09T09:00:00' AS DATETIME2(0)), N'交車完成', N'成交', N''),
    (56, 'ACT0056', 'C036', 'S005', 'OPP036', 'followUp', CAST('2026-06-09T11:00:00' AS DATETIME2(0)), N'交車完成', N'成交', N'');

    INSERT INTO [dbo].[sales_activities]
            ([customer_id], [salesperson_id], [opportunity_id], [activity_type_code], [activity_at], [summary], [result], [note], [created_at])
        SELECT TOP (2147483647) cm.[customer_id], sm.[salesperson_id], om.[opportunity_id], a.[activity_type_code],
               a.[activity_at], a.[summary], a.[result], a.[note], a.[activity_at]
        FROM #activity_seed a
        INNER JOIN #customer_map cm ON cm.[source_customer_id] = a.[source_customer_id]
        INNER JOIN #salesperson_map sm ON sm.[source_salesperson_id] = a.[source_salesperson_id]
        LEFT JOIN #opportunity_map om ON om.[source_opportunity_id] = a.[source_opportunity_id]
        ORDER BY a.[seed_order];

    /* ---------- 8. 客戶追蹤工作 ---------- */
    CREATE TABLE #follow_up_seed (
        [seed_order] INT NOT NULL PRIMARY KEY,
        [source_follow_up_id] VARCHAR(10) NOT NULL,
        [source_customer_id] VARCHAR(6) NOT NULL,
        [source_salesperson_id] VARCHAR(6) NOT NULL,
        [source_opportunity_id] VARCHAR(6) NULL,
        [follow_up_type_code] VARCHAR(30) NOT NULL,
        [scheduled_at] DATETIME2(0) NOT NULL,
        [priority_code] VARCHAR(20) NOT NULL,
        [status_code] VARCHAR(20) NOT NULL,
        [purpose] NVARCHAR(500) NOT NULL,
        [result] NVARCHAR(200) NULL,
        [completion_summary] NVARCHAR(500) NULL,
        [completed_at] DATETIME2(0) NULL,
        [cancelled_at] DATETIME2(0) NULL,
        [note] NVARCHAR(500) NULL,
        [created_at] DATETIME2(0) NOT NULL,
        [updated_at] DATETIME2(0) NOT NULL
    );

    INSERT INTO #follow_up_seed
        ([seed_order], [source_follow_up_id], [source_customer_id], [source_salesperson_id], [source_opportunity_id], [follow_up_type_code], [scheduled_at], [priority_code], [status_code], [purpose], [result], [completion_summary], [completed_at], [cancelled_at], [note], [created_at], [updated_at])
    VALUES
    (1, 'FU001', 'C001', 'S001', 'OPP001', 'phoneCall', CAST('2026-07-08T09:30:00' AS DATETIME2(0)), 'high', 'scheduled', N'確認購車預算與貸款方案', NULL, NULL, NULL, NULL, N'上午聯絡較方便。', CAST('2026-07-01T10:00:00' AS DATETIME2(0)), CAST('2026-07-01T10:00:00' AS DATETIME2(0))),
    (2, 'FU002', 'C002', 'S001', 'OPP002', 'message', CAST('2026-07-09T10:30:00' AS DATETIME2(0)), 'normal', 'scheduled', N'確認 HR-V 車型與預算區間', NULL, NULL, NULL, NULL, N'先以 LINE 聯繫。', CAST('2026-07-02T11:00:00' AS DATETIME2(0)), CAST('2026-07-02T11:00:00' AS DATETIME2(0))),
    (3, 'FU003', 'C003', 'S001', 'OPP003', 'phoneCall', CAST('2026-07-06T14:00:00' AS DATETIME2(0)), 'urgent', 'scheduled', N'追蹤 BMW 320i 車型比較結果', NULL, NULL, NULL, NULL, N'已超過原定追蹤時間。', CAST('2026-07-03T09:00:00' AS DATETIME2(0)), CAST('2026-07-03T09:00:00' AS DATETIME2(0))),
    (4, 'FU004', 'C005', 'S001', 'OPP005', 'testDrive', CAST('2026-07-08T15:00:00' AS DATETIME2(0)), 'normal', 'scheduled', N'確認試乘時間與同行人數', NULL, NULL, NULL, NULL, N'客戶偏好下午時段。', CAST('2026-07-04T12:00:00' AS DATETIME2(0)), CAST('2026-07-04T12:00:00' AS DATETIME2(0))),
    (5, 'FU005', 'C006', 'S001', 'OPP006', 'phoneCall', CAST('2026-07-05T11:00:00' AS DATETIME2(0)), 'normal', 'completed', N'確認購買時程', N'已聯絡', N'客戶暫緩購車，後續視需求重新聯絡。', CAST('2026-07-05T11:20:00' AS DATETIME2(0)), NULL, N'', CAST('2026-07-01T09:00:00' AS DATETIME2(0)), CAST('2026-07-05T11:20:00' AS DATETIME2(0))),
    (6, 'FU006', 'C007', 'S001', 'OPP007', 'quotation', CAST('2026-07-07T11:00:00' AS DATETIME2(0)), 'high', 'cancelled', N'確認報價接受度與預算落差', NULL, NULL, NULL, CAST('2026-07-07T09:30:00' AS DATETIME2(0)), N'商機已流失，取消後續銷售追蹤。', CAST('2026-07-03T15:00:00' AS DATETIME2(0)), CAST('2026-07-07T09:30:00' AS DATETIME2(0))),
    (7, 'FU007', 'C008', 'S001', 'OPP008', 'quotation', CAST('2026-07-04T16:00:00' AS DATETIME2(0)), 'normal', 'cancelled', N'補充報價方案', NULL, NULL, NULL, CAST('2026-07-04T10:00:00' AS DATETIME2(0)), N'客戶要求延後，待重新安排。', CAST('2026-07-02T16:00:00' AS DATETIME2(0)), CAST('2026-07-04T10:00:00' AS DATETIME2(0))),
    (8, 'FU008', 'C009', 'S002', 'OPP009', 'quotation', CAST('2026-07-10T13:30:00' AS DATETIME2(0)), 'normal', 'scheduled', N'確認最終報價與付款方式', NULL, NULL, NULL, NULL, N'', CAST('2026-07-05T09:30:00' AS DATETIME2(0)), CAST('2026-07-05T09:30:00' AS DATETIME2(0))),
    (9, 'FU009', 'C011', 'S002', 'OPP011', 'contractDiscussion', CAST('2026-07-08T16:30:00' AS DATETIME2(0)), 'high', 'scheduled', N'確認合約文件與交車準備', NULL, NULL, NULL, NULL, N'需提醒攜帶證件。', CAST('2026-07-06T14:00:00' AS DATETIME2(0)), CAST('2026-07-06T14:00:00' AS DATETIME2(0))),
    (10, 'FU010', 'C012', 'S002', 'OPP012', 'followUp', CAST('2026-07-03T10:00:00' AS DATETIME2(0)), 'normal', 'completed', N'交車後滿意度確認', N'已聯絡', N'客戶已完成交車，使用狀況正常。', CAST('2026-07-03T10:15:00' AS DATETIME2(0)), NULL, N'', CAST('2026-07-01T12:00:00' AS DATETIME2(0)), CAST('2026-07-03T10:15:00' AS DATETIME2(0))),
    (11, 'FU011', 'C013', 'S002', 'OPP013', 'phoneCall', CAST('2026-07-08T10:00:00' AS DATETIME2(0)), 'normal', 'scheduled', N'首次需求確認', NULL, NULL, NULL, NULL, N'', CAST('2026-07-05T10:00:00' AS DATETIME2(0)), CAST('2026-07-05T10:00:00' AS DATETIME2(0))),
    (12, 'FU012', 'C016', 'S003', 'OPP016', 'message', CAST('2026-07-06T15:00:00' AS DATETIME2(0)), 'high', 'scheduled', N'確認是否仍有購車需求', NULL, NULL, NULL, NULL, N'', CAST('2026-07-03T10:00:00' AS DATETIME2(0)), CAST('2026-07-03T10:00:00' AS DATETIME2(0))),
    (13, 'FU013', 'C018', 'S003', 'OPP018', 'testDrive', CAST('2026-07-09T14:00:00' AS DATETIME2(0)), 'normal', 'scheduled', N'確認試乘安排', NULL, NULL, NULL, NULL, N'', CAST('2026-07-05T11:00:00' AS DATETIME2(0)), CAST('2026-07-05T11:00:00' AS DATETIME2(0))),
    (14, 'FU014', 'C023', 'S004', 'OPP023', 'contractDiscussion', CAST('2026-07-08T15:30:00' AS DATETIME2(0)), 'high', 'scheduled', N'確認合約簽署文件', NULL, NULL, NULL, NULL, N'', CAST('2026-07-06T09:00:00' AS DATETIME2(0)), CAST('2026-07-06T09:00:00' AS DATETIME2(0))),
    (15, 'FU015', 'C025', 'S004', 'OPP025', 'phoneCall', CAST('2026-07-08T11:30:00' AS DATETIME2(0)), 'normal', 'scheduled', N'首次聯絡與需求確認', NULL, NULL, NULL, NULL, N'', CAST('2026-07-05T09:00:00' AS DATETIME2(0)), CAST('2026-07-05T09:00:00' AS DATETIME2(0))),
    (16, 'FU016', 'C030', 'S005', 'OPP030', 'quotation', CAST('2026-07-07T13:00:00' AS DATETIME2(0)), 'urgent', 'scheduled', N'追蹤報價回覆', NULL, NULL, NULL, NULL, N'', CAST('2026-07-04T13:00:00' AS DATETIME2(0)), CAST('2026-07-04T13:00:00' AS DATETIME2(0))),
    (17, 'FU017', 'C033', 'S005', 'OPP033', 'contractDiscussion', CAST('2026-07-10T10:00:00' AS DATETIME2(0)), 'high', 'scheduled', N'確認簽約時間', NULL, NULL, NULL, NULL, N'', CAST('2026-07-06T13:00:00' AS DATETIME2(0)), CAST('2026-07-06T13:00:00' AS DATETIME2(0)));

    INSERT INTO [dbo].[customer_follow_ups]
            ([customer_id], [salesperson_id], [opportunity_id], [follow_up_type_code], [scheduled_at],
             [priority_code], [status_code], [purpose], [result], [completion_summary], [completed_at],
             [cancelled_at], [note], [created_at], [updated_at])
        SELECT TOP (2147483647) cm.[customer_id], sm.[salesperson_id], om.[opportunity_id], f.[follow_up_type_code],
               f.[scheduled_at], f.[priority_code], f.[status_code], f.[purpose], f.[result],
               f.[completion_summary], f.[completed_at], f.[cancelled_at], f.[note], f.[created_at], f.[updated_at]
        FROM #follow_up_seed f
        INNER JOIN #customer_map cm ON cm.[source_customer_id] = f.[source_customer_id]
        INNER JOIN #salesperson_map sm ON sm.[source_salesperson_id] = f.[source_salesperson_id]
        LEFT JOIN #opportunity_map om ON om.[source_opportunity_id] = f.[source_opportunity_id]
        ORDER BY f.[seed_order];

    /* ---------- 10. 交易內驗證 ---------- */
    IF (SELECT COUNT(*) FROM [dbo].[employees]) <> 7
        THROW 52101, N'Seed 驗證失敗：dbo.employees 應為 5 位業務加 1 位管理員及 1 位帳務人員，共 7 筆。', 1;
    IF (SELECT COUNT(*) FROM [dbo].[salespersons]) <> 5
        THROW 52102, N'Seed 驗證失敗：dbo.salespersons 筆數不符。', 1;
    IF (
        SELECT COUNT(*)
        FROM [dbo].[user_accounts] ua
        INNER JOIN [dbo].[roles] r ON r.[role_id] = ua.[role_id]
        WHERE r.[role_code] = 'SALES'
    ) <> 5
        THROW 52108, N'Seed 驗證失敗：五位業務登入帳號未完整建立。', 1;
    IF NOT EXISTS (
        SELECT 1
        FROM [dbo].[user_accounts] ua
        INNER JOIN [dbo].[roles] r ON r.[role_id] = ua.[role_id]
        WHERE ua.[account] = 'admin' AND r.[role_code] = 'ADMIN' AND ua.[is_active] = 1
    )
        THROW 52109, N'Seed 驗證失敗：admin 管理員帳號未正確建立。', 1;
    IF NOT EXISTS (
        SELECT 1
        FROM [dbo].[user_accounts] ua
        INNER JOIN [dbo].[roles] r ON r.[role_id] = ua.[role_id]
        WHERE ua.[account] = 'accounting' AND r.[role_code] = 'ACCOUNTING' AND ua.[is_active] = 1
    )
        THROW 52110, N'Seed 驗證失敗：accounting 帳務帳號未正確建立。', 1;
    IF (SELECT COUNT(*) FROM [dbo].[user_accounts]) <> 7
        THROW 52111, N'Seed 驗證失敗：dbo.user_accounts 應共 7 筆。', 1;
    IF (SELECT COUNT(*) FROM [dbo].[customers]) <> 56
        THROW 52103, N'Seed 驗證失敗：dbo.customers 筆數不符。', 1;
    IF (SELECT COUNT(*) FROM [dbo].[customer_assignments]) <> 36
        THROW 52104, N'Seed 驗證失敗：dbo.customer_assignments 筆數不符。', 1;
    IF (SELECT COUNT(*) FROM [dbo].[sales_opportunities]) <> 36
        THROW 52105, N'Seed 驗證失敗：dbo.sales_opportunities 筆數不符。', 1;
    IF (SELECT COUNT(*) FROM [dbo].[sales_activities]) <> 56
        THROW 52106, N'Seed 驗證失敗：dbo.sales_activities 筆數不符。', 1;
    IF (SELECT COUNT(*) FROM [dbo].[customer_follow_ups]) <> 17
        THROW 52107, N'Seed 驗證失敗：dbo.customer_follow_ups 筆數不符。', 1;

    IF EXISTS (
        SELECT 1
        FROM #salesperson_map
        WHERE [source_salesperson_id] <> [salesperson_id]
    )
        THROW 52120, N'Seed 驗證失敗：業務代號未維持 S001..S005。', 1;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

/* ---------- 11. 執行結果 ---------- */
SELECT 'employees' AS [table_name], COUNT(*) AS [row_count] FROM [dbo].[employees]
UNION ALL SELECT 'salespersons', COUNT(*) FROM [dbo].[salespersons]
UNION ALL SELECT 'user_accounts', COUNT(*) FROM [dbo].[user_accounts]
UNION ALL SELECT 'customers', COUNT(*) FROM [dbo].[customers]
UNION ALL SELECT 'customer_assignments', COUNT(*) FROM [dbo].[customer_assignments]
UNION ALL SELECT 'sales_opportunities', COUNT(*) FROM [dbo].[sales_opportunities]
UNION ALL SELECT 'sales_activities', COUNT(*) FROM [dbo].[sales_activities]
UNION ALL SELECT 'customer_follow_ups', COUNT(*) FROM [dbo].[customer_follow_ups];
GO

SELECT
    s.[salesperson_id],
    e.[employee_name],
    COUNT(ca.[assignment_id]) AS [current_customer_count]
FROM [dbo].[salespersons] s
INNER JOIN [dbo].[employees] e ON e.[employee_id] = s.[employee_id]
LEFT JOIN [dbo].[customer_assignments] ca
    ON ca.[salesperson_id] = s.[salesperson_id] AND ca.[is_current] = 1
GROUP BY s.[salesperson_id], e.[employee_name]
ORDER BY s.[salesperson_id];
GO

SELECT TOP (20)
    c.[customer_id], c.[customer_name], c.[customer_preferred_model],
    c.[customer_budget_min], c.[customer_budget_max], c.[assigned_salesperson_id]
FROM [dbo].[customers] c
ORDER BY c.[customer_id];
GO


SELECT
    ua.[account],
    e.[employee_id],
    e.[employee_name],
    r.[role_code],
    ua.[is_active]
FROM [dbo].[user_accounts] ua
INNER JOIN [dbo].[employees] e ON e.[employee_id] = ua.[employee_id]
INNER JOIN [dbo].[roles] r ON r.[role_id] = ua.[role_id]
ORDER BY r.[role_code], ua.[account];
GO
/*
===============================================================================
CarERP V5 - Local Authentication Demo Seed
檔名：012_local_auth_demo_seed.sql

用途：
  1. 使用 010_sales_demo_seed.sql 已建立的五位業務員工。
  2. 建立系統管理員、採購專員與財務專員員工資料。
  3. 一次建立八組 user_accounts，讓人員資料與登入帳號對齊。
  4. 僅供本機開發、整合測試與專題展示使用。

執行順序：
  1. database/dbo/000_rebuild_carerp_schema_v5.sql
  2. database/dbo/010_sales_demo_seed.sql
  3. database/dbo/012_local_auth_demo_seed.sql
  4. database/dbo/015_vehicle_demo_seed.sql
  5. database/dbo/020_procurement_accounting_demo_seed.sql

Demo 帳號：
  admin            / admin123 / ADMIN      / 系統管理員
  procurement.demo / acc123   / ACCOUNTING / 林志豪（採購專員）
  finance.demo     / acc123   / ACCOUNTING / 陳雅雯（財務專員）
  sales01          / sales123 / SALES      / 王大明
  sales02          / sales123 / SALES      / 李佳穎
  sales03          / sales123 / SALES      / 陳建宏
  sales04          / sales123 / SALES      / 林雅婷
  sales05          / sales123 / SALES      / 張家豪

注意：
  - password 欄位存放專案既有 BCrypt 雜湊。
  - 正式環境不得沿用 Demo 帳號或密碼。
  - 目前前端登入頁是否真正查詢 user_accounts，仍取決於 Auth API 完成度。
===============================================================================
*/

USE [CarERP];
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID(N'dbo.roles', N'U') IS NULL
   OR OBJECT_ID(N'dbo.employee_positions', N'U') IS NULL
   OR OBJECT_ID(N'dbo.employees', N'U') IS NULL
   OR OBJECT_ID(N'dbo.salespersons', N'U') IS NULL
   OR OBJECT_ID(N'dbo.user_accounts', N'U') IS NULL
BEGIN
    THROW 53000, N'Auth Seed 中止：缺少必要資料表，請先執行 V5 重建腳本。', 1;
END;
GO

IF
(
    SELECT COUNT(*)
    FROM [dbo].[employees]
    WHERE [employee_email] IN
    (
        'sales01@carerp.test',
        'sales02@carerp.test',
        'sales03@carerp.test',
        'sales04@carerp.test',
        'sales05@carerp.test'
    )
      AND [employment_status] = 'ACTIVE'
) <> 5
BEGIN
    THROW 53001, N'Auth Seed 中止：五位 Demo 業務員工尚未完整建立，請先執行 010_sales_demo_seed.sql。', 1;
END;
GO

IF
(
    SELECT COUNT(*)
    FROM [dbo].[salespersons] salesperson
    INNER JOIN [dbo].[employees] employee
            ON employee.[employee_id] = salesperson.[employee_id]
    WHERE employee.[employee_email] IN
    (
        'sales01@carerp.test',
        'sales02@carerp.test',
        'sales03@carerp.test',
        'sales04@carerp.test',
        'sales05@carerp.test'
    )
) <> 5
BEGIN
    THROW 53002, N'Auth Seed 中止：五位 Demo 業務與 salesperson 關聯不完整。', 1;
END;
GO

BEGIN TRY
    BEGIN TRANSACTION;

    /* ------------------------------------------------------------------------
       1. 角色資料與 V5 定義對齊
       ------------------------------------------------------------------------ */
    MERGE [dbo].[roles] AS target
    USING
    (
        VALUES
            ('ADMIN',      N'系統管理員', N'系統與帳號管理權限', 1),
            ('ACCOUNTING', N'會計人員',   N'帳務與財務作業權限', 1),
            ('SALES',      N'業務人員',   N'客戶、商機與銷售作業權限', 1)
    ) AS source
    (
        [role_code],
        [role_name],
        [description],
        [is_active]
    )
       ON target.[role_code] = source.[role_code]
    WHEN MATCHED THEN
        UPDATE SET
            target.[role_name] = source.[role_name],
            target.[description] = source.[description],
            target.[is_active] = source.[is_active]
    WHEN NOT MATCHED THEN
        INSERT
        (
            [role_code],
            [role_name],
            [description],
            [is_active]
        )
        VALUES
        (
            source.[role_code],
            source.[role_name],
            source.[description],
            source.[is_active]
        );

    /* ------------------------------------------------------------------------
       2. 系統管理、採購與財務職位
       ------------------------------------------------------------------------ */
    MERGE [dbo].[employee_positions] AS target
    USING
    (
        VALUES
            (
                CONVERT(VARCHAR(50), N'系統管理員'),
                CONVERT(VARCHAR(200), N'負責系統、帳號與權限管理')
            ),
            (
                CONVERT(VARCHAR(50), N'採購專員'),
                CONVERT(VARCHAR(200), N'負責車源洽談、估價與採購流程')
            ),
            (
                CONVERT(VARCHAR(50), N'財務專員'),
                CONVERT(VARCHAR(200), N'負責帳務建檔、收付款與覆核')
            )
    ) AS source
    (
        [position_name],
        [description]
    )
       ON target.[position_name] = source.[position_name]
    WHEN MATCHED THEN
        UPDATE SET
            target.[description] = source.[description]
    WHEN NOT MATCHED THEN
        INSERT
        (
            [position_name],
            [description]
        )
        VALUES
        (
            source.[position_name],
            source.[description]
        );

    /* ------------------------------------------------------------------------
       3. 系統管理員、採購專員與財務專員員工資料
       ------------------------------------------------------------------------ */
    DECLARE @employee_seed TABLE
    (
        [employee_name] NVARCHAR(50) NOT NULL,
        [national_id] CHAR(10) NOT NULL PRIMARY KEY,
        [employee_phone] VARCHAR(20) NOT NULL,
        [employee_email] VARCHAR(100) NOT NULL UNIQUE,
        [position_name] NVARCHAR(50) NOT NULL,
        [note] NVARCHAR(500) NOT NULL
    );

    INSERT INTO @employee_seed
    (
        [employee_name],
        [national_id],
        [employee_phone],
        [employee_email],
        [position_name],
        [note]
    )
    VALUES
        (
            N'系統管理員',
            'A100000001',
            '0900000101',
            'admin@carerp.test',
            N'系統管理員',
            N'Local authentication demo administrator'
        ),
        (
            N'林志豪',
            'P000000001',
            '0900000006',
            'procurement.demo@carerp.test',
            N'採購專員',
            N'採購與車源 Demo 專用員工'
        ),
        (
            N'陳雅雯',
            'F000000001',
            '0900000007',
            'finance.demo@carerp.test',
            N'財務專員',
            N'財務與帳務 Demo 專用員工'
        );

    IF EXISTS
    (
        SELECT 1
        FROM @employee_seed seed
        INNER JOIN [dbo].[employees] employee
                ON employee.[employee_email] = seed.[employee_email]
        WHERE employee.[national_id] <> seed.[national_id]
    )
    BEGIN
        THROW 53003, N'Auth Seed 中止：管理、採購或財務 Demo Email 已被其他員工使用。', 1;
    END;

    MERGE [dbo].[employees] AS target
    USING
    (
        SELECT
            seed.[employee_name],
            seed.[national_id],
            seed.[employee_phone],
            seed.[employee_email],
            position.[position_id],
            seed.[note]
        FROM @employee_seed seed
        INNER JOIN [dbo].[employee_positions] position
                ON position.[position_name] =
                   CONVERT(VARCHAR(50), seed.[position_name])
    ) AS source
    (
        [employee_name],
        [national_id],
        [employee_phone],
        [employee_email],
        [position_id],
        [note]
    )
       ON target.[national_id] = source.[national_id]
    WHEN MATCHED THEN
        UPDATE SET
            target.[employee_name] =
                CONVERT(VARCHAR(50), source.[employee_name]),
            target.[employee_phone] = source.[employee_phone],
            target.[employee_email] = source.[employee_email],
            target.[position_id] = source.[position_id],
            target.[employment_status] = 'ACTIVE',
            target.[note] = CONVERT(VARCHAR(500), source.[note]),
            target.[updated_at] = GETDATE()
    WHEN NOT MATCHED THEN
        INSERT
        (
            [employee_name],
            [national_id],
            [employee_phone],
            [employee_email],
            [position_id],
            [employment_status],
            [note],
            [created_at],
            [updated_at]
        )
        VALUES
        (
            CONVERT(VARCHAR(50), source.[employee_name]),
            source.[national_id],
            source.[employee_phone],
            source.[employee_email],
            source.[position_id],
            'ACTIVE',
            CONVERT(VARCHAR(500), source.[note]),
            CAST('2026-05-01T09:00:00' AS DATETIME),
            CAST('2026-05-01T09:00:00' AS DATETIME)
        );

    IF
    (
        SELECT COUNT(*)
        FROM [dbo].[employees]
        WHERE [employee_email] IN
        (
            'admin@carerp.test',
            'procurement.demo@carerp.test',
            'finance.demo@carerp.test'
        )
          AND [employment_status] = 'ACTIVE'
    ) <> 3
    BEGIN
        THROW 53004, N'Auth Seed 驗證失敗：管理、採購與財務員工未完整建立。', 1;
    END;

    /* ------------------------------------------------------------------------
       4. 八組本機登入帳號
       ------------------------------------------------------------------------ */
    DECLARE @account_seed TABLE
    (
        [employee_email] VARCHAR(100) NOT NULL PRIMARY KEY,
        [account] VARCHAR(100) NOT NULL UNIQUE,
        [password_hash] VARCHAR(255) NOT NULL,
        [role_code] VARCHAR(30) NOT NULL
    );

    INSERT INTO @account_seed
    (
        [employee_email],
        [account],
        [password_hash],
        [role_code]
    )
    VALUES
        (
            'admin@carerp.test',
            'admin',
            '$2a$10$NbHoQiFZBLG/N6G3hcqz/uV0fxvRc/KC1g1YmjXj4XaATXujzwXWq',
            'ADMIN'
        ),
        (
            'procurement.demo@carerp.test',
            'procurement.demo',
            '$2a$10$84/cPFVcrUXVc8NAI7Co/.LDhp9juu2YZ3n73ryLWfGSRf1MUDEB.',
            'ACCOUNTING'
        ),
        (
            'finance.demo@carerp.test',
            'finance.demo',
            '$2a$10$84/cPFVcrUXVc8NAI7Co/.LDhp9juu2YZ3n73ryLWfGSRf1MUDEB.',
            'ACCOUNTING'
        ),
        (
            'sales01@carerp.test',
            'sales01',
            '$2a$10$J8dcwiUE3.q2zkyI2d4UEOWmrohcxFkfrYDUfobZpJqG3C3i6A1f.',
            'SALES'
        ),
        (
            'sales02@carerp.test',
            'sales02',
            '$2a$10$J8dcwiUE3.q2zkyI2d4UEOWmrohcxFkfrYDUfobZpJqG3C3i6A1f.',
            'SALES'
        ),
        (
            'sales03@carerp.test',
            'sales03',
            '$2a$10$J8dcwiUE3.q2zkyI2d4UEOWmrohcxFkfrYDUfobZpJqG3C3i6A1f.',
            'SALES'
        ),
        (
            'sales04@carerp.test',
            'sales04',
            '$2a$10$J8dcwiUE3.q2zkyI2d4UEOWmrohcxFkfrYDUfobZpJqG3C3i6A1f.',
            'SALES'
        ),
        (
            'sales05@carerp.test',
            'sales05',
            '$2a$10$J8dcwiUE3.q2zkyI2d4UEOWmrohcxFkfrYDUfobZpJqG3C3i6A1f.',
            'SALES'
        );

    IF EXISTS
    (
        SELECT 1
        FROM @account_seed seed
        INNER JOIN [dbo].[user_accounts] account
                ON account.[account] = seed.[account]
        INNER JOIN [dbo].[employees] employee
                ON employee.[employee_id] = account.[employee_id]
        WHERE employee.[employee_email] <> seed.[employee_email]
    )
    BEGIN
        THROW 53005, N'Auth Seed 中止：Demo 帳號名稱已被其他員工使用。', 1;
    END;

    IF EXISTS
    (
        SELECT 1
        FROM @account_seed seed
        INNER JOIN [dbo].[employees] employee
                ON employee.[employee_email] = seed.[employee_email]
        INNER JOIN [dbo].[user_accounts] account
                ON account.[employee_id] = employee.[employee_id]
        WHERE account.[account] <> seed.[account]
    )
    BEGIN
        THROW 53006, N'Auth Seed 中止：Demo 員工已綁定其他登入帳號。', 1;
    END;

    MERGE [dbo].[user_accounts] AS target
    USING
    (
        SELECT
            employee.[employee_id],
            seed.[account],
            seed.[password_hash],
            role.[role_id]
        FROM @account_seed seed
        INNER JOIN [dbo].[employees] employee
                ON employee.[employee_email] = seed.[employee_email]
        INNER JOIN [dbo].[roles] role
                ON role.[role_code] = seed.[role_code]
               AND role.[is_active] = 1
    ) AS source
    (
        [employee_id],
        [account],
        [password_hash],
        [role_id]
    )
       ON target.[employee_id] = source.[employee_id]
    WHEN MATCHED THEN
        UPDATE SET
            target.[account] = source.[account],
            target.[password] = source.[password_hash],
            target.[role_id] = source.[role_id],
            target.[is_active] = 1,
            target.[updated_at] = SYSDATETIME()
    WHEN NOT MATCHED THEN
        INSERT
        (
            [employee_id],
            [account],
            [password],
            [role_id],
            [is_active],
            [last_login_at],
            [created_at],
            [updated_at]
        )
        VALUES
        (
            source.[employee_id],
            source.[account],
            source.[password_hash],
            source.[role_id],
            1,
            NULL,
            CAST('2026-05-01T09:00:00' AS DATETIME2(0)),
            CAST('2026-05-01T09:00:00' AS DATETIME2(0))
        );

    /* ------------------------------------------------------------------------
       5. 交易內完整性驗證
       ------------------------------------------------------------------------ */
    IF
    (
        SELECT COUNT(*)
        FROM [dbo].[user_accounts] account
        INNER JOIN @account_seed seed
                ON seed.[account] = account.[account]
        WHERE account.[is_active] = 1
    ) <> 8
    BEGIN
        THROW 53007, N'Auth Seed 驗證失敗：八組 Demo 帳號未完整建立。', 1;
    END;

    IF EXISTS
    (
        SELECT 1
        FROM @account_seed seed
        LEFT JOIN [dbo].[employees] employee
               ON employee.[employee_email] = seed.[employee_email]
        LEFT JOIN [dbo].[user_accounts] account
               ON account.[employee_id] = employee.[employee_id]
        LEFT JOIN [dbo].[roles] role
               ON role.[role_id] = account.[role_id]
        WHERE employee.[employee_id] IS NULL
           OR account.[user_id] IS NULL
           OR account.[account] <> seed.[account]
           OR account.[is_active] <> 1
           OR role.[role_code] <> seed.[role_code]
           OR role.[is_active] <> 1
    )
    BEGIN
        THROW 53008, N'Auth Seed 驗證失敗：員工、帳號與角色映射不一致。', 1;
    END;

    IF EXISTS
    (
        SELECT 1
        FROM [dbo].[salespersons]
        WHERE [employee_id] IN
        (
            SELECT [employee_id]
            FROM [dbo].[employees]
            WHERE [employee_email] IN
            (
                'admin@carerp.test',
                'procurement.demo@carerp.test',
                'finance.demo@carerp.test'
            )
        )
    )
    BEGIN
        THROW 53009, N'Auth Seed 驗證失敗：管理、採購或財務員工不應建立 salesperson 紀錄。', 1;
    END;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    THROW;
END CATCH;
GO

/* ------------------------------------------------------------------------
   6. 執行結果
   ------------------------------------------------------------------------ */
SELECT
    account.[account],
    employee.[employee_id],
    employee.[employee_name],
    employee.[employee_email],
    position.[position_name],
    role.[role_code],
    role.[role_name],
    account.[is_active]
FROM [dbo].[user_accounts] account
INNER JOIN [dbo].[employees] employee
        ON employee.[employee_id] = account.[employee_id]
INNER JOIN [dbo].[employee_positions] position
        ON position.[position_id] = employee.[position_id]
INNER JOIN [dbo].[roles] role
        ON role.[role_id] = account.[role_id]
WHERE account.[account] IN
(
    'admin',
    'procurement.demo',
    'finance.demo',
    'sales01',
    'sales02',
    'sales03',
    'sales04',
    'sales05'
)
ORDER BY
    CASE account.[account]
        WHEN 'admin' THEN 1
        WHEN 'procurement.demo' THEN 2
        WHEN 'finance.demo' THEN 3
        ELSE 4
    END,
    account.[account];
GO
/* ============================================================================
   CarERP V6 車籍、整備、採購、訂單與帳務整合 Demo Seed
   來源：既有 vehicle_demo.sql；欄位依 000_rebuild_carerp_schema_v6.sql 校正
   適用：已完成 V6 重建、Sales Seed 與本機帳號 Seed；dbo.vehicles 與相關交易表必須為空

   執行順序：
   1. 000_rebuild_carerp_schema_v6.sql
   2. 010_sales_demo_seed.sql
   3. 012_local_auth_demo_seed.sql
   4. 本整合 Seed

   整併範圍：
   - 原 015_vehicle_demo_seed_v6.sql
   - 原 020_procurement_accounting_demo_seed_v6.sql
   - 不再需要分開執行 015 與 020。

   重要校正：
   - 車輛狀態統一使用 STOCK、PREPARING、SOLD。
   - 原 SELLING 改為 STOCK；原 MAINTENANCE 改為 PREPARING。
   - 車輛初始資料不預先建立無來源的 SOLD 狀態。
   - 三筆 Lexus VIN 補足為 17 碼。
   - Benz 統一為 Mercedes-Benz；GLC300 統一為 GLC 300。
   - 所有 Demo 日期固定，避免 GETDATE() 造成測試結果漂移。
   - 補入 Lexus RX 350，供 Sales Seed 成交商機與後續帳務資料對應。
   - 車輛模組價格統一使用 suggested_price（建議售價）。
   - dbo.procurements.purchase_price 不在本 Seed 寫入，仍由採購模組管理。
   - 26 輛 Demo 車最終各有 1 筆整備紀錄；其中 3 輛成交車由帳務案例建立整備資料。
   - 本 Seed 不寫入 employees、salespersons、customers，不會覆蓋 010 Sales Demo。
   ============================================================================ */

USE [CarERP];
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET NUMERIC_ROUNDABORT OFF;
GO

/* ---------- 前置檢查 ---------- */
IF OBJECT_ID(N'[dbo].[vehicles]', N'U') IS NULL
BEGIN
    THROW 53001, N'Seed 中止：找不到 dbo.vehicles，請先執行 V6 資料庫重建腳本。', 1;
END;

IF OBJECT_ID(N'[dbo].[vehicle_maintenance]', N'U') IS NULL
BEGIN
    THROW 53002, N'Seed 中止：找不到 dbo.vehicle_maintenance，請先執行 V6 資料庫重建腳本。', 1;
END;

IF COL_LENGTH(N'dbo.vehicles', N'suggested_price') IS NULL
BEGIN
    THROW 53003, N'Seed 中止：dbo.vehicles 缺少 suggested_price，請確認已執行 V6。', 1;
END;

IF OBJECT_ID(N'[dbo].[vehicle_images]', N'U') IS NULL
BEGIN
    THROW 53008, N'Seed 中止：找不到 dbo.vehicle_images，請確認已建立 VehicleImage Table。', 1;
END;



IF NOT EXISTS
(
    SELECT 1
    FROM sys.columns AS c
    INNER JOIN sys.types AS t
        ON t.[user_type_id] = c.[user_type_id]
    WHERE c.[object_id] = OBJECT_ID(N'dbo.vehicles')
      AND c.[name] = N'suggested_price'
      AND t.[name] = N'decimal'
      AND c.[precision] = 12
      AND c.[scale] = 0
      AND c.[is_nullable] = 0
)
BEGIN
    THROW 53007, N'Seed 中止：dbo.vehicles.suggested_price 必須為 DECIMAL(12,0) NOT NULL。', 1;
END;

IF COL_LENGTH(N'dbo.vehicles', N'price') IS NOT NULL
BEGIN
    THROW 53004, N'Seed 中止：dbo.vehicles 仍存在舊 price 欄位，Schema 尚未完成 V6 對齊。', 1;
END;

IF EXISTS (SELECT 1 FROM [dbo].[vehicles])
BEGIN
    THROW 53005, N'Seed 中止：dbo.vehicles 已有資料，請使用全新重建的空資料庫，避免車籍 Demo 重複或 vehicle_id 順序錯位。', 1;
END;

IF EXISTS (SELECT 1 FROM [dbo].[vehicle_maintenance])
BEGIN
    THROW 53006, N'Seed 中止：dbo.vehicle_maintenance 已有資料，避免整備 Demo 重複。', 1;
END;
GO

IF EXISTS (SELECT 1 FROM [dbo].[vehicle_images])
BEGIN
    THROW 53009, N'Seed 中止：dbo.vehicle_images 已有資料，避免照片 Demo 重複。', 1;
END;


BEGIN TRY
    BEGIN TRANSACTION;

    /* ---------- 1. 建立車籍 Demo 暫存資料 ---------- */
    CREATE TABLE #vehicle_seed
    (
        [seed_order]        INT            NOT NULL PRIMARY KEY,
        [vin]               VARCHAR(17)    NOT NULL,
        [license_plate]     VARCHAR(15)    NOT NULL,
        [brand]             NVARCHAR(50)   NOT NULL,
        [model_name]        NVARCHAR(50)   NOT NULL,
        [manufacture_year]  SMALLINT       NOT NULL,
        [color]             NVARCHAR(20)   NULL,
        [displacement]      INT            NULL,
        [mileage]           INT            NOT NULL,
        [fuel_type]         VARCHAR(20)    NOT NULL,
        [current_status]    VARCHAR(30)    NOT NULL,
        [note]              NVARCHAR(500)  NULL,
        [created_at]        DATETIME       NOT NULL,
        [updated_at]        DATETIME       NOT NULL,
        [suggested_price]    DECIMAL(12,0)  NOT NULL
    );

    INSERT INTO #vehicle_seed
    (
        [seed_order],
        [vin],
        [license_plate],
        [brand],
        [model_name],
        [manufacture_year],
        [color],
        [displacement],
        [mileage],
        [fuel_type],
        [current_status],
        [note],
        [created_at],
        [updated_at],
        [suggested_price]
    )
    VALUES
    ( 1, 'JTMAB3FV0GA000001', 'ABC-1001', N'Toyota',        N'Corolla Cross', 2022, N'白色',     1800, 28000, 'HYBRID',   'STOCK',     N'一手車，原鈑件',                   CAST('2026-05-01T09:00:00' AS DATETIME), CAST('2026-05-01T09:00:00' AS DATETIME),  798000),
    ( 2, 'MR053REH0H0000002', 'ABC-1002', N'Toyota',        N'RAV4',          2021, N'黑色',     2000, 46000, 'GASOLINE', 'STOCK',     N'配備 ACC 主動跟車系統',           CAST('2026-05-02T09:00:00' AS DATETIME), CAST('2026-05-02T09:00:00' AS DATETIME),  868000),
    ( 3, 'JTNB11HK0L0000003', 'ABC-1003', N'Toyota',        N'Altis',         2020, N'銀色',     1800, 72000, 'GASOLINE', 'STOCK',     N'日常代步車款',                     CAST('2026-05-03T09:00:00' AS DATETIME), CAST('2026-05-03T09:00:00' AS DATETIME),  498000),
    ( 4, 'MR053REH0L0000004', 'ABC-1004', N'Toyota',        N'Camry',         2019, N'白色',     2500, 81000, 'GASOLINE', 'STOCK',     N'車況穩定，待安排銷售',             CAST('2026-05-04T09:00:00' AS DATETIME), CAST('2026-05-04T09:00:00' AS DATETIME),  658000),
    ( 5, '2HGRW2860KH000005', 'ABC-1005', N'Honda',         N'CR-V',          2022, N'灰色',     1500, 26000, 'GASOLINE', 'STOCK',     N'配備 Honda Sensing',               CAST('2026-05-05T09:00:00' AS DATETIME), CAST('2026-05-05T09:00:00' AS DATETIME),  968000),
    ( 6, 'MRHFC2660JP000006', 'ABC-1006', N'Honda',         N'Civic',         2021, N'白色',     1500, 35000, 'GASOLINE', 'STOCK',     N'原版件，車況正常',                 CAST('2026-05-06T09:00:00' AS DATETIME), CAST('2026-05-06T09:00:00' AS DATETIME),  828000),
    ( 7, 'MRHGK5800HP000007', 'ABC-1007', N'Honda',         N'Fit',           2020, N'藍色',     1500, 52000, 'GASOLINE', 'STOCK',     N'省油小型車',                       CAST('2026-05-07T09:00:00' AS DATETIME), CAST('2026-05-07T09:00:00' AS DATETIME),  458000),
    ( 8, 'JMZKF2470J0000008', 'ABC-1008', N'Mazda',         N'CX-5',          2021, N'魂動紅',   2000, 32000, 'GASOLINE', 'STOCK',     N'配備 BOSE 音響',                   CAST('2026-05-08T09:00:00' AS DATETIME), CAST('2026-05-08T09:00:00' AS DATETIME),  958000),
    ( 9, 'JMZBP2HM0L0000009', 'ABC-1009', N'Mazda',         N'Mazda3',        2022, N'灰色',     2000, 18000, 'GASOLINE', 'STOCK',     N'配備 HUD 抬頭顯示器',              CAST('2026-05-09T09:00:00' AS DATETIME), CAST('2026-05-09T09:00:00' AS DATETIME),  868000),
    (10, 'JMZDK2W7600000010', 'ABC-1010', N'Mazda',         N'CX-3',          2020, N'白色',     2000, 55000, 'GASOLINE', 'STOCK',     N'都會型 SUV',                       CAST('2026-05-10T09:00:00' AS DATETIME), CAST('2026-05-10T09:00:00' AS DATETIME),  598000),
    (11, 'KNAPM81AMN0000011', 'ABC-1011', N'Kia',           N'Stonic',        2021, N'黃色',     1400, 26000, 'GASOLINE', 'STOCK',     N'完整保養紀錄',                     CAST('2026-05-11T09:00:00' AS DATETIME), CAST('2026-05-11T09:00:00' AS DATETIME),  628000),
    (12, 'KNAPM81AMN0000012', 'ABC-1012', N'Kia',           N'Sportage',      2023, N'黑色',     1600, 15000, 'GASOLINE', 'STOCK',     N'配備全景天窗',                     CAST('2026-05-12T09:00:00' AS DATETIME), CAST('2026-05-12T09:00:00' AS DATETIME), 1088000),
    (13, 'KMHJ3814LM0000013', 'ABC-1013', N'Hyundai',       N'Venue',         2022, N'藍色',     1600, 18000, 'GASOLINE', 'STOCK',     N'一手使用車輛',                     CAST('2026-05-13T09:00:00' AS DATETIME), CAST('2026-05-13T09:00:00' AS DATETIME),  598000),
    (14, 'KMHJC81CBN0000014', 'ABC-1014', N'Hyundai',       N'Tucson L',      2023, N'白色',     1600, 12000, 'GASOLINE', 'STOCK',     N'配備 Level 2 駕駛輔助',            CAST('2026-05-14T09:00:00' AS DATETIME), CAST('2026-05-14T09:00:00' AS DATETIME), 1098000),
    (15, 'JN1TBNT32N0000015', 'ABC-1015', N'Nissan',        N'Kicks',         2021, N'橘黑雙色', 1500, 34000, 'HYBRID',   'STOCK',     N'配備 360 度環景影像',              CAST('2026-05-15T09:00:00' AS DATETIME), CAST('2026-05-15T09:00:00' AS DATETIME),  648000),
    (16, 'JN8AT2MVXL0000016', 'ABC-1016', N'Nissan',        N'X-Trail',       2020, N'灰色',     2500, 62000, 'GASOLINE', 'STOCK',     N'家庭休旅車款',                     CAST('2026-05-16T09:00:00' AS DATETIME), CAST('2026-05-16T09:00:00' AS DATETIME),  688000),
    (17, 'WF0KXXGCBK0000017', 'ABC-1017', N'Ford',          N'Focus',         2021, N'藍色',     1500, 38000, 'GASOLINE', 'STOCK',     N'ST-Line 規格',                     CAST('2026-05-17T09:00:00' AS DATETIME), CAST('2026-05-17T09:00:00' AS DATETIME),  738000),
    (18, 'WF0AXXWPMA0000018', 'ABC-1018', N'Ford',          N'Kuga',          2022, N'白色',     1500, 26000, 'GASOLINE', 'STOCK',     N'配備 Co-Pilot360',                 CAST('2026-05-18T09:00:00' AS DATETIME), CAST('2026-05-18T09:00:00' AS DATETIME),  888000),
    (19, 'WBA5F5200NG000019', 'ABC-1019', N'BMW',           N'320i',          2020, N'白色',     2000, 53000, 'GASOLINE', 'STOCK',     N'M Sport 套件',                     CAST('2026-05-19T09:00:00' AS DATETIME), CAST('2026-05-19T09:00:00' AS DATETIME), 1388000),
    (20, 'WBAWY7200NG000020', 'ABC-1020', N'BMW',           N'X3',            2021, N'黑色',     2000, 45000, 'GASOLINE', 'STOCK',     N'xDrive 四輪驅動',                  CAST('2026-05-20T09:00:00' AS DATETIME), CAST('2026-05-20T09:00:00' AS DATETIME), 1898000),
    (21, 'WDD2050401N000021', 'ABC-1021', N'Mercedes-Benz', N'C300',          2021, N'白色',     2000, 39000, 'GASOLINE', 'STOCK',     N'配備 23P 駕駛輔助套件',            CAST('2026-05-21T09:00:00' AS DATETIME), CAST('2026-05-21T09:00:00' AS DATETIME), 1788000),
    (22, 'WDC2539461N000022', 'ABC-1022', N'Mercedes-Benz', N'GLC 300',       2022, N'灰色',     2000, 22000, 'GASOLINE', 'STOCK',     N'AMG 套件',                         CAST('2026-05-22T09:00:00' AS DATETIME), CAST('2026-05-22T09:00:00' AS DATETIME), 2398000),
    (23, 'JTJYARBZ0N0000023', 'ABC-1023', N'Lexus',         N'UX 250h',       2023, N'白色',     2000, 12000, 'HYBRID',   'STOCK',     N'油電車型',                         CAST('2026-05-23T09:00:00' AS DATETIME), CAST('2026-05-23T09:00:00' AS DATETIME), 1328000),
    (24, 'JTJBARBZ0N0000024', 'ABC-1024', N'Lexus',         N'NX 200',        2021, N'黑色',     2000, 38000, 'GASOLINE', 'STOCK',     N'配備電動尾門',                     CAST('2026-05-24T09:00:00' AS DATETIME), CAST('2026-05-24T09:00:00' AS DATETIME), 1498000),
    (25, 'JTHBK1GG0N0000025', 'ABC-1025', N'Lexus',         N'ES 200',        2020, N'銀色',     2000, 48000, 'GASOLINE', 'PREPARING', N'已入庫，待完成整備',                 CAST('2026-05-25T09:00:00' AS DATETIME), CAST('2026-05-25T09:00:00' AS DATETIME), 1188000),
    (26, 'JTJHZKFA8M2012345', 'ABC-1026', N'Lexus',         N'RX 350',        2021, N'珍珠白',   2500, 36200, 'GASOLINE', 'STOCK',     N'原廠保養紀錄完整，供成交 Demo 對應', CAST('2026-05-26T09:00:00' AS DATETIME), CAST('2026-05-26T09:00:00' AS DATETIME), 1398000);

    /* ---------- 2. 暫存資料驗證 ---------- */
    IF (SELECT COUNT(*) FROM #vehicle_seed) <> 26
        THROW 53101, N'Seed 驗證失敗：車籍暫存資料筆數應為 26。', 1;

    IF EXISTS
    (
        SELECT [vin]
        FROM #vehicle_seed
        GROUP BY [vin]
        HAVING COUNT(*) > 1
    )
        THROW 53102, N'Seed 驗證失敗：車籍暫存資料存在重複 VIN。', 1;

    IF EXISTS
    (
        SELECT [license_plate]
        FROM #vehicle_seed
        GROUP BY [license_plate]
        HAVING COUNT(*) > 1
    )
        THROW 53103, N'Seed 驗證失敗：車籍暫存資料存在重複車牌。', 1;

    IF EXISTS
    (
        SELECT 1
        FROM #vehicle_seed
        WHERE LEN([vin]) <> 17
    )
        THROW 53104, N'Seed 驗證失敗：VIN 必須為 17 碼。', 1;

    IF EXISTS
    (
        SELECT 1
        FROM #vehicle_seed
        WHERE [current_status] NOT IN ('STOCK', 'PREPARING', 'SOLD')
    )
        THROW 53105, N'Seed 驗證失敗：車輛狀態僅允許 STOCK、PREPARING、SOLD。', 1;

    IF EXISTS
    (
        SELECT 1
        FROM #vehicle_seed
        WHERE [fuel_type] NOT IN ('GASOLINE', 'DIESEL', 'HYBRID', 'PHEV', 'EV')
    )
        THROW 53107, N'Seed 驗證失敗：車輛燃料類型不符合正式代碼。', 1;

    IF EXISTS
    (
        SELECT 1
        FROM #vehicle_seed
        WHERE [manufacture_year] NOT BETWEEN 1900 AND 2100
           OR [mileage] < 0
           OR [suggested_price] <= 0
           OR ([displacement] IS NOT NULL AND [displacement] <= 0)
    )
        THROW 53106, N'Seed 驗證失敗：年份、里程、排氣量或建議售價不符合規則。', 1;

    /* ---------- 3. 依固定順序建立車籍，維持 VEH001..VEH026 ---------- */
    DECLARE @i INT = 1;

    INSERT INTO [dbo].[vehicles]
        (
            [vin],
            [license_plate],
            [brand],
            [model_name],
            [manufacture_year],
            [color],
            [displacement],
            [mileage],
            [fuel_type],
            [current_status],
            [note],
            [created_at],
            [updated_at],
            [purchase_price],
            [suggested_price]
        )
        SELECT TOP (2147483647)
            s.[vin],
            s.[license_plate],
            CONVERT(VARCHAR(50), s.[brand]),
            CONVERT(VARCHAR(50), s.[model_name]),
            s.[manufacture_year],
            CONVERT(VARCHAR(20), s.[color]),
            s.[displacement],
            s.[mileage],
            s.[fuel_type],
            s.[current_status],
            CONVERT(VARCHAR(500), s.[note]),
            s.[created_at],
            s.[updated_at],
            CAST(ROUND(s.[suggested_price] * 0.76, 0) AS DECIMAL(12,0)),
            s.[suggested_price]
        FROM #vehicle_seed AS s
        ORDER BY s.[seed_order];


    /* ---------- 4. 建立 23 筆一般車輛整備紀錄 ----------
       VEH014、VEH019、VEH026 的整備紀錄由後續成交帳務案例建立。
       整合 Seed 完成後，26 輛車各有且僅有 1 筆整備紀錄。
    */
    INSERT INTO [dbo].[vehicle_maintenance]
    (
        [vehicle_id],
        [vendor_name],
        [item_description],
        [cost],
        [start_date],
        [completion_date],
        [maintenance_status],
        [created_at],
        [updated_at]
    )
    VALUES
    ('VEH001', N'Toyota 原廠服務中心',      N'定期保養：更換機油、機油芯與全車檢查',  6200, '2026-05-05', '2026-05-05', 'COMPLETED',   '2026-05-05T09:00:00', '2026-05-05T17:00:00'),
    ('VEH002', N'Toyota 原廠服務中心',      N'引擎油、濾芯更換與煞車系統檢查',         5200, '2026-05-10', '2026-05-10', 'COMPLETED',   '2026-05-10T09:00:00', '2026-05-10T16:00:00'),
    ('VEH003', N'Toyota 原廠服務中心',      N'例行保養與底盤安全檢查',                   4500, '2026-05-11', '2026-05-11', 'COMPLETED',   '2026-05-11T09:00:00', '2026-05-11T16:00:00'),
    ('VEH004', N'Toyota 原廠服務中心',      N'全車油水更換與冷氣系統檢查',               6800, '2026-05-12', '2026-05-12', 'COMPLETED',   '2026-05-12T09:00:00', '2026-05-12T17:00:00'),
    ('VEH005', N'Honda 原廠服務中心',       N'引擎機油更換與 Honda Sensing 校正',        7200, '2026-05-13', '2026-05-13', 'COMPLETED',   '2026-05-13T09:00:00', '2026-05-13T17:00:00'),
    ('VEH006', N'Honda 原廠服務中心',       N'定期保養與煞車耗材檢查',                   5800, '2026-05-14', '2026-05-14', 'COMPLETED',   '2026-05-14T09:00:00', '2026-05-14T16:00:00'),
    ('VEH007', N'Honda 原廠服務中心',       N'機油、空氣濾網更換與輪胎檢查',             4200, '2026-05-15', '2026-05-15', 'COMPLETED',   '2026-05-15T09:00:00', '2026-05-15T16:00:00'),
    ('VEH008', N'晶亮汽車美容',             N'全車美容、內裝清潔與車漆鍍膜',            12000, '2026-05-18', '2026-05-19', 'COMPLETED',   '2026-05-18T09:00:00', '2026-05-19T18:00:00'),
    ('VEH009', N'Mazda 原廠服務中心',       N'例行保養與 i-ACTIVSENSE 系統檢測',         7500, '2026-05-20', '2026-05-20', 'COMPLETED',   '2026-05-20T09:00:00', '2026-05-20T17:00:00'),
    ('VEH010', N'Mazda 原廠服務中心',       N'全車油水、電瓶與底盤檢查',                 6200, '2026-05-21', '2026-05-21', 'COMPLETED',   '2026-05-21T09:00:00', '2026-05-21T17:00:00'),
    ('VEH011', N'Kia 原廠服務中心',         N'定期保養與輪胎換位',                       4800, '2026-05-22', '2026-05-22', 'COMPLETED',   '2026-05-22T09:00:00', '2026-05-22T16:00:00'),
    ('VEH012', N'Kia 原廠服務中心',         N'全車電腦診斷與交車前安全檢查',             8500, '2026-05-23', '2026-05-23', 'COMPLETED',   '2026-05-23T09:00:00', '2026-05-23T17:00:00'),
    ('VEH013', N'Hyundai 原廠服務中心',     N'例行保養與駕駛輔助系統檢查',               5200, '2026-05-24', '2026-05-24', 'COMPLETED',   '2026-05-24T09:00:00', '2026-05-24T16:00:00'),
    ('VEH015', N'Nissan 原廠服務中心',      N'定期保養與環景影像校正',                   5600, '2026-05-26', '2026-05-26', 'COMPLETED',   '2026-05-26T09:00:00', '2026-05-26T16:00:00'),
    ('VEH016', N'Nissan 原廠服務中心',      N'引擎油、變速箱油與底盤檢查',               7800, '2026-05-27', '2026-05-27', 'COMPLETED',   '2026-05-27T09:00:00', '2026-05-27T17:00:00'),
    ('VEH017', N'Ford 原廠服務中心',        N'定期保養與煞車系統檢測',                   6900, '2026-05-28', '2026-05-28', 'COMPLETED',   '2026-05-28T09:00:00', '2026-05-28T17:00:00'),
    ('VEH018', N'Ford 原廠服務中心',        N'全車油水與 Co-Pilot360 系統檢查',          7200, '2026-05-29', '2026-05-29', 'COMPLETED',   '2026-05-29T09:00:00', '2026-05-29T17:00:00'),
    ('VEH020', N'BMW 授權維修中心',        N'引擎保養、四輪定位與電腦診斷',            18000, '2026-05-31', '2026-06-01', 'COMPLETED',   '2026-05-31T09:00:00', '2026-06-01T17:00:00'),
    ('VEH021', N'Mercedes-Benz 授權中心',  N'例行保養與駕駛輔助系統校正',              22000, '2026-06-02', '2026-06-03', 'COMPLETED',   '2026-06-02T09:00:00', '2026-06-03T17:00:00'),
    ('VEH022', N'歐德鋁圈修復',             N'AMG 輪圈刮傷修復與平衡校正',               18000, '2026-06-04', '2026-06-05', 'COMPLETED',   '2026-06-04T09:00:00', '2026-06-05T17:00:00'),
    ('VEH023', N'Lexus 原廠服務中心',       N'油電系統健檢與定期保養',                    9000, '2026-06-05', '2026-06-05', 'COMPLETED',   '2026-06-05T09:00:00', '2026-06-05T17:00:00'),
    ('VEH024', N'Lexus 原廠服務中心',       N'定期保養、底盤與電動尾門檢查',            11000, '2026-06-06', '2026-06-06', 'COMPLETED',   '2026-06-06T09:00:00', '2026-06-06T17:00:00'),
    ('VEH025', N'Lexus 原廠服務中心',       N'進廠檢測、耗材更換與前保桿修復',          27500, '2026-06-05', NULL,         'IN_PROGRESS', '2026-06-05T09:00:00', '2026-06-05T09:00:00');

    /* ---------- 4-1. 建立車輛照片資料 ---------- */

INSERT INTO [dbo].[vehicle_images]
(
    [vehicle_id],
    [image_url],
    [is_main],
    [display_order]
)
VALUES

-- VEH001
('VEH001','/images/vehicles/VEH001/main.jpg',1,1),
('VEH001','/images/vehicles/VEH001/side.jpg',0,2),

-- VEH002
('VEH002','/images/vehicles/VEH002/main.jpg',1,1),
('VEH002','/images/vehicles/VEH002/interior.jpg',0,2),

-- VEH003
('VEH003','/images/vehicles/VEH003/main.jpg',1,1),

-- VEH004
('VEH004','/images/vehicles/VEH004/main.jpg',1,1),

-- VEH005
('VEH005','/images/vehicles/VEH005/main.jpg',1,1),
('VEH005','/images/vehicles/VEH005/back.jpg',0,2),

-- VEH006
('VEH006','/images/vehicles/VEH006/main.jpg',1,1),

-- VEH007
('VEH007','/images/vehicles/VEH007/main.jpg',1,1),

-- VEH008
('VEH008','/images/vehicles/VEH008/main.jpg',1,1),
('VEH008','/images/vehicles/VEH008/interior.jpg',0,2),

-- VEH009
('VEH009','/images/vehicles/VEH009/main.jpg',1,1),

-- VEH010
('VEH010','/images/vehicles/VEH010/main.jpg',1,1),

-- VEH011
('VEH011','/images/vehicles/VEH011/main.jpg',1,1),

-- VEH012
('VEH012','/images/vehicles/VEH012/main.jpg',1,1),
('VEH012','/images/vehicles/VEH012/dashboard.jpg',0,2),

-- VEH013
('VEH013','/images/vehicles/VEH013/main.jpg',1,1),

-- VEH014 (成交案例車)
('VEH014','/images/vehicles/VEH014/main.jpg',1,1),

-- VEH015
('VEH015','/images/vehicles/VEH015/main.jpg',1,1),

-- VEH016
('VEH016','/images/vehicles/VEH016/main.jpg',1,1),

-- VEH017
('VEH017','/images/vehicles/VEH017/main.jpg',1,1),

-- VEH018
('VEH018','/images/vehicles/VEH018/main.jpg',1,1),

-- VEH019 (成交案例車)
('VEH019','/images/vehicles/VEH019/main.jpg',1,1),
('VEH019','/images/vehicles/VEH019/interior.jpg',0,2),

-- VEH020
('VEH020','/images/vehicles/VEH020/main.jpg',1,1),

-- VEH021
('VEH021','/images/vehicles/VEH021/main.jpg',1,1),

-- VEH022
('VEH022','/images/vehicles/VEH022/main.jpg',1,1),

-- VEH023
('VEH023','/images/vehicles/VEH023/main.jpg',1,1),

-- VEH024
('VEH024','/images/vehicles/VEH024/main.jpg',1,1),

-- VEH025
('VEH025','/images/vehicles/VEH025/main.jpg',1,1),

-- VEH026 (成交案例車)
('VEH026','/images/vehicles/VEH026/main.jpg',1,1),
('VEH026','/images/vehicles/VEH026/sale.jpg',0,2);
    
SELECT *
FROM dbo.vehicle_images;
    
    /* ---------- 5. 交易內驗證 ---------- */
    IF (SELECT COUNT(*) FROM [dbo].[vehicles]) <> 26
        THROW 53201, N'Seed 驗證失敗：dbo.vehicles 筆數應為 26。', 1;

    IF EXISTS
    (
        SELECT 1
        FROM #vehicle_seed AS s
        LEFT JOIN [dbo].[vehicles] AS v
            ON v.[vin] = s.[vin]
        WHERE v.[vehicle_id] IS NULL
    )
        THROW 53202, N'Seed 驗證失敗：部分 VIN 未成功建立車籍。', 1;

    IF EXISTS
    (
        SELECT 1
        FROM #vehicle_seed AS s
        INNER JOIN [dbo].[vehicles] AS v
            ON v.[vin] = s.[vin]
        WHERE v.[vehicle_id] <>
              'VEH' + RIGHT('000' + CONVERT(VARCHAR(3), s.[seed_order]), 3)
    )
        THROW 53203, N'Seed 驗證失敗：vehicle_id 未依 VEH001..VEH026 順序產生。', 1;

    IF EXISTS
    (
        SELECT 1
        FROM [dbo].[vehicles]
        WHERE [current_status] NOT IN ('STOCK', 'PREPARING', 'SOLD')
    )
        THROW 53204, N'Seed 驗證失敗：dbo.vehicles 存在非正式車輛狀態。', 1;

    IF
    (
        SELECT COUNT(*)
        FROM [dbo].[vehicles]
        WHERE [license_plate] IN ('ABC-1014', 'ABC-1019', 'ABC-1026')
    ) <> 3
        THROW 53205, N'Seed 驗證失敗：後續 Sales／Accounting Demo 所需車輛未完整建立。', 1;

    IF EXISTS
    (
        SELECT 1
        FROM [dbo].[vehicles]
        WHERE [suggested_price] <= 0
    )
        THROW 53206, N'Seed 驗證失敗：所有 Demo 車輛都必須具有大於 0 的建議售價。', 1;

    IF (SELECT COUNT(*) FROM [dbo].[vehicle_maintenance]) <> 23
        THROW 53207, N'Seed 驗證失敗：一般車輛整備紀錄應為 23 筆。', 1;


    IF (SELECT COUNT(*) FROM [dbo].[vehicle_images]) < 26
        THROW 53210, N'Seed 驗證失敗：每台車至少需要一張照片。',1;

    IF EXISTS
    (
        SELECT v.vehicle_id
        FROM dbo.vehicles v
        LEFT JOIN dbo.vehicle_images img
            ON img.vehicle_id = v.vehicle_id
            AND img.is_main = 1
        GROUP BY v.vehicle_id
        HAVING COUNT(img.image_id)=0
    )
        THROW 53211, N'Seed 驗證失敗：部分車輛缺少主照片。',1;

    IF EXISTS
    (
        SELECT vehicle_id
        FROM dbo.vehicle_images
        GROUP BY vehicle_id
        HAVING SUM(CASE WHEN is_main = 1 THEN 1 ELSE 0 END) > 1
    )
        THROW 53212, N'Seed 驗證失敗：單一車輛不可存在多張主照片。',1;

    IF EXISTS
    (
        SELECT 1
        FROM [dbo].[vehicles] vehicle
        LEFT JOIN [dbo].[vehicle_maintenance] maintenance
               ON maintenance.[vehicle_id] = vehicle.[vehicle_id]
        WHERE vehicle.[vehicle_id] NOT IN ('VEH014', 'VEH019', 'VEH026')
        GROUP BY vehicle.[vehicle_id]
        HAVING COUNT(maintenance.[maintenance_id]) <> 1
    )
        THROW 53208, N'Seed 驗證失敗：23 輛一般車輛應各有且僅有 1 筆整備紀錄。', 1;

    IF EXISTS
    (
        SELECT 1
        FROM [dbo].[vehicle_maintenance]
        WHERE [vehicle_id] IN ('VEH014', 'VEH019', 'VEH026')
    )
        THROW 53209, N'Seed 驗證失敗：成交案例車輛的整備紀錄應由後續帳務區段建立。', 1;




/* ============================================================================
   車籍與一般整備資料已通過階段驗證。
   同一交易內繼續建立 3 輛成交車的整備、採購、訂單與帳務資料。
   ============================================================================ */

/* ============================================================================
   第二區段：成交案例、採購、訂單與帳務 Demo Seed

   本區段已整併於同一檔案，直接承接前一區段建立的 26 輛車與 23 筆一般整備紀錄。

   資料來源原則：
   - Schema、欄位、FK、狀態碼：以 V6 重建腳本為準。
   - 客戶、業務、成交商機與報價：以 010_sales_demo_seed.sql 為準。
   - 管理員、採購、財務與業務登入帳號：以 012_local_auth_demo_seed.sql 為準。
   - 車籍、VIN、車牌與建議售價：以前一區段建立的資料為準。
   - 本區段不重複新增車籍，只引用 VEH014、VEH019、VEH026。
   - vehicles.suggested_price 為車輛建議售價，不作為採購成本或成交收入。
   - 訂單 total_amount 為正式合約成交價；Demo 初始值由 won + dealCompleted 商機報價明確帶入。
   - 採購成本、整備成本及佣金為帳務 Demo 的固定可解釋數值。

   建立資料鏈：
   成交商機
   -> 既有車籍
   -> 採購案件
   -> 整備紀錄
   -> 成交訂單
   -> 採購/整備應付帳務與流水
   -> 銷售帳務與流水
   -> 業務佣金

   預期結果：
   - procurements：3 筆
   - vehicle_maintenance：本區段新增 3 筆；整合 Seed 最終共 26 筆，每車 1 筆
   - orders：3 筆
   - accounting_purchases：6 筆
     （3 筆 PROCUREMENT + 3 筆 MAINTENANCE）
   - accounting_purchase_entries：12 筆
     （每筆帳務各 1 筆應付認列 + 1 筆實際付款）
   - accounting_sales：3 筆
   - accounting_sales_entries：6 筆
     （每筆帳務各 1 筆收入認列 + 1 筆實際收款）
   - sales_commissions：3 筆
   ============================================================================ */

    /* ------------------------------------------------------------------------
       0. 前置檢查
       ------------------------------------------------------------------------ */
    IF OBJECT_ID(N'dbo.roles', N'U') IS NULL
       OR OBJECT_ID(N'dbo.employee_positions', N'U') IS NULL
       OR OBJECT_ID(N'dbo.employees', N'U') IS NULL
       OR OBJECT_ID(N'dbo.user_accounts', N'U') IS NULL
       OR OBJECT_ID(N'dbo.salespersons', N'U') IS NULL
       OR OBJECT_ID(N'dbo.customers', N'U') IS NULL
       OR OBJECT_ID(N'dbo.sales_opportunities', N'U') IS NULL
       OR OBJECT_ID(N'dbo.vehicles', N'U') IS NULL
       OR OBJECT_ID(N'dbo.procurements', N'U') IS NULL
       OR OBJECT_ID(N'dbo.vehicle_maintenance', N'U') IS NULL
       OR OBJECT_ID(N'dbo.orders', N'U') IS NULL
       OR OBJECT_ID(N'dbo.accounting_statuses', N'U') IS NULL
       OR OBJECT_ID(N'dbo.accounting_entry_types', N'U') IS NULL
       OR OBJECT_ID(N'dbo.accounting_purchases', N'U') IS NULL
       OR OBJECT_ID(N'dbo.accounting_purchase_entries', N'U') IS NULL
       OR OBJECT_ID(N'dbo.accounting_sales', N'U') IS NULL
       OR OBJECT_ID(N'dbo.accounting_sales_entries', N'U') IS NULL
       OR OBJECT_ID(N'dbo.sales_commissions', N'U') IS NULL
    BEGIN
        THROW 54000, N'Seed 中止：缺少必要資料表，請先執行 V6 重建腳本。', 1;
    END;

    IF OBJECT_ID(N'dbo.vw_purchase_accounting_summary_v3', N'V') IS NULL
       OR OBJECT_ID(N'dbo.vw_sales_accounting_summary_v3', N'V') IS NULL
       OR OBJECT_ID(N'dbo.vw_sales_accounting_ledger_v3', N'V') IS NULL
    BEGIN
        THROW 54001, N'Seed 中止：缺少帳務 View，請確認 V6 重建腳本已完整執行。', 1;
    END;

    IF NOT EXISTS
    (
        SELECT 1
        FROM sys.columns AS c
        INNER JOIN sys.types AS t
                ON t.[user_type_id] = c.[user_type_id]
        WHERE c.[object_id] = OBJECT_ID(N'dbo.orders')
          AND c.[name] = N'total_amount'
          AND t.[name] = N'decimal'
          AND c.[precision] = 12
          AND c.[scale] = 0
          AND c.[is_nullable] = 0
    )
    BEGIN
        THROW 54006, N'Seed 中止：dbo.orders.total_amount 必須為 DECIMAL(12,0) NOT NULL。', 1;
    END;

    IF COL_LENGTH(N'dbo.vehicles', N'suggested_price') IS NULL
    BEGIN
        THROW 54007, N'Seed 中止：dbo.vehicles 缺少 suggested_price，請確認已執行 V6 重建腳本。', 1;
    END;

    IF COL_LENGTH(N'dbo.vehicles', N'price') IS NOT NULL
    BEGIN
        THROW 54008, N'Seed 中止：dbo.vehicles 仍存在舊 price 欄位，Schema 尚未完成 V6 對齊。', 1;
    END;

    IF EXISTS
    (
        SELECT 1
        FROM dbo.vehicles
        WHERE suggested_price <= 0
    )
    BEGIN
        THROW 54033, N'Seed 中止：既有車籍的 suggested_price 必須大於 0。', 1;
    END;

    /* ------------------------------------------------------------------------
       1. 帳務字典
       ------------------------------------------------------------------------ */
    MERGE [dbo].[accounting_statuses] AS target
    USING
    (
        VALUES
        ('DRAFT',          'SALES',    N'草稿',   10, 1),
        ('PENDING_REVIEW', 'SALES',    N'待覆核', 20, 1),
        ('CONFIRMED',      'SALES',    N'已確認', 30, 1),
        ('VOIDED',         'SALES',    N'已作廢', 99, 1),
        ('DRAFT',          'PURCHASE', N'草稿',   10, 1),
        ('PENDING_REVIEW', 'PURCHASE', N'待覆核', 20, 1),
        ('CONFIRMED',      'PURCHASE', N'已確認', 30, 1),
        ('VOIDED',         'PURCHASE', N'已作廢', 99, 1)
    ) AS source
    (
        [status_code],
        [accounting_scope],
        [status_name],
        [sort_order],
        [is_active]
    )
       ON target.[status_code] = source.[status_code]
      AND target.[accounting_scope] = source.[accounting_scope]
    WHEN MATCHED THEN
        UPDATE SET
            target.[status_name] = source.[status_name],
            target.[sort_order] = source.[sort_order],
            target.[is_active] = source.[is_active]
    WHEN NOT MATCHED THEN
        INSERT
        (
            [status_code],
            [accounting_scope],
            [status_name],
            [sort_order],
            [is_active]
        )
        VALUES
        (
            source.[status_code],
            source.[accounting_scope],
            source.[status_name],
            source.[sort_order],
            source.[is_active]
        );

    MERGE [dbo].[accounting_entry_types] AS target
    USING
    (
        VALUES
        ('SALES_REVENUE',            'SALES',    N'銷售收入認列',  0,  1, 10, 1),
        ('SALES_RECEIPT',            'SALES',    N'實際收款',      1,  0, 20, 1),
        ('SALES_REFUND',             'SALES',    N'退款',         -1, -1, 30, 1),
        ('PURCHASE_PAYABLE',         'PURCHASE', N'採購應付認列',  0,  0, 10, 1),
        ('PURCHASE_PAYMENT',         'PURCHASE', N'實際付款',     -1,  0, 20, 1),
        ('PURCHASE_PAYMENT_REVERSAL','PURCHASE', N'付款沖銷',      1,  0, 30, 1)
    ) AS source
    (
        [entry_type_code],
        [applies_to],
        [entry_type_name],
        [cash_effect],
        [revenue_effect],
        [sort_order],
        [is_active]
    )
       ON target.[entry_type_code] = source.[entry_type_code]
      AND target.[applies_to] = source.[applies_to]
    WHEN MATCHED THEN
        UPDATE SET
            target.[entry_type_name] = source.[entry_type_name],
            target.[cash_effect] = source.[cash_effect],
            target.[revenue_effect] = source.[revenue_effect],
            target.[sort_order] = source.[sort_order],
            target.[is_active] = source.[is_active]
    WHEN NOT MATCHED THEN
        INSERT
        (
            [entry_type_code],
            [applies_to],
            [entry_type_name],
            [cash_effect],
            [revenue_effect],
            [sort_order],
            [is_active]
        )
        VALUES
        (
            source.[entry_type_code],
            source.[applies_to],
            source.[entry_type_name],
            source.[cash_effect],
            source.[revenue_effect],
            source.[sort_order],
            source.[is_active]
        );

    /* ------------------------------------------------------------------------
       2. 解析並驗證 012 已建立的採購、財務人員與登入帳號
       本腳本不再建立 employee_positions、employees 或 user_accounts。
       ------------------------------------------------------------------------ */
    DECLARE @procurement_employee_id VARCHAR(6) =
    (
        SELECT TOP (1) employee.[employee_id]
        FROM [dbo].[employees] employee
        INNER JOIN [dbo].[employee_positions] position
                ON position.[position_id] = employee.[position_id]
        WHERE employee.[national_id] = 'P000000001'
          AND employee.[employee_email] = 'procurement.demo@carerp.test'
          AND employee.[employee_name] = CONVERT(VARCHAR(50), N'林志豪')
          AND employee.[employment_status] = 'ACTIVE'
          AND position.[position_name] =
              CONVERT(VARCHAR(50), N'採購專員')
    );

    DECLARE @finance_employee_id VARCHAR(6) =
    (
        SELECT TOP (1) employee.[employee_id]
        FROM [dbo].[employees] employee
        INNER JOIN [dbo].[employee_positions] position
                ON position.[position_id] = employee.[position_id]
        WHERE employee.[national_id] = 'F000000001'
          AND employee.[employee_email] = 'finance.demo@carerp.test'
          AND employee.[employee_name] = CONVERT(VARCHAR(50), N'陳雅雯')
          AND employee.[employment_status] = 'ACTIVE'
          AND position.[position_name] =
              CONVERT(VARCHAR(50), N'財務專員')
    );

    IF @procurement_employee_id IS NULL
       OR @finance_employee_id IS NULL
    BEGIN
        THROW 54002, N'Seed 中止：找不到 012 建立的採購或財務 Demo 員工。', 1;
    END;

    DECLARE @accounting_role_id TINYINT =
    (
        SELECT TOP (1) [role_id]
        FROM [dbo].[roles]
        WHERE [role_code] = 'ACCOUNTING'
          AND [is_active] = 1
    );

    IF @accounting_role_id IS NULL
    BEGIN
        THROW 54003, N'Seed 中止：找不到啟用中的 ACCOUNTING 角色。', 1;
    END;

    DECLARE @procurement_user_id BIGINT =
    (
        SELECT TOP (1) account.[user_id]
        FROM [dbo].[user_accounts] account
        WHERE account.[employee_id] = @procurement_employee_id
          AND account.[account] = 'procurement.demo'
          AND account.[role_id] = @accounting_role_id
          AND account.[is_active] = 1
    );

    DECLARE @created_by_user_id BIGINT =
    (
        SELECT TOP (1) account.[user_id]
        FROM [dbo].[user_accounts] account
        WHERE account.[employee_id] = @finance_employee_id
          AND account.[account] = 'finance.demo'
          AND account.[role_id] = @accounting_role_id
          AND account.[is_active] = 1
    );

    IF @procurement_user_id IS NULL
       OR @created_by_user_id IS NULL
    BEGIN
        THROW 54004, N'Seed 中止：採購或財務 Demo 登入帳號不完整，請先執行 012_local_auth_demo_seed.sql。', 1;
    END;

    IF EXISTS
    (
        SELECT 1
        FROM [dbo].[salespersons]
        WHERE [employee_id] IN
        (
            @procurement_employee_id,
            @finance_employee_id
        )
    )
    BEGIN
        THROW 54005, N'Seed 中止：採購或財務 Demo 員工不應具有 salesperson 紀錄。', 1;
    END;

    /* ------------------------------------------------------------------------
       3. 成交案例與既有車籍映射
       ------------------------------------------------------------------------ */
    DECLARE @case_seed TABLE
    (
        [case_code] VARCHAR(12) NOT NULL PRIMARY KEY,
        [preferred_opportunity_id] VARCHAR(6) NOT NULL,
        [customer_national_id] CHAR(10) NOT NULL,
        [salesperson_id] VARCHAR(6) NOT NULL,
        [expected_vehicle_id] VARCHAR(6) NOT NULL,
        [license_plate] VARCHAR(15) NOT NULL,
        [vin] VARCHAR(17) NOT NULL,
        [procurement_date] DATE NOT NULL,
        [purchase_price] DECIMAL(12,0) NOT NULL,
        [maintenance_item] NVARCHAR(500) NOT NULL,
        [maintenance_cost] DECIMAL(12,0) NOT NULL,
        [maintenance_start_date] DATE NOT NULL,
        [maintenance_complete_date] DATE NOT NULL,
        [order_delivery_date] DATE NOT NULL,
        [total_amount] DECIMAL(12,0) NOT NULL,
        [deposit_amount] DECIMAL(12,0) NOT NULL,
        [payment_method] VARCHAR(30) NOT NULL,
        [seller_type] VARCHAR(20) NULL,
        [seller_name] NVARCHAR(100) NOT NULL,
        [acquisition_source_code] VARCHAR(30) NULL,
        [commission_amount] DECIMAL(12,0) NOT NULL
    );

    INSERT INTO @case_seed
    (
        [case_code],
        [preferred_opportunity_id],
        [customer_national_id],
        [salesperson_id],
        [expected_vehicle_id],
        [license_plate],
        [vin],
        [procurement_date],
        [purchase_price],
        [maintenance_item],
        [maintenance_cost],
        [maintenance_start_date],
        [maintenance_complete_date],
        [order_delivery_date],
        [total_amount],
        [deposit_amount],
        [payment_method],
        [seller_type],
        [seller_name],
        [acquisition_source_code],
        [commission_amount]
    )
    VALUES
    (
        'CASE-OPP012',
        'OPP012',
        'D000000012',
        'S002',
        'VEH014',
        'ABC-1014',
        'KMHJC81CBN0000014',
        '2026-05-14',
        1060000,
        N'全車油水保養、外觀美容與交車檢查',
        42000,
        '2026-05-15',
        '2026-05-18',
        '2026-06-25',
        1345000,
        120000,
        'LOAN',
        'DEALER',
        N'北城車業',
        'DEALER_TRANSFER',
        24000
    ),
    (
        'CASE-OPP035',
        'OPP035',
        'D000000035',
        'S005',
        'VEH019',
        'ABC-1019',
        'WBA5F5200NG000019',
        '2026-05-19',
        1080000,
        N'輪胎更新、煞車耗材更換與交車美容',
        55000,
        '2026-05-20',
        '2026-05-24',
        '2026-06-25',
        1300000,
        150000,
        'CASH',
        'INDIVIDUAL',
        N'吳俊傑',
        'DIRECT_PURCHASE',
        26000
    ),
    (
        'CASE-OPP036',
        'OPP036',
        'D000000036',
        'S005',
        'VEH026',
        'ABC-1026',
        'JTJHZKFA8M2012345',
        '2026-05-26',
        1090000,
        N'底盤檢查、例行保養與內裝整理',
        40000,
        '2026-05-27',
        '2026-05-30',
        '2026-06-25',
        1345000,
        180000,
        'CREDIT',
        'DEALER',
        N'新都汽車',
        'DEALER_TRANSFER',
        24000
    );

    IF (SELECT COUNT(*) FROM @case_seed) <> 3
    BEGIN
        THROW 54009, N'Seed 驗證失敗：成交案例應為 3 筆。', 1;
    END;

    IF EXISTS
    (
        SELECT 1
        FROM @case_seed
        WHERE [payment_method] NOT IN ('CASH', 'LOAN', 'CREDIT')
    )
    BEGIN
        THROW 54026, N'Seed 驗證失敗：付款方式僅允許 CASH、LOAN、CREDIT。', 1;
    END;

    IF EXISTS
    (
        SELECT 1
        FROM @case_seed seed
        LEFT JOIN [dbo].[vehicles] vehicle
               ON vehicle.[vehicle_id] = seed.[expected_vehicle_id]
              AND vehicle.[license_plate] = seed.[license_plate]
              AND vehicle.[vin] = seed.[vin]
        WHERE vehicle.[vehicle_id] IS NULL
    )
    BEGIN
        THROW 54010, N'Seed 中止：找不到前一區段建立的指定車籍，請由本整合檔開頭重新執行。', 1;
    END;

    CREATE TABLE #case_context
    (
        [case_code] VARCHAR(12) NOT NULL PRIMARY KEY,
        [opportunity_id] VARCHAR(6) NOT NULL,
        [quoted_amount] DECIMAL(12,0) NOT NULL,
        [customer_id] VARCHAR(6) NOT NULL,
        [salesperson_id] VARCHAR(6) NOT NULL,
        [vehicle_id] VARCHAR(6) NOT NULL,
        [procurement_date] DATE NOT NULL,
        [purchase_price] DECIMAL(12,0) NOT NULL,
        [maintenance_item] NVARCHAR(500) NOT NULL,
        [maintenance_cost] DECIMAL(12,0) NOT NULL,
        [maintenance_start_date] DATE NOT NULL,
        [maintenance_complete_date] DATE NOT NULL,
        [order_delivery_date] DATE NOT NULL,
        [total_amount] DECIMAL(12,0) NOT NULL,
        [deposit_amount] DECIMAL(12,0) NOT NULL,
        [payment_method] VARCHAR(30) NOT NULL,
        [seller_type] VARCHAR(20) NULL,
        [seller_name] NVARCHAR(100) NOT NULL,
        [acquisition_source_code] VARCHAR(30) NULL,
        [commission_amount] DECIMAL(12,0) NOT NULL
    );

    INSERT INTO #case_context
    (
        [case_code],
        [opportunity_id],
        [quoted_amount],
        [customer_id],
        [salesperson_id],
        [vehicle_id],
        [procurement_date],
        [purchase_price],
        [maintenance_item],
        [maintenance_cost],
        [maintenance_start_date],
        [maintenance_complete_date],
        [order_delivery_date],
        [total_amount],
        [deposit_amount],
        [payment_method],
        [seller_type],
        [seller_name],
        [acquisition_source_code],
        [commission_amount]
    )
    SELECT
        seed.[case_code],
        opportunity.[opportunity_id],
        opportunity.[quoted_amount],
        customer.[customer_id],
        salesperson.[salesperson_id],
        vehicle.[vehicle_id],
        seed.[procurement_date],
        seed.[purchase_price],
        seed.[maintenance_item],
        seed.[maintenance_cost],
        seed.[maintenance_start_date],
        seed.[maintenance_complete_date],
        seed.[order_delivery_date],
        seed.[total_amount],
        seed.[deposit_amount],
        seed.[payment_method],
        seed.[seller_type],
        seed.[seller_name],
        seed.[acquisition_source_code],
        seed.[commission_amount]
    FROM @case_seed seed
    INNER JOIN [dbo].[customers] customer
            ON customer.[customer_national_id] = seed.[customer_national_id]
    INNER JOIN [dbo].[salespersons] salesperson
            ON salesperson.[salesperson_id] = seed.[salesperson_id]
    INNER JOIN [dbo].[vehicles] vehicle
            ON vehicle.[vehicle_id] = seed.[expected_vehicle_id]
           AND vehicle.[license_plate] = seed.[license_plate]
           AND vehicle.[vin] = seed.[vin]
    CROSS APPLY
    (
        SELECT TOP (1)
            opportunity_source.[opportunity_id],
            opportunity_source.[quoted_amount]
        FROM [dbo].[sales_opportunities] opportunity_source
        WHERE opportunity_source.[opportunity_id] = seed.[preferred_opportunity_id]
          AND opportunity_source.[customer_id] = customer.[customer_id]
          AND opportunity_source.[salesperson_id] = salesperson.[salesperson_id]
          AND opportunity_source.[status_code] = 'won'
          AND opportunity_source.[stage_code] = 'dealCompleted'
        ORDER BY
            opportunity_source.[completed_at] DESC,
            opportunity_source.[opportunity_id] DESC
    ) opportunity;

    /* vehicles.purchase_price 是收車價格的唯一查詢來源。
       成交案例若有明確成本，先同步回車籍，再建立採購流程資料。 */
    UPDATE vehicle
    SET vehicle.[purchase_price] = context.[purchase_price],
        vehicle.[updated_at] = SYSDATETIME()
    FROM [dbo].[vehicles] vehicle
    INNER JOIN #case_context context
            ON context.[vehicle_id] = vehicle.[vehicle_id];

    IF (SELECT COUNT(*) FROM #case_context) <> 3
    BEGIN
        THROW 54011, N'Seed 中止：OPP012、OPP035、OPP036 無法完整映射成交商機、客戶、業務與車籍。', 1;
    END;

    IF EXISTS
    (
        SELECT 1
        FROM #case_context
        WHERE [quoted_amount] <= 0
           OR [total_amount] <= 0
           OR [purchase_price] <= 0
           OR [maintenance_cost] <= 0
           OR [commission_amount] < 0
           OR [deposit_amount] < 0
           OR [deposit_amount] > [total_amount]
           OR [purchase_price] + [maintenance_cost] >= [total_amount]
    )
    BEGIN
        THROW 54012, N'Seed 中止：報價、訂單成交價、採購成本、整備成本、訂金或佣金資料不符合規則。', 1;
    END;

    /* ------------------------------------------------------------------------
       4. 採購案件、帳務專用整備紀錄與成交訂單
       ------------------------------------------------------------------------ */
    INSERT INTO [dbo].[procurements]
    (
        [vehicle_id],
        [procurement_date],
        [purchase_price],
        [buyer_employee_id],
        [seller_type],
        [seller_name],
        [seller_id_number],
        [acquisition_source_code],
        [is_trade_in],
        [trade_in_amount],
        [procurement_status],
        [approved_by_employee_id],
        [approved_at],
        [completed_at],
        [note],
        [created_at],
        [updated_at]
    )
    SELECT
        context.[vehicle_id],
        context.[procurement_date],
        context.[purchase_price],
        @procurement_employee_id,
        context.[seller_type],
        context.[seller_name],
        NULL,
        context.[acquisition_source_code],
        0,
        0,
        'COMPLETED',
        @finance_employee_id,
        CAST(DATEADD(DAY, -1, context.[procurement_date]) AS DATETIME2(0)),
        CAST(context.[procurement_date] AS DATETIME2(0)),
        CONVERT(NVARCHAR(500), N'由 ' + context.[opportunity_id] + N' Demo 成交鏈建立採購案件'),
        CAST(context.[procurement_date] AS DATETIME2(0)),
        CAST(context.[procurement_date] AS DATETIME2(0))
    FROM #case_context context
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM [dbo].[procurements] procurement
        WHERE procurement.[vehicle_id] = context.[vehicle_id]
    );

    /*
       前一區段已為其餘 23 輛車建立一般整備紀錄。
       下列 3 筆同時作為成交案例整備成本與帳務來源，
       完成後 26 輛車各有且僅有 1 筆整備紀錄。
    */
    INSERT INTO [dbo].[vehicle_maintenance]
    (
        [vehicle_id],
        [vendor_name],
        [item_description],
        [cost],
        [start_date],
        [completion_date],
        [maintenance_status],
        [created_at],
        [updated_at]
    )
    SELECT
        context.[vehicle_id],
        N'智富合作保修廠',
        context.[maintenance_item],
        context.[maintenance_cost],
        context.[maintenance_start_date],
        context.[maintenance_complete_date],
        'COMPLETED',
        CAST(context.[maintenance_start_date] AS DATETIME2(0)),
        CAST(context.[maintenance_complete_date] AS DATETIME2(0))
    FROM #case_context context
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM [dbo].[vehicle_maintenance] maintenance
        WHERE maintenance.[vehicle_id] = context.[vehicle_id]
          AND maintenance.[item_description] = context.[maintenance_item]
          AND maintenance.[start_date] = context.[maintenance_start_date]
    );

    INSERT INTO [dbo].[orders]
    (
        [customer_id],
        [vehicle_id],
        [salesperson_id],
        [total_amount],
        [deposit_amount],
        [payment_method],
        [order_status],
        [delivery_date],
        [note],
        [created_at],
        [updated_at]
    )
    SELECT
        context.[customer_id],
        context.[vehicle_id],
        context.[salesperson_id],
        context.[total_amount],
        context.[deposit_amount],
        context.[payment_method],
        'COMPLETED',
        context.[order_delivery_date],
        CONVERT(VARCHAR(500), N'由 ' + context.[opportunity_id] + N' won 商機建立成交訂單'),
        CAST(context.[order_delivery_date] AS DATETIME),
        CAST(context.[order_delivery_date] AS DATETIME)
    FROM #case_context context
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM [dbo].[orders] sales_order
        WHERE sales_order.[vehicle_id] = context.[vehicle_id]
    );

    UPDATE vehicle
    SET
        vehicle.[current_status] = 'SOLD',
        vehicle.[updated_at] = CAST(context.[order_delivery_date] AS DATETIME)
    FROM [dbo].[vehicles] vehicle
    INNER JOIN #case_context context
            ON context.[vehicle_id] = vehicle.[vehicle_id];

    /* ------------------------------------------------------------------------
       5. 帳務主檔與流水
       ------------------------------------------------------------------------ */
    DECLARE @sales_confirmed_status_id TINYINT =
    (
        SELECT TOP (1) [accounting_status_id]
        FROM [dbo].[accounting_statuses]
        WHERE [status_code] = 'CONFIRMED'
          AND [accounting_scope] = 'SALES'
    );

    DECLARE @purchase_confirmed_status_id TINYINT =
    (
        SELECT TOP (1) [accounting_status_id]
        FROM [dbo].[accounting_statuses]
        WHERE [status_code] = 'CONFIRMED'
          AND [accounting_scope] = 'PURCHASE'
    );

    IF @sales_confirmed_status_id IS NULL
       OR @purchase_confirmed_status_id IS NULL
    BEGIN
        THROW 54013, N'Seed 中止：缺少 SALES/PURCHASE 的 CONFIRMED 帳務狀態。', 1;
    END;

    /* 5-1. 車輛採購應付帳務 */
    INSERT INTO [dbo].[accounting_purchases]
    (
        [accounting_scope],
        [source_type],
        [procurement_id],
        [maintenance_id],
        [accounting_status_id],
        [transaction_date],
        [handled_by_employee_id],
        [reviewed_by_employee_id],
        [reviewed_at],
        [billing_date],
        [due_date],
        [note],
        [created_by_user_id],
        [created_at],
        [updated_at]
    )
    SELECT
        'PURCHASE',
        'PROCUREMENT',
        procurement.[procurement_id],
        NULL,
        @purchase_confirmed_status_id,
        context.[procurement_date],
        @finance_employee_id,
        @finance_employee_id,
        CAST(context.[procurement_date] AS DATETIME2(0)),
        context.[procurement_date],
        DATEADD(DAY, 7, context.[procurement_date]),
        CONVERT(NVARCHAR(500), N'車輛採購應付：' + context.[opportunity_id]),
        @created_by_user_id,
        CAST(context.[procurement_date] AS DATETIME2(0)),
        CAST(context.[procurement_date] AS DATETIME2(0))
    FROM #case_context context
    INNER JOIN [dbo].[procurements] procurement
            ON procurement.[vehicle_id] = context.[vehicle_id]
    WHERE procurement.[procurement_status] = 'COMPLETED'
      AND NOT EXISTS
      (
          SELECT 1
          FROM [dbo].[accounting_purchases] accounting_purchase
          WHERE accounting_purchase.[source_type] = 'PROCUREMENT'
            AND accounting_purchase.[procurement_id] = procurement.[procurement_id]
      );

    /* 5-2. 整備應付帳務 */
    INSERT INTO [dbo].[accounting_purchases]
    (
        [accounting_scope],
        [source_type],
        [procurement_id],
        [maintenance_id],
        [accounting_status_id],
        [transaction_date],
        [handled_by_employee_id],
        [reviewed_by_employee_id],
        [reviewed_at],
        [billing_date],
        [due_date],
        [note],
        [created_by_user_id],
        [created_at],
        [updated_at]
    )
    SELECT
        'PURCHASE',
        'MAINTENANCE',
        NULL,
        maintenance.[maintenance_id],
        @purchase_confirmed_status_id,
        context.[maintenance_complete_date],
        @finance_employee_id,
        @finance_employee_id,
        CAST(context.[maintenance_complete_date] AS DATETIME2(0)),
        context.[maintenance_complete_date],
        DATEADD(DAY, 7, context.[maintenance_complete_date]),
        CONVERT(NVARCHAR(500), N'車輛整備應付：' + context.[opportunity_id]),
        @created_by_user_id,
        CAST(context.[maintenance_complete_date] AS DATETIME2(0)),
        CAST(context.[maintenance_complete_date] AS DATETIME2(0))
    FROM #case_context context
    INNER JOIN [dbo].[vehicle_maintenance] maintenance
            ON maintenance.[vehicle_id] = context.[vehicle_id]
           AND maintenance.[item_description] = context.[maintenance_item]
           AND maintenance.[start_date] = context.[maintenance_start_date]
    WHERE maintenance.[maintenance_status] = 'COMPLETED'
      AND NOT EXISTS
      (
          SELECT 1
          FROM [dbo].[accounting_purchases] accounting_purchase
          WHERE accounting_purchase.[source_type] = 'MAINTENANCE'
            AND accounting_purchase.[maintenance_id] = maintenance.[maintenance_id]
      );

    /* 5-3. 採購/整備應付認列 */
    INSERT INTO [dbo].[accounting_purchase_entries]
    (
        [accounting_purchase_pk],
        [entry_scope],
        [entry_type_code],
        [entry_date],
        [amount],
        [payment_method_code],
        [reference_no],
        [is_voided],
        [voided_by_user_id],
        [voided_at],
        [void_reason],
        [note],
        [created_by_user_id],
        [created_at]
    )
    SELECT
        accounting_purchase.[accounting_purchase_pk],
        'PURCHASE',
        'PURCHASE_PAYABLE',
        accounting_purchase.[transaction_date],
        CASE
            WHEN accounting_purchase.[source_type] = 'PROCUREMENT'
                THEN procurement.[purchase_price]
            WHEN accounting_purchase.[source_type] = 'MAINTENANCE'
                THEN maintenance.[cost]
        END,
        NULL,
        accounting_purchase.[accounting_purchase_id] + '-PAYABLE',
        0,
        NULL,
        NULL,
        NULL,
        N'應付認列',
        @created_by_user_id,
        CAST(accounting_purchase.[transaction_date] AS DATETIME2(0))
    FROM [dbo].[accounting_purchases] accounting_purchase
    LEFT JOIN [dbo].[procurements] procurement
           ON procurement.[procurement_id] = accounting_purchase.[procurement_id]
    LEFT JOIN [dbo].[vehicle_maintenance] maintenance
           ON maintenance.[maintenance_id] = accounting_purchase.[maintenance_id]
    WHERE
        (
            procurement.[vehicle_id] IN
            (
                SELECT [vehicle_id]
                FROM #case_context
            )
            OR maintenance.[vehicle_id] IN
            (
                SELECT [vehicle_id]
                FROM #case_context
            )
        )
      AND NOT EXISTS
      (
          SELECT 1
          FROM [dbo].[accounting_purchase_entries] entry
          WHERE entry.[accounting_purchase_pk] = accounting_purchase.[accounting_purchase_pk]
            AND entry.[entry_scope] = 'PURCHASE'
            AND entry.[entry_type_code] = 'PURCHASE_PAYABLE'
            AND entry.[is_voided] = 0
      );

    /* 5-4. 採購/整備實際付款 */
    INSERT INTO [dbo].[accounting_purchase_entries]
    (
        [accounting_purchase_pk],
        [entry_scope],
        [entry_type_code],
        [entry_date],
        [amount],
        [payment_method_code],
        [reference_no],
        [is_voided],
        [voided_by_user_id],
        [voided_at],
        [void_reason],
        [note],
        [created_by_user_id],
        [created_at]
    )
    SELECT
        accounting_purchase.[accounting_purchase_pk],
        'PURCHASE',
        'PURCHASE_PAYMENT',
        DATEADD(DAY, 1, accounting_purchase.[transaction_date]),
        CASE
            WHEN accounting_purchase.[source_type] = 'PROCUREMENT'
                THEN procurement.[purchase_price]
            WHEN accounting_purchase.[source_type] = 'MAINTENANCE'
                THEN maintenance.[cost]
        END,
        'BANK_TRANSFER',
        accounting_purchase.[accounting_purchase_id] + '-PAYMENT',
        0,
        NULL,
        NULL,
        NULL,
        N'銀行匯款付款完成',
        @created_by_user_id,
        CAST(DATEADD(DAY, 1, accounting_purchase.[transaction_date]) AS DATETIME2(0))
    FROM [dbo].[accounting_purchases] accounting_purchase
    LEFT JOIN [dbo].[procurements] procurement
           ON procurement.[procurement_id] = accounting_purchase.[procurement_id]
    LEFT JOIN [dbo].[vehicle_maintenance] maintenance
           ON maintenance.[maintenance_id] = accounting_purchase.[maintenance_id]
    WHERE
        (
            procurement.[vehicle_id] IN
            (
                SELECT [vehicle_id]
                FROM #case_context
            )
            OR maintenance.[vehicle_id] IN
            (
                SELECT [vehicle_id]
                FROM #case_context
            )
        )
      AND NOT EXISTS
      (
          SELECT 1
          FROM [dbo].[accounting_purchase_entries] entry
          WHERE entry.[accounting_purchase_pk] = accounting_purchase.[accounting_purchase_pk]
            AND entry.[entry_scope] = 'PURCHASE'
            AND entry.[entry_type_code] = 'PURCHASE_PAYMENT'
            AND entry.[is_voided] = 0
      );

    /* 5-5. 銷售帳務 */
    INSERT INTO [dbo].[accounting_sales]
    (
        [order_id],
        [accounting_scope],
        [source_type],
        [accounting_status_id],
        [transaction_date],
        [handled_by_employee_id],
        [reviewed_by_employee_id],
        [reviewed_at],
        [reason],
        [note],
        [invoice_number],
        [billing_date],
        [due_date],
        [created_by_user_id],
        [created_at],
        [updated_at]
    )
    SELECT
        sales_order.[order_id],
        'SALES',
        'VEHICLE_SALE',
        @sales_confirmed_status_id,
        context.[order_delivery_date],
        @finance_employee_id,
        @finance_employee_id,
        CAST(context.[order_delivery_date] AS DATETIME2(0)),
        NULL,
        CONVERT(NVARCHAR(500), N'成交收入來源：' + context.[opportunity_id]),
        'INV-' + sales_order.[order_id],
        context.[order_delivery_date],
        DATEADD(DAY, 7, context.[order_delivery_date]),
        @created_by_user_id,
        CAST(context.[order_delivery_date] AS DATETIME2(0)),
        CAST(context.[order_delivery_date] AS DATETIME2(0))
    FROM #case_context context
    INNER JOIN [dbo].[orders] sales_order
            ON sales_order.[vehicle_id] = context.[vehicle_id]
    WHERE sales_order.[order_status] = 'COMPLETED'
      AND NOT EXISTS
      (
          SELECT 1
          FROM [dbo].[accounting_sales] accounting_sale
          WHERE accounting_sale.[order_id] = sales_order.[order_id]
      );

    /* 5-6. 銷售收入認列 */
    INSERT INTO [dbo].[accounting_sales_entries]
    (
        [accounting_sales_pk],
        [entry_scope],
        [entry_type_code],
        [entry_date],
        [amount],
        [payment_method_code],
        [reference_no],
        [is_voided],
        [voided_by_user_id],
        [voided_at],
        [void_reason],
        [note],
        [created_by_user_id],
        [created_at]
    )
    SELECT
        accounting_sale.[accounting_sales_pk],
        'SALES',
        'SALES_REVENUE',
        context.[order_delivery_date],
        sales_order.[total_amount],
        NULL,
        accounting_sale.[accounting_sales_id] + '-REVENUE',
        0,
        NULL,
        NULL,
        NULL,
        N'車輛成交收入認列',
        @created_by_user_id,
        CAST(context.[order_delivery_date] AS DATETIME2(0))
    FROM #case_context context
    INNER JOIN [dbo].[orders] sales_order
            ON sales_order.[vehicle_id] = context.[vehicle_id]
    INNER JOIN [dbo].[accounting_sales] accounting_sale
            ON accounting_sale.[order_id] = sales_order.[order_id]
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM [dbo].[accounting_sales_entries] entry
        WHERE entry.[accounting_sales_pk] = accounting_sale.[accounting_sales_pk]
          AND entry.[entry_scope] = 'SALES'
          AND entry.[entry_type_code] = 'SALES_REVENUE'
          AND entry.[is_voided] = 0
    );

    /* 5-7. 銷售實際收款 */
    INSERT INTO [dbo].[accounting_sales_entries]
    (
        [accounting_sales_pk],
        [entry_scope],
        [entry_type_code],
        [entry_date],
        [amount],
        [payment_method_code],
        [reference_no],
        [is_voided],
        [voided_by_user_id],
        [voided_at],
        [void_reason],
        [note],
        [created_by_user_id],
        [created_at]
    )
    SELECT
        accounting_sale.[accounting_sales_pk],
        'SALES',
        'SALES_RECEIPT',
        DATEADD(DAY, 1, context.[order_delivery_date]),
        sales_order.[total_amount],
        sales_order.[payment_method],
        accounting_sale.[accounting_sales_id] + '-RECEIPT',
        0,
        NULL,
        NULL,
        NULL,
        N'成交款項全額收訖',
        @created_by_user_id,
        CAST(DATEADD(DAY, 1, context.[order_delivery_date]) AS DATETIME2(0))
    FROM #case_context context
    INNER JOIN [dbo].[orders] sales_order
            ON sales_order.[vehicle_id] = context.[vehicle_id]
    INNER JOIN [dbo].[accounting_sales] accounting_sale
            ON accounting_sale.[order_id] = sales_order.[order_id]
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM [dbo].[accounting_sales_entries] entry
        WHERE entry.[accounting_sales_pk] = accounting_sale.[accounting_sales_pk]
          AND entry.[entry_scope] = 'SALES'
          AND entry.[entry_type_code] = 'SALES_RECEIPT'
          AND entry.[is_voided] = 0
    );

    /* 5-8. 業務佣金 */
    INSERT INTO [dbo].[sales_commissions]
    (
        [accounting_sales_pk],
        [salesperson_id],
        [commission_amount],
        [commission_status],
        [is_voided],
        [voided_by_user_id],
        [voided_at],
        [void_reason],
        [calculated_at],
        [approved_by_employee_id],
        [approved_at],
        [paid_at],
        [note],
        [created_by_user_id],
        [created_at],
        [updated_at]
    )
    SELECT
        accounting_sale.[accounting_sales_pk],
        context.[salesperson_id],
        context.[commission_amount],
        'APPROVED',
        0,
        NULL,
        NULL,
        NULL,
        context.[order_delivery_date],
        @finance_employee_id,
        CAST(context.[order_delivery_date] AS DATETIME2(0)),
        NULL,
        N'成交佣金，尚未付款',
        @created_by_user_id,
        CAST(context.[order_delivery_date] AS DATETIME2(0)),
        CAST(context.[order_delivery_date] AS DATETIME2(0))
    FROM #case_context context
    INNER JOIN [dbo].[orders] sales_order
            ON sales_order.[vehicle_id] = context.[vehicle_id]
    INNER JOIN [dbo].[accounting_sales] accounting_sale
            ON accounting_sale.[order_id] = sales_order.[order_id]
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM [dbo].[sales_commissions] commission
        WHERE commission.[accounting_sales_pk] = accounting_sale.[accounting_sales_pk]
          AND commission.[salesperson_id] = context.[salesperson_id]
          AND commission.[is_voided] = 0
    );

    /* ------------------------------------------------------------------------
       6. 完整驗證
       ------------------------------------------------------------------------ */

    /* 6-1. 採購案件內容必須與 Seed 一致 */
    IF EXISTS
    (
        SELECT 1
        FROM #case_context context
        LEFT JOIN [dbo].[procurements] procurement
               ON procurement.[vehicle_id] = context.[vehicle_id]
        WHERE procurement.[procurement_id] IS NULL
           OR procurement.[procurement_status] <> 'COMPLETED'
           OR procurement.[buyer_employee_id] <> @procurement_employee_id
           OR procurement.[approved_by_employee_id] <> @finance_employee_id
           OR ABS(procurement.[purchase_price] - context.[purchase_price]) > 0
    )
    BEGIN
        THROW 54014, N'Seed 驗證失敗：採購案件缺漏或內容與 Seed 不一致。', 1;
    END;

    /* 6-2. 整備紀錄內容必須與 Seed 一致 */
    IF EXISTS
    (
        SELECT 1
        FROM #case_context context
        LEFT JOIN [dbo].[vehicle_maintenance] maintenance
               ON maintenance.[vehicle_id] = context.[vehicle_id]
              AND maintenance.[item_description] = context.[maintenance_item]
              AND maintenance.[start_date] = context.[maintenance_start_date]
        WHERE maintenance.[maintenance_id] IS NULL
           OR maintenance.[maintenance_status] <> 'COMPLETED'
           OR ABS(maintenance.[cost] - context.[maintenance_cost]) > 0
    )
    BEGIN
        THROW 54015, N'Seed 驗證失敗：整備紀錄缺漏或成本不一致。', 1;
    END;

    /* 6-3. 訂單關聯與成交資訊 */
    IF EXISTS
    (
        SELECT 1
        FROM #case_context context
        LEFT JOIN [dbo].[orders] sales_order
               ON sales_order.[vehicle_id] = context.[vehicle_id]
        WHERE sales_order.[order_id] IS NULL
           OR sales_order.[customer_id] <> context.[customer_id]
           OR sales_order.[salesperson_id] <> context.[salesperson_id]
           OR sales_order.[order_status] <> 'COMPLETED'
           OR sales_order.[delivery_date] <> context.[order_delivery_date]
           OR sales_order.[payment_method] <> context.[payment_method]
           OR ABS(sales_order.[total_amount] - context.[total_amount]) > 0
           OR ABS(sales_order.[deposit_amount] - context.[deposit_amount]) > 0
    )
    BEGIN
        THROW 54016, N'Seed 驗證失敗：成交訂單關聯、成交金額或訂金內容不一致。', 1;
    END;

    /* 6-4. 車輛成交後必須為 SOLD */
    IF EXISTS
    (
        SELECT 1
        FROM #case_context context
        INNER JOIN [dbo].[vehicles] vehicle
                ON vehicle.[vehicle_id] = context.[vehicle_id]
        WHERE vehicle.[current_status] <> 'SOLD'
    )
    BEGIN
        THROW 54017, N'Seed 驗證失敗：成交車輛未更新為 SOLD。', 1;
    END;

    /* 6-5. 每輛車應有兩筆採購帳務：PROCUREMENT + MAINTENANCE */
    IF
    (
        SELECT COUNT(*)
        FROM [dbo].[accounting_purchases] accounting_purchase
        LEFT JOIN [dbo].[procurements] procurement
               ON procurement.[procurement_id] = accounting_purchase.[procurement_id]
        LEFT JOIN [dbo].[vehicle_maintenance] maintenance
               ON maintenance.[maintenance_id] = accounting_purchase.[maintenance_id]
        WHERE COALESCE(procurement.[vehicle_id], maintenance.[vehicle_id]) IN
        (
            SELECT [vehicle_id]
            FROM #case_context
        )
    ) <> 6
    BEGIN
        THROW 54018, N'Seed 驗證失敗：三輛成交車應產生 6 筆採購/整備帳務。', 1;
    END;

    /* 6-6. 六筆採購帳務各有應付認列與實際付款 */
    IF
    (
        SELECT COUNT(*)
        FROM [dbo].[accounting_purchase_entries] entry
        INNER JOIN [dbo].[accounting_purchases] accounting_purchase
                ON accounting_purchase.[accounting_purchase_pk] = entry.[accounting_purchase_pk]
        LEFT JOIN [dbo].[procurements] procurement
               ON procurement.[procurement_id] = accounting_purchase.[procurement_id]
        LEFT JOIN [dbo].[vehicle_maintenance] maintenance
               ON maintenance.[maintenance_id] = accounting_purchase.[maintenance_id]
        WHERE COALESCE(procurement.[vehicle_id], maintenance.[vehicle_id]) IN
        (
            SELECT [vehicle_id]
            FROM #case_context
        )
          AND entry.[is_voided] = 0
          AND entry.[entry_type_code] IN ('PURCHASE_PAYABLE', 'PURCHASE_PAYMENT')
    ) <> 12
    BEGIN
        THROW 54019, N'Seed 驗證失敗：採購帳務有效 Entry 應為 12 筆。', 1;
    END;

    /* 6-7. 三筆銷售帳務各有收入認列與實際收款 */
    IF
    (
        SELECT COUNT(*)
        FROM [dbo].[accounting_sales] accounting_sale
        INNER JOIN [dbo].[orders] sales_order
                ON sales_order.[order_id] = accounting_sale.[order_id]
        WHERE sales_order.[vehicle_id] IN
        (
            SELECT [vehicle_id]
            FROM #case_context
        )
    ) <> 3
    BEGIN
        THROW 54020, N'Seed 驗證失敗：銷售帳務應為 3 筆。', 1;
    END;

    IF
    (
        SELECT COUNT(*)
        FROM [dbo].[accounting_sales_entries] entry
        INNER JOIN [dbo].[accounting_sales] accounting_sale
                ON accounting_sale.[accounting_sales_pk] = entry.[accounting_sales_pk]
        INNER JOIN [dbo].[orders] sales_order
                ON sales_order.[order_id] = accounting_sale.[order_id]
        WHERE sales_order.[vehicle_id] IN
        (
            SELECT [vehicle_id]
            FROM #case_context
        )
          AND entry.[is_voided] = 0
          AND entry.[entry_type_code] IN ('SALES_REVENUE', 'SALES_RECEIPT')
    ) <> 6
    BEGIN
        THROW 54021, N'Seed 驗證失敗：銷售帳務有效 Entry 應為 6 筆。', 1;
    END;

    /* 6-8. 三筆有效佣金 */
    IF
    (
        SELECT COUNT(*)
        FROM [dbo].[sales_commissions] commission
        INNER JOIN [dbo].[accounting_sales] accounting_sale
                ON accounting_sale.[accounting_sales_pk] = commission.[accounting_sales_pk]
        INNER JOIN [dbo].[orders] sales_order
                ON sales_order.[order_id] = accounting_sale.[order_id]
        WHERE sales_order.[vehicle_id] IN
        (
            SELECT [vehicle_id]
            FROM #case_context
        )
          AND commission.[is_voided] = 0
    ) <> 3
    BEGIN
        THROW 54022, N'Seed 驗證失敗：有效業務佣金應為 3 筆。', 1;
    END;

    /* 6-9. View 毛利、貢獻利益及收款狀態 */
    IF EXISTS
    (
        SELECT 1
        FROM #case_context context
        INNER JOIN [dbo].[orders] sales_order
                ON sales_order.[vehicle_id] = context.[vehicle_id]
        INNER JOIN [dbo].[vw_sales_accounting_summary_v3] summary
                ON summary.[order_id] = sales_order.[order_id]
        WHERE ABS
              (
                  summary.[recognized_revenue]
                  - sales_order.[total_amount]
              ) > 0
           OR ABS
              (
                  summary.[gross_profit]
                  - (
                        sales_order.[total_amount]
                        - context.[purchase_price]
                        - context.[maintenance_cost]
                    )
              ) > 0
           OR ABS
              (
                  summary.[contribution_profit]
                  - (
                        sales_order.[total_amount]
                        - context.[purchase_price]
                        - context.[maintenance_cost]
                        - context.[commission_amount]
                    )
              ) > 0
           OR summary.[payment_status] <> 'PAID'
    )
    BEGIN
        THROW 54023, N'Seed 驗證失敗：銷售 View 的收入、毛利、貢獻利益或收款狀態不一致。', 1;
    END;

    /* 6-10. 採購 View 應付與付款狀態 */
    IF EXISTS
    (
        SELECT 1
        FROM [dbo].[vw_purchase_accounting_summary_v3] summary
        WHERE summary.[vehicle_id] IN
        (
            SELECT [vehicle_id]
            FROM #case_context
        )
          AND
          (
              ABS(summary.[payable_amount] - summary.[net_cash_paid]) > 0
              OR summary.[payment_status] <> 'PAID'
          )
    )
    BEGIN
        THROW 54024, N'Seed 驗證失敗：採購 View 的應付金額、淨付款或付款狀態不一致。', 1;
    END;

    /* 6-11. Ledger 必須回傳六筆銷售流水 */
    IF
    (
        SELECT COUNT(*)
        FROM [dbo].[vw_sales_accounting_ledger_v3] ledger
        INNER JOIN [dbo].[orders] sales_order
                ON sales_order.[order_id] = ledger.[order_id]
        WHERE sales_order.[vehicle_id] IN
        (
            SELECT [vehicle_id]
            FROM #case_context
        )
    ) <> 6
    BEGIN
        THROW 54025, N'Seed 驗證失敗：銷售 Ledger 應為 6 筆。', 1;
    END;

    /* 6-12. 整合 Seed 最終車籍與整備覆蓋驗證 */
    IF (SELECT COUNT(*) FROM [dbo].[vehicles]) <> 26
    BEGIN
        THROW 54030, N'Seed 驗證失敗：整合 Seed 最終應有 26 輛車。', 1;
    END;

    IF (SELECT COUNT(*) FROM [dbo].[vehicle_maintenance]) <> 26
    BEGIN
        THROW 54031, N'Seed 驗證失敗：整合 Seed 最終應有 26 筆整備紀錄。', 1;
    END;

    IF EXISTS
    (
        SELECT 1
        FROM [dbo].[vehicles] vehicle
        LEFT JOIN [dbo].[vehicle_maintenance] maintenance
               ON maintenance.[vehicle_id] = vehicle.[vehicle_id]
        GROUP BY vehicle.[vehicle_id]
        HAVING COUNT(maintenance.[maintenance_id]) <> 1
    )
    BEGIN
        THROW 54032, N'Seed 驗證失敗：每一輛 Demo 車都必須有且僅有 1 筆整備紀錄。', 1;
    END;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
    BEGIN
        ROLLBACK TRANSACTION;
    END;

    THROW;
END CATCH;
GO

/* ============================================================================
   執行結果與 API 對照查詢
   ============================================================================ */

SELECT
    vehicle.[vehicle_id],
    vehicle.[brand],
    vehicle.[model_name],
    vehicle.[suggested_price],
    procurement.[purchase_price],
    sales_order.[total_amount] AS [order_total_amount]
FROM [dbo].[vehicles] AS vehicle
LEFT JOIN [dbo].[procurements] AS procurement
       ON procurement.[vehicle_id] = vehicle.[vehicle_id]
LEFT JOIN [dbo].[orders] AS sales_order
       ON sales_order.[vehicle_id] = vehicle.[vehicle_id]
WHERE vehicle.[vehicle_id] IN ('VEH014', 'VEH019', 'VEH026')
ORDER BY vehicle.[vehicle_id];
GO

SELECT
    'procurements' AS [table_name],
    COUNT(*) AS [row_count]
FROM [dbo].[procurements]
UNION ALL
SELECT 'vehicle_maintenance_total', COUNT(*) FROM [dbo].[vehicle_maintenance]
UNION ALL
SELECT
    'vehicle_maintenance_accounting_cases',
    COUNT(*)
FROM [dbo].[vehicle_maintenance] AS maintenance
WHERE EXISTS
(
    SELECT 1
    FROM [dbo].[vehicles] AS vehicle
    WHERE vehicle.[vehicle_id] = maintenance.[vehicle_id]
      AND vehicle.[vehicle_id] IN ('VEH014', 'VEH019', 'VEH026')
)
  AND maintenance.[item_description] IN
  (
      N'全車油水保養、外觀美容與交車檢查',
      N'輪胎更新、煞車耗材更換與交車美容',
      N'底盤檢查、例行保養與內裝整理'
  )
UNION ALL
SELECT 'orders', COUNT(*) FROM [dbo].[orders]
UNION ALL
SELECT 'accounting_purchases', COUNT(*) FROM [dbo].[accounting_purchases]
UNION ALL
SELECT 'accounting_purchase_entries', COUNT(*) FROM [dbo].[accounting_purchase_entries]
UNION ALL
SELECT 'accounting_sales', COUNT(*) FROM [dbo].[accounting_sales]
UNION ALL
SELECT 'accounting_sales_entries', COUNT(*) FROM [dbo].[accounting_sales_entries]
UNION ALL
SELECT 'sales_commissions', COUNT(*) FROM [dbo].[sales_commissions];
GO

SELECT
    vehicle.[vehicle_id],
    vehicle.[brand],
    vehicle.[model_name],
    vehicle.[current_status],
    maintenance.[maintenance_id],
    maintenance.[maintenance_status],
    maintenance.[item_description],
    maintenance.[cost],
    maintenance.[start_date],
    maintenance.[completion_date]
FROM [dbo].[vehicles] AS vehicle
INNER JOIN [dbo].[vehicle_maintenance] AS maintenance
        ON maintenance.[vehicle_id] = vehicle.[vehicle_id]
ORDER BY vehicle.[vehicle_id];
GO

SELECT
    [procurement_id],
    [vehicle_id],
    [procurement_date],
    [purchase_price],
    [buyer_employee_id],
    [seller_type],
    [seller_name],
    [acquisition_source_code],
    [procurement_status],
    [approved_by_employee_id],
    [approved_at],
    [completed_at]
FROM [dbo].[procurements]
WHERE [vehicle_id] IN ('VEH014', 'VEH019', 'VEH026')
ORDER BY [procurement_id];
GO

SELECT
    [order_id],
    [customer_id],
    [vehicle_id],
    [salesperson_id],
    [total_amount],
    [deposit_amount],
    [payment_method],
    [order_status],
    [delivery_date]
FROM [dbo].[orders]
WHERE [vehicle_id] IN ('VEH014', 'VEH019', 'VEH026')
ORDER BY [order_id];
GO

SELECT
    [accounting_purchase_id],
    [source_type],
    [accounting_status],
    [transaction_date],
    [procurement_id],
    [maintenance_id],
    [vehicle_id],
    [plate],
    [brand],
    [model],
    [handled_by_employee_id],
    [handled_by_employee_name],
    [payable_amount],
    [total_payments],
    [net_cash_paid],
    [payment_status]
FROM [dbo].[vw_purchase_accounting_summary_v3]
WHERE [vehicle_id] IN ('VEH014', 'VEH019', 'VEH026')
ORDER BY
    [vehicle_id],
    [source_type];
GO

SELECT
    [accounting_sales_id],
    [order_id],
    [source_type],
    [accounting_status],
    [transaction_date],
    [customer_id],
    [customer_name],
    [vehicle_id],
    [plate],
    [brand],
    [model],
    [salesperson_id],
    [salesperson_name],
    [handled_by_employee_id],
    [handled_by_employee_name],
    [recognized_revenue],
    [total_cash_receipts],
    [net_cash_received],
    [acquisition_cost],
    [preparation_cost],
    [commission_amount],
    [gross_profit],
    [gross_margin_rate],
    [contribution_profit],
    [payment_status]
FROM [dbo].[vw_sales_accounting_summary_v3]
WHERE [vehicle_id] IN ('VEH014', 'VEH019', 'VEH026')
ORDER BY [accounting_sales_id];
GO

SELECT
    [accounting_sales_id],
    [order_id],
    [sales_entry_id],
    [entry_date],
    [entry_type_code],
    [entry_type_name],
    [amount],
    [payment_method_code],
    [reference_no],
    [is_voided],
    [cash_delta],
    [revenue_delta],
    [running_net_cash_received],
    [running_recognized_revenue]
FROM [dbo].[vw_sales_accounting_ledger_v3]
WHERE [order_id] IN
(
    SELECT [order_id]
    FROM [dbo].[orders]
    WHERE [vehicle_id] IN ('VEH014', 'VEH019', 'VEH026')
)
ORDER BY
    [accounting_sales_id],
    [entry_date],
    [sales_entry_id];
GO
/*
  CarERP 儀表板 2026-07 Demo Seed
  前置：依序執行 000、010、012、015 V6 Seed。
  本檔只平移既有 V6 Demo 交易日期，並建立一筆部分收款案例。
*/
USE [CarERP];
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;
GO

BEGIN TRANSACTION;

UPDATE dbo.procurements
SET procurement_date = DATEADD(MONTH, 2, procurement_date),
    approved_at = DATEADD(MONTH, 2, approved_at),
    completed_at = DATEADD(MONTH, 2, completed_at),
    updated_at = SYSDATETIME()
WHERE procurement_date >= '2026-05-01'
  AND procurement_date < '2026-06-01';

UPDATE dbo.accounting_sales
SET transaction_date = DATEADD(MONTH, 1, transaction_date),
    billing_date = DATEADD(MONTH, 1, billing_date),
    due_date = DATEADD(MONTH, 1, due_date),
    reviewed_at = DATEADD(MONTH, 1, reviewed_at),
    updated_at = SYSDATETIME()
WHERE transaction_date >= '2026-06-01'
  AND transaction_date < '2026-07-01';

UPDATE dbo.accounting_sales_entries
SET entry_date = DATEADD(MONTH, 1, entry_date)
WHERE entry_date >= '2026-06-01'
  AND entry_date < '2026-07-01';

UPDATE dbo.accounting_purchases
SET transaction_date = DATEADD(MONTH, 2, transaction_date),
    billing_date = DATEADD(MONTH, 2, billing_date),
    due_date = DATEADD(MONTH, 2, due_date),
    reviewed_at = DATEADD(MONTH, 2, reviewed_at),
    updated_at = SYSDATETIME()
WHERE transaction_date >= '2026-05-01'
  AND transaction_date < '2026-06-01';

UPDATE dbo.accounting_purchase_entries
SET entry_date = DATEADD(MONTH, 2, entry_date)
WHERE entry_date >= '2026-05-01'
  AND entry_date < '2026-06-01';

UPDATE dbo.accounting_sales_entries
SET amount = 1000000
WHERE sales_entry_id = 5
  AND entry_type_code = 'SALES_RECEIPT'
  AND amount = 1300000;

UPDATE dbo.vehicles
SET updated_at = GETDATE()
WHERE current_status = 'PREPARING';

COMMIT TRANSACTION;
GO

SELECT
    (SELECT COUNT_BIG(*) FROM dbo.procurements
      WHERE completed_at >= '2026-07-01' AND completed_at < '2026-08-01')
        AS july_completed_procurements,
    (SELECT COUNT_BIG(*) FROM dbo.vw_sales_accounting_summary_v3
      WHERE transaction_date >= '2026-07-01' AND transaction_date < '2026-08-01')
        AS july_accounting_sales,
    (SELECT COUNT_BIG(*) FROM dbo.vehicles WHERE current_status = 'PREPARING')
        AS preparing_vehicles;
GO
/* ============================================================================
   CarERP Full Demo Seed v1 - 擴充資料區段
   注意：本區段由 001_full_demo_seed_v1.sql 內嵌使用，不可單獨作為正式入口。
   ============================================================================ */

USE [CarERP];
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;
GO

BEGIN TRY
    BEGIN TRANSACTION;

    /* ------------------------------------------------------------------------
       A. 前置基準驗證：確保既有 Demo 已完整匯入，避免流水號錯位
       ------------------------------------------------------------------------ */
    IF (SELECT COUNT(*) FROM dbo.salespersons) <> 5
        THROW 55001, N'Full Seed 中止：必須保留 S001～S005 五位業務。', 1;
    IF (SELECT COUNT(*) FROM dbo.customers) <> 56
        THROW 55002, N'Full Seed 中止：基礎客戶應為 56 筆。', 1;
    IF (SELECT COUNT(*) FROM dbo.vehicles) <> 26
        THROW 55003, N'Full Seed 中止：基礎車籍應為 26 筆。', 1;
    IF (SELECT COUNT(*) FROM dbo.orders) <> 3
        THROW 55004, N'Full Seed 中止：基礎成交訂單應為 3 筆。', 1;
    IF EXISTS (SELECT 1 FROM dbo.documents)
        THROW 55005, N'Full Seed 中止：基礎資料不應預先存在文件。', 1;

    DECLARE @procurementEmployeeId VARCHAR(6) =
    (
        SELECT employee_id FROM dbo.employees
        WHERE employee_email = 'procurement.demo@carerp.test'
    );
    DECLARE @financeEmployeeId VARCHAR(6) =
    (
        SELECT employee_id FROM dbo.employees
        WHERE employee_email = 'finance.demo@carerp.test'
    );
    DECLARE @adminEmployeeId VARCHAR(6) =
    (
        SELECT employee_id FROM dbo.employees
        WHERE employee_email = 'admin@carerp.test'
    );
    DECLARE @financeUserId BIGINT =
    (
        SELECT ua.user_id
        FROM dbo.user_accounts ua
        INNER JOIN dbo.employees e ON e.employee_id = ua.employee_id
        WHERE e.employee_email = 'finance.demo@carerp.test'
    );

    IF @procurementEmployeeId IS NULL OR @financeEmployeeId IS NULL
       OR @adminEmployeeId IS NULL OR @financeUserId IS NULL
        THROW 55006, N'Full Seed 中止：管理、採購或財務測試帳號不完整。', 1;

    /* ------------------------------------------------------------------------
       B. 新增 24 位客戶：CUS057～CUS080
       ------------------------------------------------------------------------ */
    CREATE TABLE #new_customer_seed
    (
        seed_order INT NOT NULL PRIMARY KEY,
        customer_name NVARCHAR(50) NOT NULL,
        phone VARCHAR(20) NOT NULL,
        email VARCHAR(100) NOT NULL,
        national_id VARCHAR(10) NOT NULL,
        status_name VARCHAR(50) NOT NULL,
        source_name VARCHAR(50) NOT NULL,
        salesperson_id VARCHAR(6) NOT NULL,
        preferred_model NVARCHAR(100) NOT NULL,
        budget_min DECIMAL(12,0) NOT NULL,
        budget_max DECIMAL(12,0) NOT NULL,
        created_at DATETIME2(0) NOT NULL
    );

    INSERT INTO #new_customer_seed VALUES
    ( 1,N'林冠宇','0911000057','customer057@carerp.test','H100000057','won',   'officialWebsite','S001',N'Toyota RAV4',        700000,1100000,'2026-01-05T09:00:00'),
    ( 2,N'張雅筑','0911000058','customer058@carerp.test','H200000058','won',   'googleSearch',   'S002',N'Honda CR-V',          750000,1150000,'2026-01-08T10:00:00'),
    ( 3,N'陳柏翰','0911000059','customer059@carerp.test','H100000059','won',   'facebook',       'S003',N'Mazda CX-5',         800000,1200000,'2026-01-12T11:00:00'),
    ( 4,N'黃詩涵','0911000060','customer060@carerp.test','H200000060','won',   'instagram',      'S004',N'Lexus UX 250h',      1100000,1500000,'2026-01-16T09:30:00'),
    ( 5,N'吳承恩','0911000061','customer061@carerp.test','H100000061','won',   'lineOfficial',   'S005',N'Ford Kuga',           700000,1050000,'2026-01-20T14:00:00'),
    ( 6,N'劉欣怡','0911000062','customer062@carerp.test','H200000062','won',   'walkIn',         'S001',N'BMW 320i',           1200000,1700000,'2026-02-02T09:00:00'),
    ( 7,N'蔡宗翰','0911000063','customer063@carerp.test','H100000063','won',   'customerReferral','S002',N'Mercedes-Benz C300',1400000,2000000,'2026-02-05T10:00:00'),
    ( 8,N'楊舒婷','0911000064','customer064@carerp.test','H200000064','won',   'event',          'S003',N'Toyota Corolla Cross',650000,950000,'2026-02-09T11:00:00'),
    ( 9,N'許家豪','0911000065','customer065@carerp.test','H100000065','won',   'auto8891',       'S004',N'Hyundai Tucson L',    850000,1250000,'2026-02-12T15:00:00'),
    (10,N'鄭婉如','0911000066','customer066@carerp.test','H200000066','won',   'sumPlatform',    'S005',N'Nissan X-Trail',      600000,950000,'2026-02-18T13:00:00'),
    (11,N'謝明哲','0911000067','customer067@carerp.test','H100000067','won',   'hotPlatform',    'S001',N'Kia Sportage',        850000,1250000,'2026-03-03T09:00:00'),
    (12,N'洪子晴','0911000068','customer068@carerp.test','H200000068','won',   'phoneInquiry',   'S002',N'Mazda Mazda3',        650000,1000000,'2026-03-06T10:00:00'),
    (13,N'邱俊傑','0911000069','customer069@carerp.test','H100000069','won',   'officialWebsite','S003',N'BMW X3',             1500000,2200000,'2026-03-10T11:00:00'),
    (14,N'曾郁庭','0911000070','customer070@carerp.test','H200000070','won',   'googleSearch',   'S004',N'Lexus NX 200',       1200000,1700000,'2026-03-14T09:00:00'),
    (15,N'廖建宏','0911000071','customer071@carerp.test','H100000071','won',   'walkIn',         'S005',N'Honda Civic',         650000,1000000,'2026-03-18T14:00:00'),
    (16,N'賴佩珊','0911000072','customer072@carerp.test','H200000072','won',   'customerReferral','S001',N'Toyota Camry',       600000,1000000,'2026-06-10T10:00:00'),
    (17,N'徐志偉','0911000073','customer073@carerp.test','H100000073','won',   'event',          'S002',N'Ford Focus',          600000,950000,'2026-06-15T11:00:00'),
    (18,N'葉佳蓉','0911000074','customer074@carerp.test','H200000074','active','instagram',      'S003',N'Lexus ES 200',       1000000,1500000,'2026-07-01T09:00:00'),
    (19,N'蘇冠廷','0911000075','customer075@carerp.test','H100000075','active','lineOfficial',   'S004',N'Mercedes-Benz GLC', 1700000,2600000,'2026-07-02T10:00:00'),
    (20,N'羅心瑜','0911000076','customer076@carerp.test','H200000076','active','auto8891',       'S005',N'Toyota Altis',        400000,700000,'2026-07-03T11:00:00'),
    (21,N'高宇辰','0911000077','customer077@carerp.test','H100000077','active','facebook',       'S001',N'Hyundai Venue',       450000,750000,'2026-07-04T13:00:00'),
    (22,N'潘怡君','0911000078','customer078@carerp.test','H200000078','inactive','other',        'S002',N'Nissan Kicks',        450000,750000,'2026-07-05T09:00:00'),
    (23,N'方俊豪','0911000079','customer079@carerp.test','H100000079','dormant','phoneInquiry',  'S003',N'Mazda CX-3',          450000,750000,'2026-07-05T10:00:00'),
    (24,N'龔郁雯','0911000080','customer080@carerp.test','H200000080','lost',   'hotPlatform',    'S004',N'Kia Stonic',          450000,750000,'2026-07-06T11:00:00');

    INSERT INTO dbo.customers
    (
        customer_name, customer_phone, customer_email, customer_national_id,
        customer_type, customer_status_id, source_id, assigned_salesperson_id,
        customer_preferred_model, customer_budget_min, customer_budget_max,
        customer_preferred_year_from, customer_preferred_year_to,
        customer_preferred_color, customer_payment_method,
        customer_loan_assistance_required, customer_trade_in_required,
        customer_note, customer_created_at, updated_at,
        customer_deleted_at, customer_is_deleted
    )
    SELECT TOP (24)
        CONVERT(VARCHAR(50), seed.customer_name), seed.phone, seed.email, seed.national_id,
        N'個人客戶', status_row.customer_status_id, source_row.source_id, seed.salesperson_id,
        seed.preferred_model, seed.budget_min, seed.budget_max,
        2019, 2025, CASE seed.seed_order % 4 WHEN 0 THEN N'白色' WHEN 1 THEN N'黑色' WHEN 2 THEN N'灰色' ELSE N'不限' END,
        CASE seed.seed_order % 3 WHEN 0 THEN N'CASH' WHEN 1 THEN N'LOAN' ELSE N'CREDIT' END,
        CASE WHEN seed.seed_order % 3 = 1 THEN 1 ELSE 0 END,
        CASE WHEN seed.seed_order % 5 = 0 THEN 1 ELSE 0 END,
        N'Full Demo 跨月份客戶資料', seed.created_at, seed.created_at, NULL, 0
    FROM #new_customer_seed seed
    INNER JOIN dbo.customer_statuses status_row ON status_row.status_name = seed.status_name
    INNER JOIN dbo.customer_sources source_row ON source_row.source_name = seed.source_name
    ORDER BY seed.seed_order;

    IF NOT EXISTS (SELECT 1 FROM dbo.customers WHERE customer_id = 'CUS080')
        THROW 55101, N'Full Seed 驗證失敗：新增客戶未依 CUS057～CUS080 建立。', 1;

    INSERT INTO dbo.customer_assignments
        (customer_id, salesperson_id, assignment_source_code, assigned_at, unassigned_at, is_current, note, created_at)
    SELECT TOP (24)
        c.customer_id, seed.salesperson_id,
        CASE seed.seed_order % 4 WHEN 0 THEN 'manager' WHEN 1 THEN 'autoLoadBalance' WHEN 2 THEN 'manualAdjust' ELSE 'systemMigration' END,
        DATEADD(DAY, 1, seed.created_at), NULL, 1, N'Full Demo 現行分配', DATEADD(DAY, 1, seed.created_at)
    FROM #new_customer_seed seed
    INNER JOIN dbo.customers c ON c.customer_phone = seed.phone;

    /* ------------------------------------------------------------------------
       C. 新增 24 筆商機、44 筆活動、28 筆追蹤工作
       ------------------------------------------------------------------------ */
    INSERT INTO dbo.sales_opportunities
    (
        customer_id, salesperson_id, stage_code, status_code,
        expected_amount, quoted_amount, probability, expected_close_date,
        completed_at, lost_at, lost_stage_code, closed_at, lost_reason_code,
        note, created_at, updated_at
    )
    SELECT TOP (24)
        c.customer_id,
        seed.salesperson_id,
        CASE
            WHEN seed.seed_order <= 17 THEN 'dealCompleted'
            WHEN seed.seed_order = 18 THEN 'requirementConfirmed'
            WHEN seed.seed_order = 19 THEN 'storeExperienceCompleted'
            WHEN seed.seed_order = 20 THEN 'quotationSent'
            WHEN seed.seed_order = 21 THEN 'contractSigned'
            ELSE 'quotationSent'
        END,
        CASE WHEN seed.seed_order <= 17 THEN 'won'
             WHEN seed.seed_order <= 21 THEN 'open'
             ELSE 'cancelled' END,
        seed.budget_max - 50000,
        seed.budget_max - 80000,
        CASE WHEN seed.seed_order <= 17 THEN 100 WHEN seed.seed_order <= 21 THEN 25 + seed.seed_order * 3 ELSE 0 END,
        CASE WHEN seed.created_at >= '2026-07-01' THEN CAST('2026-07-31' AS DATE)
             ELSE DATEADD(DAY, 45, CAST(seed.created_at AS DATE)) END,
        CASE WHEN seed.seed_order <= 17 THEN DATEADD(DAY, 35, seed.created_at) END,
        NULL,
        NULL,
        CASE WHEN seed.seed_order <= 17 THEN DATEADD(DAY, 35, seed.created_at)
             WHEN seed.seed_order >= 22 THEN DATEADD(DAY, 20, seed.created_at) END,
        NULL,
        N'Full Demo 多階段銷售商機', DATEADD(DAY, 2, seed.created_at),
        CASE WHEN seed.seed_order <= 17 THEN DATEADD(DAY, 35, seed.created_at)
             WHEN seed.seed_order >= 22 THEN DATEADD(DAY, 20, seed.created_at)
             ELSE DATEADD(DAY, 2, seed.created_at) END
    FROM #new_customer_seed seed
    INNER JOIN dbo.customers c ON c.customer_phone = seed.phone
    ORDER BY seed.seed_order;

    INSERT INTO dbo.sales_activities
        (customer_id, salesperson_id, opportunity_id, activity_type_code, activity_at, summary, result, note, created_at)
    SELECT
        o.customer_id, o.salesperson_id, o.opportunity_id,
        CASE o.opportunity_seq % 7
            WHEN 0 THEN 'phoneCall' WHEN 1 THEN 'message' WHEN 2 THEN 'vehicleViewing'
            WHEN 3 THEN 'testDrive' WHEN 4 THEN 'quotation' WHEN 5 THEN 'contractDiscussion' ELSE 'followUp' END,
        DATEADD(DAY, 3, o.created_at), N'Full Demo 初次需求與車型確認', N'已完成聯絡', N'跨月份活動資料', DATEADD(DAY, 3, o.created_at)
    FROM dbo.sales_opportunities o
    WHERE o.opportunity_seq BETWEEN 37 AND 60;

    INSERT INTO dbo.sales_activities
        (customer_id, salesperson_id, opportunity_id, activity_type_code, activity_at, summary, result, note, created_at)
    SELECT TOP (20)
        o.customer_id, o.salesperson_id, o.opportunity_id,
        CASE WHEN o.status_code = 'won' THEN 'contractDiscussion' ELSE 'followUp' END,
        DATEADD(DAY, 15, o.created_at), N'Full Demo 後續追蹤與交易確認',
        CASE WHEN o.status_code = 'won' THEN N'成交' ELSE N'待追蹤' END,
        N'第二次活動紀錄', DATEADD(DAY, 15, o.created_at)
    FROM dbo.sales_opportunities o
    WHERE o.opportunity_seq BETWEEN 37 AND 60
    ORDER BY o.opportunity_seq;

    ;WITH follow_seed AS
    (
        SELECT TOP (28)
            ROW_NUMBER() OVER (ORDER BY o.opportunity_seq, n.copy_no) AS rn,
            o.*
        FROM dbo.sales_opportunities o
        CROSS JOIN (VALUES (1),(2)) n(copy_no)
        WHERE o.opportunity_seq BETWEEN 37 AND 60
        ORDER BY o.opportunity_seq, n.copy_no
    )
    INSERT INTO dbo.customer_follow_ups
    (
        customer_id, salesperson_id, opportunity_id, follow_up_type_code,
        scheduled_at, priority_code, status_code, purpose, result,
        completion_summary, completed_at, cancelled_at, note, created_at, updated_at
    )
    SELECT
        customer_id, salesperson_id, opportunity_id,
        CASE rn % 5 WHEN 0 THEN 'phoneCall' WHEN 1 THEN 'message' WHEN 2 THEN 'testDrive' WHEN 3 THEN 'quotation' ELSE 'followUp' END,
        CASE WHEN DATEADD(DAY, 10 + rn, created_at) >= '2026-08-01'
             THEN DATEADD(MINUTE, rn, CAST('2026-07-31T16:00:00' AS DATETIME2(0)))
             ELSE DATEADD(DAY, 10 + rn, created_at) END,
        CASE rn % 3 WHEN 0 THEN 'urgent' WHEN 1 THEN 'normal' ELSE 'high' END,
        CASE rn % 4 WHEN 0 THEN 'cancelled' WHEN 1 THEN 'scheduled' ELSE 'completed' END,
        N'Full Demo 排程追蹤工作',
        CASE WHEN rn % 4 IN (2,3) THEN N'已完成聯絡' END,
        CASE WHEN rn % 4 IN (2,3) THEN N'需求與後續安排已確認' END,
        CASE WHEN rn % 4 IN (2,3) THEN DATEADD(HOUR, 1, DATEADD(DAY, 10 + rn, created_at)) END,
        CASE WHEN rn % 4 = 0 THEN DATEADD(DAY, 9 + rn, created_at) END,
        N'涵蓋已安排、已完成與已取消狀態',
        DATEADD(DAY, 4, created_at),
        CASE WHEN rn % 4 = 0 THEN DATEADD(DAY, 9 + rn, created_at)
             WHEN rn % 4 IN (2,3) THEN DATEADD(HOUR, 1, DATEADD(DAY, 10 + rn, created_at))
             ELSE DATEADD(DAY, 4, created_at) END
    FROM follow_seed;

    /* ------------------------------------------------------------------------
       D. 新增 24 輛車：VEH027～VEH050，最終維持 SOLD 20、PREPARING 10、STOCK 20
       ------------------------------------------------------------------------ */
    CREATE TABLE #new_vehicle_seed
    (
        seed_order INT NOT NULL PRIMARY KEY,
        vin VARCHAR(17) NOT NULL,
        plate VARCHAR(15) NOT NULL,
        brand NVARCHAR(50) NOT NULL,
        model_name NVARCHAR(50) NOT NULL,
        manufacture_year SMALLINT NOT NULL,
        color NVARCHAR(20) NOT NULL,
        displacement INT NOT NULL,
        mileage INT NOT NULL,
        fuel_type VARCHAR(20) NOT NULL,
        suggested_price DECIMAL(12,0) NOT NULL,
        created_at DATETIME NOT NULL
    );

    INSERT INTO #new_vehicle_seed VALUES
    ( 1,'JTDBR32E000000027','DEF-2027',N'Toyota',N'RAV4',2022,N'白色',2000,28000,'GASOLINE', 980000,'2026-01-03'),
    ( 2,'MRHRW184000000028','DEF-2028',N'Honda',N'CR-V',2021,N'黑色',1500,42000,'GASOLINE', 920000,'2026-01-07'),
    ( 3,'JMZKF2W7000000029','DEF-2029',N'Mazda',N'CX-5',2022,N'紅色',2000,26000,'GASOLINE',1020000,'2026-01-11'),
    ( 4,'JTJYARBZ000000030','DEF-2030',N'Lexus',N'UX 250h',2021,N'銀色',2000,35000,'HYBRID',1380000,'2026-01-15'),
    ( 5,'WF0AXXWP000000031','DEF-2031',N'Ford',N'Kuga',2022,N'藍色',1500,31000,'GASOLINE', 890000,'2026-01-19'),
    ( 6,'WBA5F520000000032','DEF-2032',N'BMW',N'320i',2021,N'白色',2000,38000,'GASOLINE',1580000,'2026-02-01'),
    ( 7,'WDD20504000000033','DEF-2033',N'Mercedes-Benz',N'C300',2020,N'黑色',2000,51000,'GASOLINE',1720000,'2026-02-04'),
    ( 8,'JTMAB3FV000000034','DEF-2034',N'Toyota',N'Corolla Cross',2023,N'灰色',1800,16000,'HYBRID', 920000,'2026-02-08'),
    ( 9,'KMHJC81C000000035','DEF-2035',N'Hyundai',N'Tucson L',2022,N'白色',1600,29000,'GASOLINE',1080000,'2026-02-11'),
    (10,'JN8AT2MV000000036','DEF-2036',N'Nissan',N'X-Trail',2021,N'灰色',2500,47000,'GASOLINE', 780000,'2026-02-17'),
    (11,'KNAPM81A000000037','DEF-2037',N'Kia',N'Sportage',2023,N'黑色',1600,18000,'GASOLINE',1150000,'2026-03-02'),
    (12,'JMZBP2HM000000038','DEF-2038',N'Mazda',N'Mazda3',2022,N'灰色',2000,23000,'GASOLINE', 880000,'2026-03-05'),
    (13,'WBAWY720000000039','DEF-2039',N'BMW',N'X3',2021,N'藍色',2000,44000,'GASOLINE',1920000,'2026-03-09'),
    (14,'JTJBARBZ000000040','DEF-2040',N'Lexus',N'NX 200',2022,N'黑色',2000,27000,'GASOLINE',1590000,'2026-03-13'),
    (15,'MRHFC266000000041','DEF-2041',N'Honda',N'Civic',2021,N'白色',1500,36000,'GASOLINE', 860000,'2026-03-17'),
    (16,'MR053REH000000042','DEF-2042',N'Toyota',N'Camry',2020,N'銀色',2500,58000,'GASOLINE', 760000,'2026-04-01'),
    (17,'WF0KXXGC000000043','DEF-2043',N'Ford',N'Focus',2022,N'藍色',1500,30000,'GASOLINE', 790000,'2026-04-05'),
    (18,'JTHBK1GG000000044','DEF-2044',N'Lexus',N'ES 200',2021,N'白色',2000,42000,'GASOLINE',1290000,'2026-04-09'),
    (19,'WDC25394600000045','DEF-2045',N'Mercedes-Benz',N'GLC 300',2022,N'灰色',2000,24000,'GASOLINE',2380000,'2026-04-14'),
    (20,'JTNB11HK000000046','DEF-2046',N'Toyota',N'Altis',2021,N'銀色',1800,49000,'GASOLINE', 620000,'2026-05-01'),
    (21,'KMHJ3814000000047','DEF-2047',N'Hyundai',N'Venue',2022,N'藍色',1600,21000,'GASOLINE', 650000,'2026-05-07'),
    (22,'JN1TBNT3000000048','DEF-2048',N'Nissan',N'Kicks',2021,N'橘色',1500,39000,'HYBRID', 680000,'2026-05-14'),
    (23,'JMZDK2W7000000049','DEF-2049',N'Mazda',N'CX-3',2020,N'白色',2000,61000,'GASOLINE', 590000,'2026-06-01'),
    (24,'KNAPM81B000000050','DEF-2050',N'Kia',N'Stonic',2021,N'黃色',1400,33000,'GASOLINE', 640000,'2026-06-07');

    INSERT INTO dbo.vehicles
        (vin, license_plate, brand, model_name, manufacture_year, color, displacement, mileage, fuel_type, current_status, note, created_at, updated_at, purchase_price, suggested_price)
    SELECT TOP (24) vin, plate, CONVERT(VARCHAR(50),brand), CONVERT(VARCHAR(50),model_name), manufacture_year,
           CONVERT(VARCHAR(20),color), displacement, mileage, fuel_type,
           CASE WHEN seed_order <= 17 THEN 'SOLD' ELSE 'STOCK' END,
           N'Full Demo 擴充車籍', created_at, created_at,
           CAST(ROUND(suggested_price * 0.76, 0) AS DECIMAL(12,0)), suggested_price
    FROM #new_vehicle_seed
    ORDER BY seed_order;

    IF EXISTS
    (
        SELECT 1
        FROM dbo.vehicles
        WHERE fuel_type IS NULL
           OR fuel_type NOT IN ('GASOLINE', 'DIESEL', 'HYBRID', 'PHEV', 'EV')
    )
        THROW 56021, N'Full Demo 驗證失敗：全部車籍都必須具有有效的 fuel_type。', 1;

    IF EXISTS
    (
        SELECT 1
        FROM dbo.vehicles
        WHERE purchase_price <= 0
           OR purchase_price >= suggested_price
    )
        THROW 56022, N'Full Demo 驗證失敗：全部車籍都必須具有有效收車價格，且應低於建議售價。', 1;

    UPDATE dbo.vehicles
    SET current_status = CASE WHEN vehicle_id IN ('VEH001','VEH002','VEH003','VEH004','VEH005','VEH006','VEH007','VEH008','VEH009','VEH025')
                              THEN 'PREPARING' ELSE current_status END,
        updated_at = CASE WHEN vehicle_id IN ('VEH001','VEH002','VEH003','VEH004','VEH005','VEH006','VEH007','VEH008','VEH009','VEH025')
                          THEN '2026-07-10T09:00:00' ELSE updated_at END;

    INSERT INTO dbo.vehicle_images (vehicle_id, image_url, is_main, display_order)
    SELECT v.vehicle_id, CONCAT('/images/vehicles/',v.vehicle_id,'/main.jpg'),1,1
    FROM dbo.vehicles v WHERE v.vehicle_seq BETWEEN 27 AND 50;

    INSERT INTO dbo.vehicle_images (vehicle_id, image_url, is_main, display_order)
    SELECT v.vehicle_id, CONCAT('/images/vehicles/',v.vehicle_id,'/interior.jpg'),0,2
    FROM dbo.vehicles v WHERE v.vehicle_seq BETWEEN 27 AND 50 AND v.vehicle_seq % 2 = 1;

    /* ------------------------------------------------------------------------
       E. 所有車籍建立車源；保留原三筆採購並補齊其餘 47 筆
       ------------------------------------------------------------------------ */
    INSERT INTO dbo.procurements
    (
        vehicle_id, procurement_date, purchase_price, buyer_employee_id,
        seller_type, seller_name, seller_id_number, acquisition_source_code,
        is_trade_in, trade_in_amount, procurement_status,
        approved_by_employee_id, approved_at, completed_at, note, created_at, updated_at
    )
    SELECT TOP (47)
        v.vehicle_id, CAST(v.created_at AS DATE),
        v.purchase_price, @procurementEmployeeId,
        CASE WHEN v.vehicle_seq % 4 = 0 THEN 'DEALER' ELSE 'INDIVIDUAL' END,
        CASE WHEN v.vehicle_seq % 4 = 0 THEN N'合作車商' ELSE CONCAT(N'原車主',v.vehicle_id) END,
        CONCAT('SELLER',RIGHT('000'+CONVERT(VARCHAR(3),v.vehicle_seq),3)),
        CASE v.vehicle_seq % 4 WHEN 0 THEN 'DEALER_TRANSFER' WHEN 1 THEN 'DIRECT_PURCHASE' WHEN 2 THEN 'TRADE_IN' ELSE 'PLATFORM' END,
        CASE WHEN v.vehicle_seq % 10 = 0 THEN 1 ELSE 0 END,
        CASE WHEN v.vehicle_seq % 10 = 0 THEN 100000 ELSE 0 END,
        CASE v.vehicle_id
            WHEN 'VEH001' THEN 'PENDING_REVIEW' WHEN 'VEH002' THEN 'APPROVED'
            WHEN 'VEH003' THEN 'DRAFT' WHEN 'VEH004' THEN 'REJECTED'
            WHEN 'VEH005' THEN 'APPROVED' WHEN 'VEH006' THEN 'PENDING_REVIEW'
            ELSE 'COMPLETED' END,
        CASE WHEN v.vehicle_id IN ('VEH002','VEH005') OR v.vehicle_id NOT IN ('VEH001','VEH003','VEH004','VEH006')
             THEN @adminEmployeeId END,
        CASE WHEN v.vehicle_id IN ('VEH002','VEH005') OR v.vehicle_id NOT IN ('VEH001','VEH003','VEH004','VEH006')
             THEN DATEADD(DAY,2,CAST(v.created_at AS DATETIME2(0))) END,
        CASE WHEN v.vehicle_id NOT IN ('VEH001','VEH002','VEH003','VEH004','VEH005','VEH006')
             THEN DATEADD(DAY,3,CAST(v.created_at AS DATETIME2(0))) END,
        N'Full Demo 車源追溯資料', CAST(v.created_at AS DATETIME2(0)),
        CASE WHEN v.vehicle_id NOT IN ('VEH001','VEH002','VEH003','VEH004','VEH005','VEH006')
             THEN DATEADD(DAY,3,CAST(v.created_at AS DATETIME2(0))) ELSE CAST(v.created_at AS DATETIME2(0)) END
    FROM dbo.vehicles v
    WHERE NOT EXISTS (SELECT 1 FROM dbo.procurements p WHERE p.vehicle_id = v.vehicle_id)
    ORDER BY v.vehicle_id;

    /* 新車各一筆整備，加上既有車 15 筆第二階段整備，共使整備紀錄達 65 筆。 */
    INSERT INTO dbo.vehicle_maintenance
        (vehicle_id, vendor_name, item_description, cost, start_date, completion_date, maintenance_status, created_at, updated_at)
    SELECT TOP (24)
        v.vehicle_id, N'智富合作保修廠', N'入庫檢查、油水保養與外觀整理',
        6000 + (v.vehicle_seq % 8) * 3500, DATEADD(DAY,4,CAST(v.created_at AS DATE)),
        CASE WHEN v.vehicle_id IN ('VEH044','VEH045','VEH047') THEN NULL ELSE DATEADD(DAY,6,CAST(v.created_at AS DATE)) END,
        CASE v.vehicle_id WHEN 'VEH044' THEN 'PENDING' WHEN 'VEH045' THEN 'IN_PROGRESS' WHEN 'VEH047' THEN 'CANCELLED' ELSE 'COMPLETED' END,
        DATEADD(DAY,4,CAST(v.created_at AS DATETIME2(0))),
        CASE WHEN v.vehicle_id IN ('VEH044','VEH045','VEH047') THEN DATEADD(DAY,4,CAST(v.created_at AS DATETIME2(0)))
             ELSE DATEADD(DAY,6,CAST(v.created_at AS DATETIME2(0))) END
    FROM dbo.vehicles v WHERE v.vehicle_seq BETWEEN 27 AND 50;

    INSERT INTO dbo.vehicle_maintenance
        (vehicle_id, vendor_name, item_description, cost, start_date, completion_date, maintenance_status, created_at, updated_at)
    SELECT TOP (15)
        v.vehicle_id, N'智富二階整備中心', N'複檢、耗材更換或待修項目追蹤',
        3000 + v.vehicle_seq * 900, '2026-07-01',
        CASE WHEN v.vehicle_seq BETWEEN 1 AND 5 THEN NULL
             WHEN v.vehicle_seq IN (6,7) THEN NULL ELSE '2026-07-03' END,
        CASE WHEN v.vehicle_seq BETWEEN 1 AND 3 THEN 'IN_PROGRESS'
             WHEN v.vehicle_seq BETWEEN 4 AND 5 THEN 'PENDING'
             WHEN v.vehicle_seq IN (6,7) THEN 'CANCELLED' ELSE 'COMPLETED' END,
        '2026-07-01T09:00:00','2026-07-03T17:00:00'
    FROM dbo.vehicles v ORDER BY v.vehicle_seq;

     /* ------------------------------------------------------------------------
         F. 新增 25 筆訂單，使總訂單 28：完成 20、待處理 4、取消 4
         ------------------------------------------------------------------------ */
    CREATE TABLE #new_order_seed
    (
        seed_order INT NOT NULL PRIMARY KEY,
        customer_id VARCHAR(6) NOT NULL,
        vehicle_id VARCHAR(6) NOT NULL,
        salesperson_id VARCHAR(6) NOT NULL,
        order_status VARCHAR(20) NOT NULL,
        created_at DATETIME NOT NULL
    );

    INSERT INTO #new_order_seed
    SELECT seed_order,
           CONCAT('CUS',RIGHT('000'+CONVERT(VARCHAR(3),56+seed_order),3)),
           CONCAT('VEH',RIGHT('000'+CONVERT(VARCHAR(3),26+seed_order),3)),
           CONCAT('S',RIGHT('000'+CONVERT(VARCHAR(3),((seed_order-1)%5)+1),3)),
           CASE WHEN seed_order <= 17 THEN 'COMPLETED' WHEN seed_order <= 21 THEN 'PENDING' ELSE 'CANCELLED' END,
           DATEADD(DAY,25,created_at)
    FROM #new_customer_seed;

    INSERT INTO #new_order_seed VALUES
        (25,'CUS024','VEH024','S004','CANCELLED','2026-06-20T10:00:00');

    INSERT INTO dbo.orders
        (customer_id, vehicle_id, salesperson_id, total_amount, deposit_amount, payment_method, order_status, delivery_date, note, created_at, updated_at)
    SELECT TOP (25)
        seed.customer_id, seed.vehicle_id, seed.salesperson_id,
        v.suggested_price - (20000 + seed.seed_order * 1000),
        CASE
            WHEN seed.order_status = 'PENDING' THEN 0
            WHEN seed.order_status = 'CANCELLED' THEN 50000
            WHEN seed.seed_order % 4 = 0 THEN 0
            ELSE 100000
        END,
        CASE seed.seed_order % 3 WHEN 0 THEN 'CASH' WHEN 1 THEN 'LOAN' ELSE 'CREDIT' END,
        seed.order_status,
        CASE WHEN seed.order_status = 'COMPLETED' THEN DATEADD(DAY,7,CAST(seed.created_at AS DATE))
             WHEN seed.order_status = 'PENDING' THEN DATEADD(DAY,30,CAST(seed.created_at AS DATE)) END,
        N'Full Demo 跨模組訂單', seed.created_at,
        CASE WHEN seed.order_status = 'CANCELLED' THEN DATEADD(DAY,2,seed.created_at)
             WHEN seed.order_status = 'COMPLETED' THEN DATEADD(DAY,7,seed.created_at) ELSE seed.created_at END
    FROM #new_order_seed seed
    INNER JOIN dbo.vehicles v ON v.vehicle_id = seed.vehicle_id
    ORDER BY seed.seed_order;

    /* ------------------------------------------------------------------------
    G. 售車文件 20 筆＋收車文件 20 筆
       ------------------------------------------------------------------------ */
    INSERT INTO dbo.documents
        (vehicle_id, customer_id, order_id, procurement_id, employee_id, doc_type, file_path, note,
         created_at, updated_at, sign_date, customer_sign, sale_sign)
    SELECT TOP (20)
        o.vehicle_id, o.customer_id, o.order_id, NULL, s.employee_id,
        'SALES_CONTRACT', 'ONLINE',
        N'已簽署售車契約（含雙方簽名）', CAST(o.created_at AS DATETIME), DATEADD(DAY,1,CAST(o.created_at AS DATETIME)),
        DATEADD(DAY,1,CAST(o.created_at AS DATETIME2(0))),
        CONCAT('/uploads/signatures/orders/',o.order_id,'/customer-sign.png'),
        CONCAT('/uploads/signatures/orders/',o.order_id,'/sale-sign.png')
    FROM dbo.orders o
    INNER JOIN dbo.salespersons s ON s.salesperson_id = o.salesperson_id
    WHERE o.order_status = 'COMPLETED'
    ORDER BY o.order_id;

    INSERT INTO dbo.documents
        (vehicle_id, customer_id, order_id, procurement_id, employee_id, doc_type, file_path, note,
         created_at, updated_at, sign_date, customer_sign, sale_sign)
    SELECT TOP (20)
        p.vehicle_id, NULL, NULL, p.procurement_id, p.buyer_employee_id,
        'PROCUREMENT_CONTRACT', 'uploads/documents/demo-procurement-contract.pdf',
        N'已簽署收車契約（含雙方簽名）', CAST(p.created_at AS DATETIME), DATEADD(DAY,1,CAST(p.created_at AS DATETIME)),
        DATEADD(DAY,1,CAST(p.created_at AS DATETIME2(0))),
        CONCAT('/uploads/signatures/procurements/',p.procurement_id,'/customer-sign.png'),
        CONCAT('/uploads/signatures/procurements/',p.procurement_id,'/sale-sign.png')
    FROM dbo.procurements p
    WHERE p.procurement_status = 'COMPLETED'
    ORDER BY p.procurement_id;

    /* ------------------------------------------------------------------------
       H. 採購與整備帳務：涵蓋草稿、待覆核、確認、作廢及付款沖銷
       ------------------------------------------------------------------------ */
    DECLARE @purchaseAccountingStart BIGINT = ISNULL((SELECT MAX(accounting_purchase_pk) FROM dbo.accounting_purchases),0);

    INSERT INTO dbo.accounting_purchases
    (
        accounting_scope, source_type, procurement_id, maintenance_id,
        accounting_status_id, transaction_date, handled_by_employee_id,
        reviewed_by_employee_id, reviewed_at, billing_date, due_date, note,
        created_by_user_id, created_at, updated_at
    )
    SELECT
        'PURCHASE','PROCUREMENT',p.procurement_id,NULL,
        status_row.accounting_status_id,p.procurement_date,@financeEmployeeId,
        CASE WHEN status_row.status_code IN ('CONFIRMED','VOIDED') THEN @adminEmployeeId END,
        CASE WHEN status_row.status_code IN ('CONFIRMED','VOIDED') THEN DATEADD(DAY,1,CAST(p.procurement_date AS DATETIME2(0))) END,
        p.procurement_date,DATEADD(DAY,14,p.procurement_date),N'Full Demo 收車成本帳務',
        @financeUserId,CAST(p.procurement_date AS DATETIME2(0)),CAST(p.procurement_date AS DATETIME2(0))
    FROM dbo.procurements p
    CROSS APPLY
    (
        SELECT CASE p.procurement_status
            WHEN 'DRAFT' THEN 'DRAFT' WHEN 'PENDING_REVIEW' THEN 'PENDING_REVIEW'
            WHEN 'REJECTED' THEN 'VOIDED' ELSE 'CONFIRMED' END AS target_status
    ) map
    INNER JOIN dbo.accounting_statuses status_row
        ON status_row.accounting_scope='PURCHASE' AND status_row.status_code=map.target_status
    WHERE NOT EXISTS (SELECT 1 FROM dbo.accounting_purchases ap WHERE ap.procurement_id=p.procurement_id);

    ;WITH maintenance_source AS
    (
        SELECT TOP (30) m.*
        FROM dbo.vehicle_maintenance m
        WHERE m.maintenance_status = 'COMPLETED'
          AND NOT EXISTS (SELECT 1 FROM dbo.accounting_purchases ap WHERE ap.maintenance_id=m.maintenance_id)
        ORDER BY m.maintenance_id
    )
    INSERT INTO dbo.accounting_purchases
    (
        accounting_scope, source_type, procurement_id, maintenance_id,
        accounting_status_id, transaction_date, handled_by_employee_id,
        reviewed_by_employee_id, reviewed_at, billing_date, due_date, note,
        created_by_user_id, created_at, updated_at
    )
    SELECT
        'PURCHASE','MAINTENANCE',NULL,m.maintenance_id,status_row.accounting_status_id,
        m.completion_date,@financeEmployeeId,@adminEmployeeId,
        DATEADD(DAY,1,CAST(m.completion_date AS DATETIME2(0))),m.completion_date,DATEADD(DAY,14,m.completion_date),
        N'Full Demo 整備成本帳務',@financeUserId,CAST(m.completion_date AS DATETIME2(0)),CAST(m.completion_date AS DATETIME2(0))
    FROM maintenance_source m
    INNER JOIN dbo.accounting_statuses status_row
        ON status_row.accounting_scope='PURCHASE' AND status_row.status_code='CONFIRMED';

    INSERT INTO dbo.accounting_purchase_entries
        (accounting_purchase_pk, entry_scope, entry_type_code, entry_date, amount, payment_method_code, reference_no, is_voided, note, created_by_user_id)
    SELECT ap.accounting_purchase_pk,'PURCHASE','PURCHASE_PAYABLE',ap.transaction_date,
           CASE WHEN ap.source_type='PROCUREMENT' THEN p.purchase_price ELSE m.cost END,
           NULL,CONCAT('PAYABLE-',ap.accounting_purchase_id),0,N'應付成本認列',@financeUserId
    FROM dbo.accounting_purchases ap
    INNER JOIN dbo.accounting_statuses st
        ON st.accounting_status_id=ap.accounting_status_id AND st.accounting_scope='PURCHASE'
    LEFT JOIN dbo.procurements p ON p.procurement_id=ap.procurement_id
    LEFT JOIN dbo.vehicle_maintenance m ON m.maintenance_id=ap.maintenance_id
    WHERE ap.accounting_purchase_pk > @purchaseAccountingStart AND st.status_code<>'VOIDED';

    INSERT INTO dbo.accounting_purchase_entries
        (accounting_purchase_pk, entry_scope, entry_type_code, entry_date, amount, payment_method_code, reference_no, is_voided, note, created_by_user_id)
    SELECT ap.accounting_purchase_pk,'PURCHASE','PURCHASE_PAYMENT',DATEADD(DAY,5,ap.transaction_date),
           CASE WHEN ap.source_type='PROCUREMENT' THEN p.purchase_price ELSE m.cost END,
           CASE ap.accounting_purchase_pk % 3 WHEN 0 THEN 'BANK_TRANSFER' WHEN 1 THEN 'CASH' ELSE 'CHECK' END,
           CONCAT('PAYMENT-',ap.accounting_purchase_id),0,N'實際支付',@financeUserId
    FROM dbo.accounting_purchases ap
    INNER JOIN dbo.accounting_statuses st ON st.accounting_status_id=ap.accounting_status_id AND st.accounting_scope='PURCHASE'
    LEFT JOIN dbo.procurements p ON p.procurement_id=ap.procurement_id
    LEFT JOIN dbo.vehicle_maintenance m ON m.maintenance_id=ap.maintenance_id
    WHERE ap.accounting_purchase_pk > @purchaseAccountingStart AND st.status_code='CONFIRMED';

    INSERT INTO dbo.accounting_purchase_entries
        (accounting_purchase_pk, entry_scope, entry_type_code, entry_date, amount, payment_method_code, reference_no, is_voided, note, created_by_user_id)
    SELECT TOP (3) ap.accounting_purchase_pk,'PURCHASE','PURCHASE_PAYMENT_REVERSAL',DATEADD(DAY,7,ap.transaction_date),
           CASE WHEN ap.source_type='PROCUREMENT' THEN p.purchase_price ELSE m.cost END,
           'BANK_TRANSFER',CONCAT('REVERSAL-',ap.accounting_purchase_id),0,N'付款沖銷測試',@financeUserId
    FROM dbo.accounting_purchases ap
    LEFT JOIN dbo.procurements p ON p.procurement_id=ap.procurement_id
    LEFT JOIN dbo.vehicle_maintenance m ON m.maintenance_id=ap.maintenance_id
    WHERE ap.accounting_purchase_pk > @purchaseAccountingStart
    ORDER BY ap.accounting_purchase_pk DESC;

    /* ------------------------------------------------------------------------
    I. 銷售帳務與佣金：20 筆成交＋4 筆取消訂金案例
       ------------------------------------------------------------------------ */
    DECLARE @salesAccountingStart BIGINT = ISNULL((SELECT MAX(accounting_sales_pk) FROM dbo.accounting_sales),0);

    INSERT INTO dbo.accounting_sales
    (
        order_id, accounting_scope, source_type, accounting_status_id,
        transaction_date, handled_by_employee_id, reviewed_by_employee_id,
        reviewed_at, reason, note, invoice_number, billing_date, due_date,
        created_by_user_id, created_at, updated_at
    )
    SELECT
        o.order_id,'SALES',
        CASE WHEN o.order_status='CANCELLED' THEN 'CANCELLED_ORDER_DEPOSIT' ELSE 'VEHICLE_SALE' END,
        status_row.accounting_status_id,CAST(o.created_at AS DATE),@financeEmployeeId,
        CASE WHEN status_row.status_code IN ('CONFIRMED','VOIDED') THEN @adminEmployeeId END,
        CASE WHEN status_row.status_code IN ('CONFIRMED','VOIDED') THEN DATEADD(DAY,1,CAST(o.created_at AS DATETIME2(0))) END,
        CASE WHEN o.order_status='CANCELLED' THEN N'取消訂單之訂金處理' END,
        N'Full Demo 銷售帳務',CONCAT('INV-',o.order_id),CAST(o.created_at AS DATE),DATEADD(DAY,30,CAST(o.created_at AS DATE)),
        @financeUserId,CAST(o.created_at AS DATETIME2(0)),CAST(o.updated_at AS DATETIME2(0))
    FROM dbo.orders o
    CROSS APPLY
    (
        SELECT CASE
            WHEN o.order_status='CANCELLED' AND o.order_seq % 2 = 0 THEN 'VOIDED'
            WHEN o.order_status='CANCELLED' THEN 'CONFIRMED'
            WHEN o.order_seq IN (18,19) THEN 'PENDING_REVIEW'
            WHEN o.order_seq = 20 THEN 'DRAFT'
            ELSE 'CONFIRMED' END AS target_status
    ) map
    INNER JOIN dbo.accounting_statuses status_row
        ON status_row.accounting_scope='SALES' AND status_row.status_code=map.target_status
    WHERE o.order_status IN ('COMPLETED','CANCELLED')
      AND NOT EXISTS (SELECT 1 FROM dbo.accounting_sales acs WHERE acs.order_id=o.order_id);

    INSERT INTO dbo.accounting_sales_entries
        (accounting_sales_pk, entry_scope, entry_type_code, entry_date, amount, payment_method_code, reference_no, is_voided, note, created_by_user_id)
    SELECT acs.accounting_sales_pk,'SALES','SALES_REVENUE',acs.transaction_date,o.total_amount,NULL,
           CONCAT('REVENUE-',o.order_id),0,N'成交收入認列',@financeUserId
    FROM dbo.accounting_sales acs
    INNER JOIN dbo.orders o ON o.order_id=acs.order_id
    INNER JOIN dbo.accounting_statuses st
        ON st.accounting_status_id=acs.accounting_status_id AND st.accounting_scope='SALES'
    WHERE acs.accounting_sales_pk > @salesAccountingStart
      AND o.order_status='COMPLETED' AND st.status_code IN ('CONFIRMED','PENDING_REVIEW');

    INSERT INTO dbo.accounting_sales_entries
        (accounting_sales_pk, entry_scope, entry_type_code, entry_date, amount, payment_method_code, reference_no, is_voided, note, created_by_user_id)
    SELECT acs.accounting_sales_pk,'SALES','SALES_RECEIPT',DATEADD(DAY,2,acs.transaction_date),
           CASE WHEN o.order_seq % 5 = 0 AND o.deposit_amount > 0
                THEN o.deposit_amount ELSE o.total_amount END,
           o.payment_method,CONCAT('RECEIPT-',o.order_id),0,
           CASE WHEN o.order_seq % 5 = 0 AND o.deposit_amount > 0
                THEN N'部分收款' ELSE N'全額收款' END,@financeUserId
    FROM dbo.accounting_sales acs
    INNER JOIN dbo.orders o ON o.order_id=acs.order_id
    INNER JOIN dbo.accounting_statuses st ON st.accounting_status_id=acs.accounting_status_id AND st.accounting_scope='SALES'
    WHERE acs.accounting_sales_pk > @salesAccountingStart
      AND o.order_status='COMPLETED' AND st.status_code IN ('CONFIRMED','PENDING_REVIEW');

    INSERT INTO dbo.accounting_sales_entries
        (accounting_sales_pk, entry_scope, entry_type_code, entry_date, amount, payment_method_code, reference_no, is_voided, note, created_by_user_id)
    SELECT acs.accounting_sales_pk,'SALES','SALES_RECEIPT',acs.transaction_date,o.deposit_amount,
           o.payment_method,CONCAT('CANCEL-DEPOSIT-',o.order_id),0,N'取消前已收訂金',@financeUserId
    FROM dbo.accounting_sales acs
    INNER JOIN dbo.orders o ON o.order_id=acs.order_id
    INNER JOIN dbo.accounting_statuses st ON st.accounting_status_id=acs.accounting_status_id AND st.accounting_scope='SALES'
    WHERE acs.accounting_sales_pk > @salesAccountingStart AND o.order_status='CANCELLED' AND st.status_code='CONFIRMED';

    INSERT INTO dbo.accounting_sales_entries
        (accounting_sales_pk, entry_scope, entry_type_code, entry_date, amount, payment_method_code, reference_no, is_voided, note, created_by_user_id)
    SELECT acs.accounting_sales_pk,'SALES','SALES_REFUND',DATEADD(DAY,2,acs.transaction_date),o.deposit_amount,
           o.payment_method,CONCAT('REFUND-',o.order_id),0,N'取消訂單訂金退款',@financeUserId
    FROM dbo.accounting_sales acs
    INNER JOIN dbo.orders o ON o.order_id=acs.order_id
    INNER JOIN dbo.accounting_statuses st ON st.accounting_status_id=acs.accounting_status_id AND st.accounting_scope='SALES'
    WHERE acs.accounting_sales_pk > @salesAccountingStart AND o.order_status='CANCELLED' AND st.status_code='CONFIRMED';

    INSERT INTO dbo.sales_commissions
    (
        accounting_sales_pk, salesperson_id, commission_amount, commission_status,
        is_voided, calculated_at, approved_by_employee_id, approved_at, paid_at,
        note, created_by_user_id, created_at, updated_at
    )
    SELECT
        acs.accounting_sales_pk,o.salesperson_id,
        CAST(ROUND(o.total_amount * 0.018,0) AS DECIMAL(12,0)),
        CASE o.order_seq % 4 WHEN 0 THEN 'PENDING' WHEN 1 THEN 'APPROVED' WHEN 2 THEN 'PAYABLE' ELSE 'PAID' END,
        0,DATEADD(DAY,1,CAST(o.created_at AS DATE)),
        CASE WHEN o.order_seq % 4 <> 0 THEN @adminEmployeeId END,
        CASE WHEN o.order_seq % 4 <> 0 THEN DATEADD(DAY,2,CAST(o.created_at AS DATETIME2(0))) END,
        CASE WHEN o.order_seq % 4 = 3 THEN DATEADD(DAY,10,CAST(o.created_at AS DATETIME2(0))) END,
        N'Full Demo 業務佣金',@financeUserId,CAST(o.created_at AS DATETIME2(0)),CAST(o.updated_at AS DATETIME2(0))
    FROM dbo.accounting_sales acs
    INNER JOIN dbo.orders o ON o.order_id=acs.order_id
    WHERE acs.accounting_sales_pk > @salesAccountingStart AND o.order_status='COMPLETED';

    /* ------------------------------------------------------------------------
       J. 跨模組與數量驗證
       ------------------------------------------------------------------------ */
    IF (SELECT COUNT(*) FROM dbo.vehicles) <> 50
        THROW 55901, N'Full Seed 驗證失敗：車籍應為 50 筆。', 1;
    IF (SELECT COUNT(*) FROM dbo.vehicles WHERE current_status='SOLD') <> 20
        THROW 55902, N'Full Seed 驗證失敗：SOLD 車輛應為 20 筆。', 1;
    IF (SELECT COUNT(*) FROM dbo.vehicles WHERE current_status='PREPARING') <> 10
        THROW 55903, N'Full Seed 驗證失敗：PREPARING 車輛應為 10 筆。', 1;
    IF (SELECT COUNT(*) FROM dbo.vehicles WHERE current_status='STOCK') <> 20
        THROW 55904, N'Full Seed 驗證失敗：STOCK 車輛應為 20 筆。', 1;
    IF (SELECT COUNT(*) FROM dbo.procurements) <> 50
        THROW 55905, N'Full Seed 驗證失敗：每輛 Demo 車都應具有一筆車源資料。', 1;
    IF (SELECT COUNT(*) FROM dbo.vehicle_maintenance) <> 65
        THROW 55906, N'Full Seed 驗證失敗：整備紀錄應為 65 筆。', 1;
    IF (SELECT COUNT(*) FROM dbo.orders) <> 28
        THROW 55907, N'Full Seed 驗證失敗：訂單應為 28 筆。', 1;
    IF (SELECT COUNT(*) FROM dbo.orders WHERE order_status='COMPLETED') <> 20
        THROW 55908, N'Full Seed 驗證失敗：完成訂單應為 20 筆。', 1;
    IF (SELECT COUNT(*) FROM dbo.orders WHERE order_status='PENDING') <> 4
        THROW 55909, N'Full Seed 驗證失敗：待處理訂單應為 4 筆。', 1;
    IF EXISTS
    (
        SELECT 1
        FROM dbo.orders
        WHERE order_status = 'PENDING'
          AND deposit_amount <> 0
    )
        THROW 55922, N'Full Seed 驗證失敗：待處理訂單僅代表口頭答應，訂金必須為 0。', 1;
    IF (SELECT COUNT(*) FROM dbo.orders WHERE order_status='CANCELLED') <> 4
        THROW 55910, N'Full Seed 驗證失敗：取消訂單應為 4 筆。', 1;
    IF (SELECT COUNT(*) FROM dbo.documents WHERE order_id IS NOT NULL) <> 20
        THROW 55911, N'Full Seed 驗證失敗：售車文件應為 20 筆。', 1;
    IF (SELECT COUNT(*) FROM dbo.documents WHERE procurement_id IS NOT NULL) <> 20
        THROW 55912, N'Full Seed 驗證失敗：收車文件應為 20 筆。', 1;
    IF (SELECT COUNT(*) FROM dbo.sales_commissions WHERE is_voided=0) <> 20
        THROW 55913, N'Full Seed 驗證失敗：有效業務佣金應為 20 筆。', 1;
    IF (SELECT COUNT(*) FROM dbo.customers) <> 80
        THROW 55917, N'Full Seed 驗證失敗：客戶應為 80 筆。', 1;
    IF (SELECT COUNT(*) FROM dbo.customer_assignments) <> 60
        THROW 55918, N'Full Seed 驗證失敗：客戶分配應為 60 筆。', 1;
    IF (SELECT COUNT(*) FROM dbo.sales_opportunities) <> 60
        THROW 55919, N'Full Seed 驗證失敗：銷售商機應為 60 筆。', 1;
    IF (SELECT COUNT(*) FROM dbo.sales_activities) <> 100
        THROW 55920, N'Full Seed 驗證失敗：業務活動應為 100 筆。', 1;
    IF (SELECT COUNT(*) FROM dbo.customer_follow_ups) <> 45
        THROW 55921, N'Full Seed 驗證失敗：追蹤工作應為 45 筆。', 1;
    IF (SELECT COUNT(*) FROM dbo.vehicle_images) <> 69
        THROW 55922, N'Full Seed 驗證失敗：車輛圖片應為 69 筆。', 1;
    IF (SELECT COUNT(*) FROM dbo.documents) <> 40
        THROW 55923, N'Full Seed 驗證失敗：文件總數應為 40 筆。', 1;
    IF (SELECT COUNT(*) FROM dbo.accounting_sales) <> 24
        THROW 55924, N'Full Seed 驗證失敗：銷售帳務應為 24 筆。', 1;
    IF (SELECT COUNT(*) FROM dbo.accounting_purchases) <> 83
        THROW 55925, N'Full Seed 驗證失敗：採購與整備帳務應為 83 筆。', 1;

    IF EXISTS
    (
        SELECT 1 FROM dbo.orders o
        INNER JOIN dbo.vehicles v ON v.vehicle_id=o.vehicle_id
        WHERE (o.order_status='COMPLETED' AND v.current_status<>'SOLD')
           OR (o.order_status='CANCELLED' AND v.current_status='SOLD')
    )
        THROW 55914, N'Full Seed 驗證失敗：訂單與車輛狀態不一致。', 1;

    IF EXISTS
    (
        SELECT v.vehicle_id
        FROM dbo.vehicles v
        LEFT JOIN dbo.vehicle_images i ON i.vehicle_id=v.vehicle_id AND i.is_main=1
        GROUP BY v.vehicle_id
        HAVING COUNT(i.image_id)<>1
    )
        THROW 55915, N'Full Seed 驗證失敗：每輛 Demo 車必須恰有一張主圖。', 1;

    IF EXISTS
    (
        SELECT 1 FROM dbo.orders o
        WHERE o.delivery_date IS NOT NULL AND o.delivery_date < CAST(o.created_at AS DATE)
    )
        THROW 55916, N'Full Seed 驗證失敗：訂單交車日期不可早於建立日期。', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.orders WHERE created_at < '2026-02-01')
       OR NOT EXISTS (SELECT 1 FROM dbo.orders WHERE created_at >= '2026-06-01')
        THROW 55926, N'Full Seed 驗證失敗：訂單資料未完整跨越時間維度。', 1;

    IF EXISTS
    (
        SELECT 1
        FROM dbo.documents d
        WHERE d.sign_date < d.created_at
    )
        THROW 55927, N'Full Seed 驗證失敗：文件簽署日期不可早於建立日期。', 1;

    /* 2026-07 完整性：確保近期資料不是只存在於追蹤排程。 */
    IF NOT EXISTS
       (SELECT 1 FROM dbo.customers
        WHERE customer_created_at >= '2026-07-01' AND customer_created_at < '2026-08-01')
       OR NOT EXISTS
       (SELECT 1 FROM dbo.sales_opportunities
        WHERE completed_at >= '2026-07-01' AND completed_at < '2026-08-01')
       OR NOT EXISTS
       (SELECT 1 FROM dbo.sales_activities
        WHERE activity_at >= '2026-07-01' AND activity_at < '2026-08-01')
       OR NOT EXISTS
       (SELECT 1 FROM dbo.orders
        WHERE created_at >= '2026-07-01' AND created_at < '2026-08-01')
       OR NOT EXISTS
       (SELECT 1 FROM dbo.accounting_sales
        WHERE transaction_date >= '2026-07-01' AND transaction_date < '2026-08-01')
        THROW 55928, N'Full Seed 驗證失敗：2026 年 7 月客戶、成交、活動、訂單或銷售帳務資料不完整。', 1;

    IF NOT EXISTS
       (SELECT 1 FROM dbo.orders
        WHERE created_at >= '2026-07-31' AND created_at < '2026-08-01')
        THROW 55929, N'Full Seed 驗證失敗：資料時間軸尚未涵蓋至 2026-07-31。', 1;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

/* 執行摘要 */
SELECT 'employees' table_name,COUNT(*) row_count FROM dbo.employees
UNION ALL SELECT 'salespersons',COUNT(*) FROM dbo.salespersons
UNION ALL SELECT 'customers',COUNT(*) FROM dbo.customers
UNION ALL SELECT 'customer_assignments',COUNT(*) FROM dbo.customer_assignments
UNION ALL SELECT 'sales_opportunities',COUNT(*) FROM dbo.sales_opportunities
UNION ALL SELECT 'sales_activities',COUNT(*) FROM dbo.sales_activities
UNION ALL SELECT 'customer_follow_ups',COUNT(*) FROM dbo.customer_follow_ups
UNION ALL SELECT 'vehicles',COUNT(*) FROM dbo.vehicles
UNION ALL SELECT 'vehicle_images',COUNT(*) FROM dbo.vehicle_images
UNION ALL SELECT 'procurements',COUNT(*) FROM dbo.procurements
UNION ALL SELECT 'vehicle_maintenance',COUNT(*) FROM dbo.vehicle_maintenance
UNION ALL SELECT 'orders',COUNT(*) FROM dbo.orders
UNION ALL SELECT 'documents',COUNT(*) FROM dbo.documents
UNION ALL SELECT 'accounting_sales',COUNT(*) FROM dbo.accounting_sales
UNION ALL SELECT 'accounting_sales_entries',COUNT(*) FROM dbo.accounting_sales_entries
UNION ALL SELECT 'accounting_purchases',COUNT(*) FROM dbo.accounting_purchases
UNION ALL SELECT 'accounting_purchase_entries',COUNT(*) FROM dbo.accounting_purchase_entries
UNION ALL SELECT 'sales_commissions',COUNT(*) FROM dbo.sales_commissions;
GO

SELECT current_status,COUNT(*) row_count FROM dbo.vehicles GROUP BY current_status ORDER BY current_status;
SELECT order_status,COUNT(*) row_count FROM dbo.orders GROUP BY order_status ORDER BY order_status;
SELECT s.status_code,s.accounting_scope,COUNT(sa.accounting_sales_pk) row_count
FROM dbo.accounting_statuses s
LEFT JOIN dbo.accounting_sales sa ON s.accounting_status_id=sa.accounting_status_id AND s.accounting_scope='SALES'
WHERE s.accounting_scope='SALES'
GROUP BY s.status_code,s.accounting_scope;
GO

/* 2026-07 近期資料摘要 */
SELECT 'customers' AS module_name, COUNT_BIG(*) AS july_row_count
FROM dbo.customers WHERE customer_created_at >= '2026-07-01' AND customer_created_at < '2026-08-01'
UNION ALL SELECT 'completed_opportunities', COUNT_BIG(*) FROM dbo.sales_opportunities
WHERE completed_at >= '2026-07-01' AND completed_at < '2026-08-01'
UNION ALL SELECT 'sales_activities', COUNT_BIG(*) FROM dbo.sales_activities
WHERE activity_at >= '2026-07-01' AND activity_at < '2026-08-01'
UNION ALL SELECT 'follow_ups', COUNT_BIG(*) FROM dbo.customer_follow_ups
WHERE scheduled_at >= '2026-07-01' AND scheduled_at < '2026-08-01'
UNION ALL SELECT 'orders', COUNT_BIG(*) FROM dbo.orders
WHERE created_at >= '2026-07-01' AND created_at < '2026-08-01'
UNION ALL SELECT 'accounting_sales', COUNT_BIG(*) FROM dbo.accounting_sales
WHERE transaction_date >= '2026-07-01' AND transaction_date < '2026-08-01';
GO
