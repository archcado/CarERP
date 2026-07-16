﻿/* ============================================================================
   CarERP V5 - 訂單、採購與帳務 Demo Seed
   檔名：020_procurement_accounting_demo_seed.sql

   依賴與執行順序：
   1. 000_rebuild_carerp_schema_v5.sql
   2. 010_sales_demo_seed.sql
   3. 015_vehicle_demo_seed.sql
   4. 020_procurement_accounting_demo_seed.sql

   資料來源原則：
   - Schema、欄位、FK、狀態碼：以 V5 重建腳本為準。
   - 客戶、業務、成交商機與報價：以 010_sales_demo_seed.sql 為準。
   - 車籍、VIN、車牌與展示價格：以 015_vehicle_demo_seed.sql 為準。
   - 本腳本不新增車籍，只引用 VEH014、VEH019、VEH026。
   - vehicles.price 為展示售價，不作為採購成本或成交收入。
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
   - vehicle_maintenance：3 筆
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

BEGIN TRY
    BEGIN TRANSACTION;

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
        THROW 54000, N'Seed 中止：缺少必要資料表，請先執行 V5 重建腳本。', 1;
    END;

    IF OBJECT_ID(N'dbo.vw_purchase_accounting_summary_v3', N'V') IS NULL
       OR OBJECT_ID(N'dbo.vw_sales_accounting_summary_v3', N'V') IS NULL
       OR OBJECT_ID(N'dbo.vw_sales_accounting_ledger_v3', N'V') IS NULL
    BEGIN
        THROW 54001, N'Seed 中止：缺少帳務 View，請確認 V5 重建腳本已完整執行。', 1;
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
          AND c.[precision] = 14
          AND c.[scale] = 2
          AND c.[is_nullable] = 0
    )
    BEGIN
        THROW 54024, N'Seed 中止：dbo.orders.total_amount 必須為 DECIMAL(14,2) NOT NULL。', 1;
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
       2. 補充非業務職務、員工與帳務 Demo 帳號
       010_sales_demo_seed.sql 只建立五位銷售人員；
       本腳本補充採購與財務人員，但不建立 salesperson 紀錄。
       ------------------------------------------------------------------------ */
    MERGE [dbo].[employee_positions] AS target
    USING
    (
        VALUES
        (CONVERT(VARCHAR(50), N'採購專員'), CONVERT(VARCHAR(200), N'負責車源洽談、估價與採購流程')),
        (CONVERT(VARCHAR(50), N'財務專員'), CONVERT(VARCHAR(200), N'負責帳務建檔、收付款與覆核'))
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

    DECLARE @procurement_position_id TINYINT =
    (
        SELECT TOP (1) [position_id]
        FROM [dbo].[employee_positions]
        WHERE [position_name] = CONVERT(VARCHAR(50), N'採購專員')
    );

    DECLARE @finance_position_id TINYINT =
    (
        SELECT TOP (1) [position_id]
        FROM [dbo].[employee_positions]
        WHERE [position_name] = CONVERT(VARCHAR(50), N'財務專員')
    );

    IF @procurement_position_id IS NULL OR @finance_position_id IS NULL
    BEGIN
        THROW 54002, N'Seed 中止：採購或財務職務建立失敗。', 1;
    END;

    IF NOT EXISTS
    (
        SELECT 1
        FROM [dbo].[employees]
        WHERE [national_id] = 'P000000001'
    )
    BEGIN
        IF EXISTS
        (
            SELECT 1
            FROM [dbo].[employees]
            WHERE [employee_email] = 'procurement.demo@carerp.test'
        )
        BEGIN
            THROW 54003, N'Seed 中止：採購 Demo Email 已被其他員工使用。', 1;
        END;

        INSERT INTO [dbo].[employees]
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
            CONVERT(VARCHAR(50), N'林志豪'),
            'P000000001',
            '0900000006',
            'procurement.demo@carerp.test',
            @procurement_position_id,
            'ACTIVE',
            CONVERT(VARCHAR(500), N'採購與車源 Demo 專用員工'),
            CAST('2026-05-01T09:00:00' AS DATETIME),
            CAST('2026-05-01T09:00:00' AS DATETIME)
        );
    END;

    IF NOT EXISTS
    (
        SELECT 1
        FROM [dbo].[employees]
        WHERE [national_id] = 'F000000001'
    )
    BEGIN
        IF EXISTS
        (
            SELECT 1
            FROM [dbo].[employees]
            WHERE [employee_email] = 'finance.demo@carerp.test'
        )
        BEGIN
            THROW 54004, N'Seed 中止：財務 Demo Email 已被其他員工使用。', 1;
        END;

        INSERT INTO [dbo].[employees]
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
            CONVERT(VARCHAR(50), N'陳雅雯'),
            'F000000001',
            '0900000007',
            'finance.demo@carerp.test',
            @finance_position_id,
            'ACTIVE',
            CONVERT(VARCHAR(500), N'財務與帳務 Demo 專用員工'),
            CAST('2026-05-01T09:00:00' AS DATETIME),
            CAST('2026-05-01T09:00:00' AS DATETIME)
        );
    END;

    DECLARE @procurement_employee_id VARCHAR(6) =
    (
        SELECT TOP (1) [employee_id]
        FROM [dbo].[employees]
        WHERE [national_id] = 'P000000001'
    );

    DECLARE @finance_employee_id VARCHAR(6) =
    (
        SELECT TOP (1) [employee_id]
        FROM [dbo].[employees]
        WHERE [national_id] = 'F000000001'
    );

    IF @procurement_employee_id IS NULL OR @finance_employee_id IS NULL
    BEGIN
        THROW 54005, N'Seed 中止：採購或財務 Demo 員工解析失敗。', 1;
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
        THROW 54006, N'Seed 中止：找不到啟用中的 ACCOUNTING 角色。', 1;
    END;

    IF NOT EXISTS
    (
        SELECT 1
        FROM [dbo].[user_accounts]
        WHERE [employee_id] = @finance_employee_id
          AND [account] = 'finance.demo'
    )
    BEGIN
        IF EXISTS
        (
            SELECT 1
            FROM [dbo].[user_accounts]
            WHERE [employee_id] = @finance_employee_id
               OR [account] = 'finance.demo'
        )
        BEGIN
            THROW 54007, N'Seed 中止：finance.demo 帳號或財務員工已有其他帳號關聯。', 1;
        END;

        INSERT INTO [dbo].[user_accounts]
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
            @finance_employee_id,
            'finance.demo',
            'demo123',
            @accounting_role_id,
            1,
            NULL,
            CAST('2026-05-01T09:00:00' AS DATETIME2(0)),
            CAST('2026-05-01T09:00:00' AS DATETIME2(0))
        );
    END;

    DECLARE @created_by_user_id BIGINT =
    (
        SELECT TOP (1) [user_id]
        FROM [dbo].[user_accounts]
        WHERE [employee_id] = @finance_employee_id
          AND [account] = 'finance.demo'
    );

    IF @created_by_user_id IS NULL
    BEGIN
        THROW 54008, N'Seed 中止：找不到 finance.demo 的 user_id。', 1;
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
        [purchase_price] DECIMAL(14,2) NOT NULL,
        [maintenance_item] NVARCHAR(500) NOT NULL,
        [maintenance_cost] DECIMAL(14,2) NOT NULL,
        [maintenance_start_date] DATE NOT NULL,
        [maintenance_complete_date] DATE NOT NULL,
        [order_delivery_date] DATE NOT NULL,
        [total_amount] DECIMAL(14,2) NOT NULL,
        [deposit_amount] DECIMAL(12,2) NOT NULL,
        [payment_method] VARCHAR(30) NOT NULL,
        [seller_type] VARCHAR(20) NULL,
        [seller_name] NVARCHAR(100) NOT NULL,
        [acquisition_source_code] VARCHAR(30) NULL,
        [commission_amount] DECIMAL(14,2) NOT NULL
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
        1060000.00,
        N'全車油水保養、外觀美容與交車檢查',
        42000.00,
        '2026-05-15',
        '2026-05-18',
        '2026-06-25',
        1345000.00,
        120000.00,
        'LOAN',
        'DEALER',
        N'北城車業',
        'DEALER_TRANSFER',
        24000.00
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
        1080000.00,
        N'輪胎更新、煞車耗材更換與交車美容',
        55000.00,
        '2026-05-20',
        '2026-05-24',
        '2026-06-25',
        1300000.00,
        150000.00,
        'CASH',
        'INDIVIDUAL',
        N'吳俊傑',
        'DIRECT_PURCHASE',
        26000.00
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
        1090000.00,
        N'底盤檢查、例行保養與內裝整理',
        40000.00,
        '2026-05-27',
        '2026-05-30',
        '2026-06-25',
        1345000.00,
        180000.00,
        'CREDIT',
        'DEALER',
        N'新都汽車',
        'DEALER_TRANSFER',
        24000.00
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
        THROW 54010, N'Seed 中止：找不到 015_vehicle_demo_seed.sql 的指定車籍，請依正確順序重建資料。', 1;
    END;

    CREATE TABLE #case_context
    (
        [case_code] VARCHAR(12) NOT NULL PRIMARY KEY,
        [opportunity_id] VARCHAR(6) NOT NULL,
        [quoted_amount] DECIMAL(12,2) NOT NULL,
        [customer_id] VARCHAR(6) NOT NULL,
        [salesperson_id] VARCHAR(6) NOT NULL,
        [vehicle_id] VARCHAR(6) NOT NULL,
        [procurement_date] DATE NOT NULL,
        [purchase_price] DECIMAL(14,2) NOT NULL,
        [maintenance_item] NVARCHAR(500) NOT NULL,
        [maintenance_cost] DECIMAL(14,2) NOT NULL,
        [maintenance_start_date] DATE NOT NULL,
        [maintenance_complete_date] DATE NOT NULL,
        [order_delivery_date] DATE NOT NULL,
        [total_amount] DECIMAL(14,2) NOT NULL,
        [deposit_amount] DECIMAL(12,2) NOT NULL,
        [payment_method] VARCHAR(30) NOT NULL,
        [seller_type] VARCHAR(20) NULL,
        [seller_name] NVARCHAR(100) NOT NULL,
        [acquisition_source_code] VARCHAR(30) NULL,
        [commission_amount] DECIMAL(14,2) NOT NULL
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
       4. 採購案件、整備紀錄與成交訂單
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
        0.00,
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
           OR ABS(procurement.[purchase_price] - context.[purchase_price]) > 0.01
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
           OR ABS(maintenance.[cost] - context.[maintenance_cost]) > 0.01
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
           OR ABS(sales_order.[total_amount] - context.[total_amount]) > 0.01
           OR ABS(sales_order.[deposit_amount] - context.[deposit_amount]) > 0.01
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
              ) > 0.01
           OR ABS
              (
                  summary.[gross_profit]
                  - (
                        sales_order.[total_amount]
                        - context.[purchase_price]
                        - context.[maintenance_cost]
                    )
              ) > 0.01
           OR ABS
              (
                  summary.[contribution_profit]
                  - (
                        sales_order.[total_amount]
                        - context.[purchase_price]
                        - context.[maintenance_cost]
                        - context.[commission_amount]
                    )
              ) > 0.01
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
              ABS(summary.[payable_amount] - summary.[net_cash_paid]) > 0.01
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
    'procurements' AS [table_name],
    COUNT(*) AS [row_count]
FROM [dbo].[procurements]
UNION ALL
SELECT 'vehicle_maintenance', COUNT(*) FROM [dbo].[vehicle_maintenance]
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
