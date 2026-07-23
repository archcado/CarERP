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
    WHILE @i <= (SELECT MAX([seed_order]) FROM #employee_seed)
    BEGIN
        INSERT INTO [dbo].[employees]
            ([employee_name], [national_id], [employee_phone], [employee_email], [position_id], [employment_status], [note])
        SELECT
            CONVERT(VARCHAR(50), es.[employee_name]), es.[national_id], es.[employee_phone], es.[employee_email],
            ep.[position_id], es.[employment_status], CONVERT(VARCHAR(500), es.[note])
        FROM #employee_seed es
        INNER JOIN [dbo].[employee_positions] ep
            ON ep.[position_name] = CONVERT(VARCHAR(50), es.[position_name])
        WHERE es.[seed_order] = @i;

        SET @i += 1;
    END;

    CREATE TABLE #employee_map (
        [source_salesperson_id] VARCHAR(6) NOT NULL PRIMARY KEY,
        [employee_id] VARCHAR(6) NOT NULL
    );

    INSERT INTO #employee_map ([source_salesperson_id], [employee_id])
    SELECT es.[source_salesperson_id], e.[employee_id]
    FROM #employee_seed es
    INNER JOIN [dbo].[employees] e ON e.[employee_email] = es.[employee_email];

    SET @i = 1;
    WHILE @i <= (SELECT MAX([seed_order]) FROM #employee_seed)
    BEGIN
        INSERT INTO [dbo].[salespersons]
            ([employee_id], [max_active_opportunities], [accepting_assignments], [note])
        SELECT em.[employee_id], es.[max_active_opportunities], es.[accepting_assignments], es.[note]
        FROM #employee_seed es
        INNER JOIN #employee_map em ON em.[source_salesperson_id] = es.[source_salesperson_id]
        WHERE es.[seed_order] = @i;

        SET @i += 1;
    END;

    /* ---------- 3. 本機管理員與帳務員工 ---------- */
    INSERT INTO [dbo].[employees]
        ([employee_name], [national_id], [employee_phone], [employee_email], [position_id], [employment_status], [note])
    SELECT N'系統管理員', 'A100000001', '0900000101', 'x732542@gmail.com', ep.[position_id], 'ACTIVE', N'Local auth demo'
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
            ('x732542@gmail.com', 'admin', '$2a$10$NbHoQiFZBLG/N6G3hcqz/uV0fxvRc/KC1g1YmjXj4XaATXujzwXWq', 'ADMIN'),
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
    (37, 'C037', N'曾琦馨', '0917-107-321', NULL, 'D000000037', 'active', 'facebook', NULL, N'Tesla Model 3', 970000, 1455000, N'', CAST('2026-06-10T17:19:00' AS DATETIME2(0))),
    (38, 'C038', N'許立承', '0918-218-654', NULL, 'D000000038', 'active', 'customerReferral', NULL, N'Nissan Altima', 980000, 1470000, N'', CAST('2026-06-11T18:26:00' AS DATETIME2(0))),
    (39, 'C039', N'邱昀庭', '0919-329-987', NULL, 'D000000039', 'active', 'googleSearch', NULL, N'Hyundai Ioniq', 990000, 1485000, N'', CAST('2026-06-12T19:33:00' AS DATETIME2(0))),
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

    SET @i = 1;
    WHILE @i <= (SELECT MAX([seed_order]) FROM #customer_seed)
    BEGIN
        INSERT INTO [dbo].[customers]
            ([customer_name], [customer_phone], [customer_email], [customer_national_id], [customer_type],
             [customer_status_id], [source_id], [assigned_salesperson_id], [customer_preferred_model],
             [customer_budget_min], [customer_budget_max], [customer_preferred_year_from],
             [customer_preferred_year_to], [customer_preferred_color], [customer_payment_method],
             [customer_loan_assistance_required], [customer_trade_in_required], [customer_note],
             [customer_created_at], [updated_at], [customer_deleted_at], [customer_is_deleted])
        SELECT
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
        WHERE cs.[seed_order] = @i;

        SET @i += 1;
    END;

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

    SET @i = 1;
    WHILE @i <= (SELECT MAX([seed_order]) FROM #assignment_seed)
    BEGIN
        INSERT INTO [dbo].[customer_assignments]
            ([customer_id], [salesperson_id], [assignment_source_code], [assigned_at], [unassigned_at], [is_current], [note], [created_at])
        SELECT cm.[customer_id], sm.[salesperson_id], a.[assignment_source_code], a.[assigned_at],
               a.[unassigned_at], a.[is_current], a.[note], a.[assigned_at]
        FROM #assignment_seed a
        INNER JOIN #customer_map cm ON cm.[source_customer_id] = a.[source_customer_id]
        INNER JOIN #salesperson_map sm ON sm.[source_salesperson_id] = a.[source_salesperson_id]
        WHERE a.[seed_order] = @i;

        SET @i += 1;
    END;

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

    SET @i = 1;
    WHILE @i <= (SELECT MAX([seed_order]) FROM #opportunity_seed)
    BEGIN
        INSERT INTO [dbo].[sales_opportunities]
            ([customer_id], [salesperson_id], [stage_code], [status_code], [expected_amount], [quoted_amount],
             [probability], [expected_close_date], [completed_at], [lost_at], [lost_stage_code],
             [closed_at], [lost_reason_code], [note], [created_at], [updated_at])
        SELECT cm.[customer_id], sm.[salesperson_id], o.[stage_code], o.[status_code], o.[expected_amount],
               o.[quoted_amount], o.[probability], o.[expected_close_date], o.[completed_at], o.[lost_at],
               o.[lost_stage_code], o.[closed_at], o.[lost_reason_code], o.[note], o.[created_at],
               COALESCE(o.[closed_at], o.[completed_at], o.[lost_at], o.[created_at])
        FROM #opportunity_seed o
        INNER JOIN #customer_map cm ON cm.[source_customer_id] = o.[source_customer_id]
        INNER JOIN #salesperson_map sm ON sm.[source_salesperson_id] = o.[source_salesperson_id]
        WHERE o.[seed_order] = @i;

        SET @i += 1;
    END;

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

    SET @i = 1;
    WHILE @i <= (SELECT MAX([seed_order]) FROM #activity_seed)
    BEGIN
        INSERT INTO [dbo].[sales_activities]
            ([customer_id], [salesperson_id], [opportunity_id], [activity_type_code], [activity_at], [summary], [result], [note], [created_at])
        SELECT cm.[customer_id], sm.[salesperson_id], om.[opportunity_id], a.[activity_type_code],
               a.[activity_at], a.[summary], a.[result], a.[note], a.[activity_at]
        FROM #activity_seed a
        INNER JOIN #customer_map cm ON cm.[source_customer_id] = a.[source_customer_id]
        INNER JOIN #salesperson_map sm ON sm.[source_salesperson_id] = a.[source_salesperson_id]
        LEFT JOIN #opportunity_map om ON om.[source_opportunity_id] = a.[source_opportunity_id]
        WHERE a.[seed_order] = @i;

        SET @i += 1;
    END;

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

    SET @i = 1;
    WHILE @i <= (SELECT MAX([seed_order]) FROM #follow_up_seed)
    BEGIN
        INSERT INTO [dbo].[customer_follow_ups]
            ([customer_id], [salesperson_id], [opportunity_id], [follow_up_type_code], [scheduled_at],
             [priority_code], [status_code], [purpose], [result], [completion_summary], [completed_at],
             [cancelled_at], [note], [created_at], [updated_at])
        SELECT cm.[customer_id], sm.[salesperson_id], om.[opportunity_id], f.[follow_up_type_code],
               f.[scheduled_at], f.[priority_code], f.[status_code], f.[purpose], f.[result],
               f.[completion_summary], f.[completed_at], f.[cancelled_at], f.[note], f.[created_at], f.[updated_at]
        FROM #follow_up_seed f
        INNER JOIN #customer_map cm ON cm.[source_customer_id] = f.[source_customer_id]
        INNER JOIN #salesperson_map sm ON sm.[source_salesperson_id] = f.[source_salesperson_id]
        LEFT JOIN #opportunity_map om ON om.[source_opportunity_id] = f.[source_opportunity_id]
        WHERE f.[seed_order] = @i;

        SET @i += 1;
    END;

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
