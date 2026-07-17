/* ============================================================================
   CarERP 車籍模組 Demo Seed
   來源：既有 vehicle_demo.sql；欄位依 000_rebuild_carerp_schema_v6.sql 校正
   適用：已完成 V6 重建；可在 010_sales_demo_seed.sql 後執行；dbo.vehicles 與 dbo.vehicle_maintenance 必須為空

   執行順序建議：
   1. 000_rebuild_carerp_schema_v6.sql
   2. 010_sales_demo_seed.sql
   3. 015_vehicle_demo_seed.sql
   4. 020_order_accounting_demo_seed.sql（後續建立）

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
   - 新增 12 筆整備紀錄，供車輛明細與整備總額展示。
   - 本 Seed 不寫入 employees、salespersons、customers，不會覆蓋 010 Sales Demo。
   ============================================================================ */

USE [CarERP];
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;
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
        [current_status]    VARCHAR(30)    NOT NULL,
        [note]              NVARCHAR(500)  NULL,
        [created_at]        DATETIME       NOT NULL,
        [updated_at]        DATETIME       NOT NULL,
        [suggested_price]             INT            NOT NULL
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
        [current_status],
        [note],
        [created_at],
        [updated_at],
        [suggested_price]
    )
    VALUES
    ( 1, 'JTMAB3FV0GA000001', 'ABC-1001', N'Toyota',        N'Corolla Cross', 2022, N'白色',     1800, 28000, 'STOCK',     N'一手車，原鈑件',                   CAST('2026-05-01T09:00:00' AS DATETIME), CAST('2026-05-01T09:00:00' AS DATETIME),  798000),
    ( 2, 'MR053REH0H0000002', 'ABC-1002', N'Toyota',        N'RAV4',          2021, N'黑色',     2000, 46000, 'STOCK',     N'配備 ACC 主動跟車系統',           CAST('2026-05-02T09:00:00' AS DATETIME), CAST('2026-05-02T09:00:00' AS DATETIME),  868000),
    ( 3, 'JTNB11HK0L0000003', 'ABC-1003', N'Toyota',        N'Altis',         2020, N'銀色',     1800, 72000, 'STOCK',     N'日常代步車款',                     CAST('2026-05-03T09:00:00' AS DATETIME), CAST('2026-05-03T09:00:00' AS DATETIME),  498000),
    ( 4, 'MR053REH0L0000004', 'ABC-1004', N'Toyota',        N'Camry',         2019, N'白色',     2500, 81000, 'STOCK',     N'車況穩定，待安排銷售',             CAST('2026-05-04T09:00:00' AS DATETIME), CAST('2026-05-04T09:00:00' AS DATETIME),  658000),
    ( 5, '2HGRW2860KH000005', 'ABC-1005', N'Honda',         N'CR-V',          2022, N'灰色',     1500, 26000, 'STOCK',     N'配備 Honda Sensing',               CAST('2026-05-05T09:00:00' AS DATETIME), CAST('2026-05-05T09:00:00' AS DATETIME),  968000),
    ( 6, 'MRHFC2660JP000006', 'ABC-1006', N'Honda',         N'Civic',         2021, N'白色',     1500, 35000, 'STOCK',     N'原版件，車況正常',                 CAST('2026-05-06T09:00:00' AS DATETIME), CAST('2026-05-06T09:00:00' AS DATETIME),  828000),
    ( 7, 'MRHGK5800HP000007', 'ABC-1007', N'Honda',         N'Fit',           2020, N'藍色',     1500, 52000, 'STOCK',     N'省油小型車',                       CAST('2026-05-07T09:00:00' AS DATETIME), CAST('2026-05-07T09:00:00' AS DATETIME),  458000),
    ( 8, 'JMZKF2470J0000008', 'ABC-1008', N'Mazda',         N'CX-5',          2021, N'魂動紅',   2000, 32000, 'STOCK',     N'配備 BOSE 音響',                   CAST('2026-05-08T09:00:00' AS DATETIME), CAST('2026-05-08T09:00:00' AS DATETIME),  958000),
    ( 9, 'JMZBP2HM0L0000009', 'ABC-1009', N'Mazda',         N'Mazda3',        2022, N'灰色',     2000, 18000, 'STOCK',     N'配備 HUD 抬頭顯示器',              CAST('2026-05-09T09:00:00' AS DATETIME), CAST('2026-05-09T09:00:00' AS DATETIME),  868000),
    (10, 'JMZDK2W7600000010', 'ABC-1010', N'Mazda',         N'CX-3',          2020, N'白色',     2000, 55000, 'STOCK',     N'都會型 SUV',                       CAST('2026-05-10T09:00:00' AS DATETIME), CAST('2026-05-10T09:00:00' AS DATETIME),  598000),
    (11, 'KNAPM81AMN0000011', 'ABC-1011', N'Kia',           N'Stonic',        2021, N'黃色',     1400, 26000, 'STOCK',     N'完整保養紀錄',                     CAST('2026-05-11T09:00:00' AS DATETIME), CAST('2026-05-11T09:00:00' AS DATETIME),  628000),
    (12, 'KNAPM81AMN0000012', 'ABC-1012', N'Kia',           N'Sportage',      2023, N'黑色',     1600, 15000, 'STOCK',     N'配備全景天窗',                     CAST('2026-05-12T09:00:00' AS DATETIME), CAST('2026-05-12T09:00:00' AS DATETIME), 1088000),
    (13, 'KMHJ3814LM0000013', 'ABC-1013', N'Hyundai',       N'Venue',         2022, N'藍色',     1600, 18000, 'STOCK',     N'一手使用車輛',                     CAST('2026-05-13T09:00:00' AS DATETIME), CAST('2026-05-13T09:00:00' AS DATETIME),  598000),
    (14, 'KMHJC81CBN0000014', 'ABC-1014', N'Hyundai',       N'Tucson L',      2023, N'白色',     1600, 12000, 'STOCK',     N'配備 Level 2 駕駛輔助',            CAST('2026-05-14T09:00:00' AS DATETIME), CAST('2026-05-14T09:00:00' AS DATETIME), 1098000),
    (15, 'JN1TBNT32N0000015', 'ABC-1015', N'Nissan',        N'Kicks',         2021, N'橘黑雙色', 1500, 34000, 'STOCK',     N'配備 360 度環景影像',              CAST('2026-05-15T09:00:00' AS DATETIME), CAST('2026-05-15T09:00:00' AS DATETIME),  648000),
    (16, 'JN8AT2MVXL0000016', 'ABC-1016', N'Nissan',        N'X-Trail',       2020, N'灰色',     2500, 62000, 'STOCK',     N'家庭休旅車款',                     CAST('2026-05-16T09:00:00' AS DATETIME), CAST('2026-05-16T09:00:00' AS DATETIME),  688000),
    (17, 'WF0KXXGCBK0000017', 'ABC-1017', N'Ford',          N'Focus',         2021, N'藍色',     1500, 38000, 'STOCK',     N'ST-Line 規格',                     CAST('2026-05-17T09:00:00' AS DATETIME), CAST('2026-05-17T09:00:00' AS DATETIME),  738000),
    (18, 'WF0AXXWPMA0000018', 'ABC-1018', N'Ford',          N'Kuga',          2022, N'白色',     1500, 26000, 'STOCK',     N'配備 Co-Pilot360',                 CAST('2026-05-18T09:00:00' AS DATETIME), CAST('2026-05-18T09:00:00' AS DATETIME),  888000),
    (19, 'WBA5F5200NG000019', 'ABC-1019', N'BMW',           N'320i',          2020, N'白色',     2000, 53000, 'STOCK',     N'M Sport 套件',                     CAST('2026-05-19T09:00:00' AS DATETIME), CAST('2026-05-19T09:00:00' AS DATETIME), 1388000),
    (20, 'WBAWY7200NG000020', 'ABC-1020', N'BMW',           N'X3',            2021, N'黑色',     2000, 45000, 'STOCK',     N'xDrive 四輪驅動',                  CAST('2026-05-20T09:00:00' AS DATETIME), CAST('2026-05-20T09:00:00' AS DATETIME), 1898000),
    (21, 'WDD2050401N000021', 'ABC-1021', N'Mercedes-Benz', N'C300',          2021, N'白色',     2000, 39000, 'STOCK',     N'配備 23P 駕駛輔助套件',            CAST('2026-05-21T09:00:00' AS DATETIME), CAST('2026-05-21T09:00:00' AS DATETIME), 1788000),
    (22, 'WDC2539461N000022', 'ABC-1022', N'Mercedes-Benz', N'GLC 300',       2022, N'灰色',     2000, 22000, 'STOCK',     N'AMG 套件',                         CAST('2026-05-22T09:00:00' AS DATETIME), CAST('2026-05-22T09:00:00' AS DATETIME), 2398000),
    (23, 'JTJYARBZ0N0000023', 'ABC-1023', N'Lexus',         N'UX 250h',       2023, N'白色',     2000, 12000, 'STOCK',     N'油電車型',                         CAST('2026-05-23T09:00:00' AS DATETIME), CAST('2026-05-23T09:00:00' AS DATETIME), 1328000),
    (24, 'JTJBARBZ0N0000024', 'ABC-1024', N'Lexus',         N'NX 200',        2021, N'黑色',     2000, 38000, 'STOCK',     N'配備電動尾門',                     CAST('2026-05-24T09:00:00' AS DATETIME), CAST('2026-05-24T09:00:00' AS DATETIME), 1498000),
    (25, 'JTHBK1GG0N0000025', 'ABC-1025', N'Lexus',         N'ES 200',        2020, N'銀色',     2000, 48000, 'PREPARING', N'已入庫，待完成整備',                 CAST('2026-05-25T09:00:00' AS DATETIME), CAST('2026-05-25T09:00:00' AS DATETIME), 1188000),
    (26, 'JTJHZKFA8M2012345', 'ABC-1026', N'Lexus',         N'RX 350',        2021, N'珍珠白',   2500, 36200, 'STOCK',     N'原廠保養紀錄完整，供成交 Demo 對應', CAST('2026-05-26T09:00:00' AS DATETIME), CAST('2026-05-26T09:00:00' AS DATETIME), 1398000);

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
        WHERE [manufacture_year] NOT BETWEEN 1900 AND 2100
           OR [mileage] < 0
           OR [suggested_price] <= 0
           OR ([displacement] IS NOT NULL AND [displacement] <= 0)
    )
        THROW 53106, N'Seed 驗證失敗：年份、里程、排氣量或建議售價不符合規則。', 1;

    /* ---------- 3. 依固定順序建立車籍，維持 VEH001..VEH026 ---------- */
    DECLARE @i INT = 1;

    WHILE @i <= (SELECT MAX([seed_order]) FROM #vehicle_seed)
    BEGIN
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
            [current_status],
            [note],
            [created_at],
            [updated_at],
            [suggested_price]
        )
        SELECT
            s.[vin],
            s.[license_plate],
            CONVERT(VARCHAR(50), s.[brand]),
            CONVERT(VARCHAR(50), s.[model_name]),
            s.[manufacture_year],
            CONVERT(VARCHAR(20), s.[color]),
            s.[displacement],
            s.[mileage],
            s.[current_status],
            CONVERT(VARCHAR(500), s.[note]),
            s.[created_at],
            s.[updated_at],
            s.[suggested_price]
        FROM #vehicle_seed AS s
        WHERE s.[seed_order] = @i;

        SET @i += 1;
    END;

    /* ---------- 4. 建立整備紀錄 Demo ---------- */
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
    ('VEH001', N'Toyota 原廠服務中心', N'定期保養：更換機油、機油芯與全車檢查', 6200.00,  '2026-05-05', '2026-05-05', 'COMPLETED',   '2026-05-05T09:00:00', '2026-05-05T17:00:00'),
    ('VEH001', N'富利輪胎行',           N'四輪定位與輪胎平衡',                   2800.00,  '2026-05-08', '2026-05-08', 'COMPLETED',   '2026-05-08T10:00:00', '2026-05-08T15:00:00'),
    ('VEH002', N'Toyota 原廠服務中心', N'更換引擎機油、濾芯與煞車油檢查',       5200.00,  '2026-05-10', '2026-05-10', 'COMPLETED',   '2026-05-10T09:00:00', '2026-05-10T16:00:00'),
    ('VEH005', N'匠心車體工坊',         N'右後車門刮痕鈑金與局部烤漆',          15000.00,  '2026-06-10', NULL,         'IN_PROGRESS', '2026-06-10T09:00:00', '2026-06-10T09:00:00'),
    ('VEH008', N'晶亮汽車美容',         N'全車美容、內裝清潔與車漆鍍膜',        12000.00,  '2026-05-18', '2026-05-19', 'COMPLETED',   '2026-05-18T09:00:00', '2026-05-19T18:00:00'),
    ('VEH014', N'Hyundai 原廠服務中心',N'交車前全車檢查與電腦診斷',             4500.00,  '2026-05-20', '2026-05-20', 'COMPLETED',   '2026-05-20T09:00:00', '2026-05-20T15:00:00'),
    ('VEH019', N'BMW 授權維修中心',     N'更換前煞車來令片與煞車系統檢查',      26000.00,  '2026-05-25', '2026-05-26', 'COMPLETED',   '2026-05-25T09:00:00', '2026-05-26T17:00:00'),
    ('VEH022', N'歐德鋁圈修復',         N'AMG 輪圈刮傷修復與平衡校正',           18000.00,  '2026-06-15', NULL,         'PENDING',     '2026-06-12T11:00:00', '2026-06-12T11:00:00'),
    ('VEH025', N'Lexus 原廠服務中心',   N'進廠檢測與耗材更換評估',                3500.00,  '2026-06-05', NULL,         'IN_PROGRESS', '2026-06-05T09:00:00', '2026-06-05T09:00:00'),
    ('VEH025', N'日曜烤漆中心',         N'前保桿刮傷修復與烤漆',                 24000.00,  '2026-06-08', NULL,         'PENDING',     '2026-06-06T14:00:00', '2026-06-06T14:00:00'),
    ('VEH026', N'Lexus 原廠服務中心',   N'定期保養與原廠電腦檢測',                9800.00,  '2026-05-28', '2026-05-28', 'COMPLETED',   '2026-05-28T09:00:00', '2026-05-28T17:00:00'),
    ('VEH026', N'車麗坊汽車美容',       N'車室深層清潔與除臭',                    3500.00,  '2026-05-29', '2026-05-29', 'COMPLETED',   '2026-05-29T09:00:00', '2026-05-29T16:00:00');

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

    IF (SELECT COUNT(*) FROM [dbo].[vehicle_maintenance]) <> 12
        THROW 53207, N'Seed 驗證失敗：整備紀錄 Demo 應為 12 筆。', 1;

    IF
    (
        SELECT COUNT(*)
        FROM [dbo].[vehicle_maintenance]
        WHERE [vehicle_id] = 'VEH001'
    ) <> 2
        THROW 53208, N'Seed 驗證失敗：VEH001 應有 2 筆整備紀錄。', 1;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    THROW;
END CATCH;
GO

/* ---------- 6. 執行結果 ---------- */
SELECT
    'vehicles' AS [table_name],
    COUNT(*) AS [row_count]
FROM [dbo].[vehicles];
GO

SELECT
    [current_status],
    COUNT(*) AS [vehicle_count]
FROM [dbo].[vehicles]
GROUP BY [current_status]
ORDER BY [current_status];
GO

SELECT
    [vehicle_id],
    [vin],
    [license_plate],
    [brand],
    [model_name],
    [manufacture_year],
    [color],
    [displacement],
    [mileage],
    [current_status],
    [suggested_price],
    [created_at],
    [updated_at],
    [note]
FROM [dbo].[vehicles]
ORDER BY [vehicle_seq];
GO

SELECT
    'vehicle_maintenance' AS [table_name],
    COUNT(*) AS [row_count],
    COALESCE(SUM([cost]), 0) AS [maintenance_total]
FROM [dbo].[vehicle_maintenance];
GO

SELECT
    v.[vehicle_id],
    v.[brand],
    v.[model_name],
    v.[suggested_price],
    COUNT(m.[maintenance_id]) AS [maintenance_count],
    COALESCE(SUM(m.[cost]), 0) AS [maintenance_total]
FROM [dbo].[vehicles] AS v
LEFT JOIN [dbo].[vehicle_maintenance] AS m
    ON m.[vehicle_id] = v.[vehicle_id]
GROUP BY
    v.[vehicle_id],
    v.[brand],
    v.[model_name],
    v.[suggested_price]
ORDER BY v.[vehicle_id];
GO

/* ---------- 7. 後續帳務串接候選車輛 ---------- */
SELECT
    [vehicle_id],
    [license_plate],
    [brand],
    [model_name],
    [current_status],
    [suggested_price]
FROM [dbo].[vehicles]
WHERE [license_plate] IN ('ABC-1014', 'ABC-1019', 'ABC-1026')
ORDER BY [vehicle_id];
GO