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
            'x732542@gmail.com',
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
            'x732542@gmail.com',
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
            'x732542@gmail.com',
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
                'x732542@gmail.com',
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
