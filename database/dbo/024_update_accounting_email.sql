USE [CarERP];
GO

SET XACT_ABORT ON;
GO

BEGIN TRANSACTION;

IF EXISTS (
    SELECT 1
    FROM [dbo].[employees]
    WHERE [employee_email] = 'sunny227484@gmail.com'
      AND [employee_id] <> (
          SELECT ua.[employee_id]
          FROM [dbo].[user_accounts] ua
          INNER JOIN [dbo].[roles] r ON r.[role_id] = ua.[role_id]
          WHERE ua.[account] = 'accounting'
            AND r.[role_code] = 'ACCOUNTING'
      )
)
BEGIN
    THROW 52003, N'Email sunny227484@gmail.com 已被其他員工使用。', 1;
END;

UPDATE employee
SET
    employee.[employee_email] = 'sunny227484@gmail.com',
    employee.[updated_at] = SYSDATETIME()
FROM [dbo].[employees] employee
INNER JOIN [dbo].[user_accounts] account
    ON account.[employee_id] = employee.[employee_id]
INNER JOIN [dbo].[roles] role
    ON role.[role_id] = account.[role_id]
WHERE account.[account] = 'accounting'
  AND role.[role_code] = 'ACCOUNTING';

IF @@ROWCOUNT <> 1
BEGIN
    THROW 52004, N'找不到唯一的 ACCOUNTING 帳號 accounting。', 1;
END;

COMMIT TRANSACTION;
GO
