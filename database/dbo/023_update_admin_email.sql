USE [CarERP];
GO

SET XACT_ABORT ON;
GO

BEGIN TRANSACTION;

IF EXISTS (
    SELECT 1
    FROM [dbo].[employees]
    WHERE [employee_email] = 'x732542@gmail.com'
      AND [employee_id] <> (
          SELECT ua.[employee_id]
          FROM [dbo].[user_accounts] ua
          INNER JOIN [dbo].[roles] r ON r.[role_id] = ua.[role_id]
          WHERE ua.[account] = 'admin'
            AND r.[role_code] = 'ADMIN'
      )
)
BEGIN
    THROW 52001, N'Email x732542@gmail.com 已被其他員工使用。', 1;
END;

UPDATE employee
SET
    employee.[employee_email] = 'x732542@gmail.com',
    employee.[updated_at] = SYSDATETIME()
FROM [dbo].[employees] employee
INNER JOIN [dbo].[user_accounts] account
    ON account.[employee_id] = employee.[employee_id]
INNER JOIN [dbo].[roles] role
    ON role.[role_id] = account.[role_id]
WHERE account.[account] = 'admin'
  AND role.[role_code] = 'ADMIN';

IF @@ROWCOUNT <> 1
BEGIN
    THROW 52002, N'找不到唯一的 ADMIN 帳號 admin。', 1;
END;

COMMIT TRANSACTION;
GO

USE [CarERP];

SELECT * FROM dbo.roles;
SELECT user_id, employee_id, account, role_id, is_active
FROM dbo.user_accounts;
SELECT employee_id, employee_name, employee_email
FROM dbo.employees;