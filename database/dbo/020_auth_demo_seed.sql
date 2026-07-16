/* Local development login accounts. Do not use these passwords in production. */
USE [CarERP];
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;
GO

BEGIN TRY
    BEGIN TRANSACTION;

    MERGE [dbo].[roles] AS target
    USING (VALUES
        ('ADMIN', N'系統管理員', N'全部系統權限', 1),
        ('ACCOUNTING', N'帳務人員', N'帳務與訂單權限', 1),
        ('SALES', N'業務人員', N'業務與客戶權限', 1)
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

    MERGE [dbo].[employee_positions] AS target
    USING (VALUES
        (N'系統管理員', N'系統管理職位'),
        (N'帳務人員', N'帳務部職位')
    ) AS source ([position_name], [description])
      ON target.[position_name] = CONVERT(VARCHAR(50), source.[position_name])
    WHEN MATCHED THEN UPDATE SET
        target.[description] = CONVERT(VARCHAR(200), source.[description])
    WHEN NOT MATCHED THEN
      INSERT ([position_name], [description])
      VALUES (CONVERT(VARCHAR(50), source.[position_name]), CONVERT(VARCHAR(200), source.[description]));

    IF NOT EXISTS (SELECT 1 FROM [dbo].[employees] WHERE [employee_email] = 'admin@carerp.test')
        INSERT INTO [dbo].[employees]
            ([employee_name], [national_id], [employee_phone], [employee_email], [position_id], [employment_status], [note])
        SELECT N'系統管理員', 'A100000001', '0900000101', 'admin@carerp.test', [position_id], 'ACTIVE', N'Local auth demo'
        FROM [dbo].[employee_positions] WHERE [position_name] = CONVERT(VARCHAR(50), N'系統管理員');

    IF NOT EXISTS (SELECT 1 FROM [dbo].[employees] WHERE [employee_email] = 'accounting@carerp.test')
        INSERT INTO [dbo].[employees]
            ([employee_name], [national_id], [employee_phone], [employee_email], [position_id], [employment_status], [note])
        SELECT N'帳務人員', 'A200000002', '0900000102', 'accounting@carerp.test', [position_id], 'ACTIVE', N'Local auth demo'
        FROM [dbo].[employee_positions] WHERE [position_name] = CONVERT(VARCHAR(50), N'帳務人員');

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

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO
