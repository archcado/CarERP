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
        [current_status]    VARCHAR(30)    NOT NULL,
        [note]              NVARCHAR(500)  NULL,
        [created_at]        DATETIME       NOT NULL,
        [updated_at]        DATETIME       NOT NULL,
        [suggested_price]             DECIMAL(12,0)  NOT NULL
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
('VEH001','/assets/images/vehicles/VEH001/main.jpg',1,1),
('VEH001','/assets/images/vehicles/VEH001/side.jpg',0,2),

-- VEH002
('VEH002','/assets/images/vehicles/VEH002/main.jpg',1,1),
('VEH002','/assets/images/vehicles/VEH002/interior.jpg',0,2),

-- VEH003
('VEH003','/assets/images/vehicles/VEH003/main.jpg',1,1),

-- VEH004
('VEH004','/assets/images/vehicles/VEH004/main.jpg',1,1),

-- VEH005
('VEH005','/assets/images/vehicles/VEH005/main.jpg',1,1),
('VEH005','/assets/images/vehicles/VEH005/back.jpg',0,2),

-- VEH006
('VEH006','/assets/images/vehicles/VEH006/main.jpg',1,1),

-- VEH007
('VEH007','/assets/images/vehicles/VEH007/main.jpg',1,1),

-- VEH008
('VEH008','/assets/images/vehicles/VEH008/main.jpg',1,1),
('VEH008','/assets/images/vehicles/VEH008/interior.jpg',0,2),

-- VEH009
('VEH009','/assets/images/vehicles/VEH009/main.jpg',1,1),

-- VEH010
('VEH010','/assets/images/vehicles/VEH010/main.jpg',1,1),

-- VEH011
('VEH011','/assets/images/vehicles/VEH011/main.jpg',1,1),

-- VEH012
('VEH012','/assets/images/vehicles/VEH012/main.jpg',1,1),
('VEH012','/assets/images/vehicles/VEH012/dashboard.jpg',0,2),

-- VEH013
('VEH013','/assets/images/vehicles/VEH013/main.jpg',1,1),

-- VEH014
('VEH014','/assets/images/vehicles/VEH014/main.jpg',1,1),

-- VEH015
('VEH015','/assets/images/vehicles/VEH015/main.jpg',1,1),

-- VEH016
('VEH016','/assets/images/vehicles/VEH016/main.jpg',1,1),

-- VEH017
('VEH017','/assets/images/vehicles/VEH017/main.jpg',1,1),

-- VEH018
('VEH018','/assets/images/vehicles/VEH018/main.jpg',1,1),

-- VEH019
('VEH019','/assets/images/vehicles/VEH019/main.jpg',1,1),
('VEH019','/assets/images/vehicles/VEH019/interior.jpg',0,2),

-- VEH020
('VEH020','/assets/images/vehicles/VEH020/main.jpg',1,1),

-- VEH021
('VEH021','/assets/images/vehicles/VEH021/main.jpg',1,1),

-- VEH022
('VEH022','/assets/images/vehicles/VEH022/main.jpg',1,1),

-- VEH023
('VEH023','/assets/images/vehicles/VEH023/main.jpg',1,1),

-- VEH024
('VEH024','/assets/images/vehicles/VEH024/main.jpg',1,1),

-- VEH025
('VEH025','/assets/images/vehicles/VEH025/main.jpg',1,1),

-- VEH026
('VEH026','/assets/images/vehicles/VEH026/main.jpg',1,1),
('VEH026','/assets/images/vehicles/VEH026/sale.jpg',0,2);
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
