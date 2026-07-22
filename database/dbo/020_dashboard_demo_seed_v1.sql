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
