select * FROM customers;
-- select * FROM customer_sources;
select * FROM customer_statuses;
select * FROM sales_stages;



DELETE FROM customers;
DELETE FROM customer_sources;
DELETE FROM customer_statuses;
-- DELETE FROM sales_stages;


-- === 🌟 依外鍵關係精準清除三張資料表的資料 ===

-- 1. 先清除最底層的客戶主資料表（因為它引用了另外兩張表的 ID，必須最先清空）
DELETE FROM dbo.customers;

-- 2. 接著清除客戶來源設定表
DELETE FROM dbo.customer_sources;

-- 3. 最後清除客戶狀態設定表
DELETE FROM dbo.customer_statuses;







-- 1. 如果資料庫還在就先刪除
IF EXISTS (SELECT name FROM sys.databases WHERE name = 'CarERP')
BEGIN
    ALTER DATABASE CarERP SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE CarERP;
END

-- 2. 清除硬碟中可能卡住的舊檔案並重新建立
EXEC sp_configure 'show advanced options', 1;
RECONFIGURE;
EXEC sp_configure 'xp_cmdshell', 1;
RECONFIGURE;
GO

-- 刪除卡在資料夾裡的舊實體檔案
EXEC xp_cmdshell 'del "C:\Program Files\Microsoft SQL Server\MSSQL17.SQLEXPRESS\MSSQL\DATA\CarERP.mdf"';
EXEC xp_cmdshell 'del "C:\Program Files\Microsoft SQL Server\MSSQL17.SQLEXPRESS\MSSQL\DATA\CarERP_log.ldf"';
GO

-- 3. 重新建立全新的 CarERP 資料庫
CREATE DATABASE CarERP;
GO






USE CarERP;
GO








-- 麻煩在資料庫（SSMS 或你用的工具）直接下這條不含隱藏條件的驗證 SQL，看看結果：
-- 這樣可以抓出「單純日期符合」的真實筆數，跟你算的 18 筆比對。

SELECT customer_id, customer_name, customer_created_at
FROM customers
WHERE customer_is_deleted = 0
  AND customer_created_at BETWEEN '2026-05-31 00:00:00' AND '2026-07-01 23:59:59'
ORDER BY customer_id;


-- 然後再下這條，看看隱藏條件加進來後篩掉/加入了哪些客戶：
-- 把這兩條查出來的筆數和名單截圖給我，我們就能精準比對出：到底是「日期篩選本身有誤差」，還是「隱藏條件把你原本沒預期的客戶也算進來了」。


SELECT c.customer_id, c.customer_name, c.customer_created_at, o.order_status, so.stage_code
FROM customers c
LEFT JOIN (
    SELECT customer_id, order_status,
           ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY created_at DESC) AS rn
    FROM orders
    WHERE order_status <> 'CANCELLED'
) o ON o.customer_id = c.customer_id AND o.rn = 1
LEFT JOIN (
    SELECT customer_id, stage_code,
           ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY created_at DESC) AS rn
    FROM sales_opportunities
) so ON so.customer_id = c.customer_id AND so.rn = 1
WHERE c.customer_is_deleted = 0
  AND c.customer_created_at BETWEEN '2026-05-31 00:00:00' AND '2026-07-01 23:59:59'
  AND (o.order_status IS NOT NULL
       OR so.stage_code IN ('assignedCustomer','requirementConfirmed','storeExperienceCompleted','quotationSent'))
ORDER BY c.customer_id;








-- 測試1

SELECT customer_id, customer_name, customer_phone, customer_is_deleted 
FROM customers 
WHERE customer_name LIKE '%王%'


-- 測試2
SELECT customer_is_deleted, COUNT(*) FROM customers GROUP BY customer_is_deleted




-- 測試3
SELECT customer_status_id, status_name, is_active 
FROM customer_statuses 
ORDER BY customer_status_id;


-- 測試4
SELECT * FROM sales_stages ORDER BY stage_code;

-- 測試5
SELECT TOP 5 * FROM vw_customers_frontend;



-- 測試6
EXEC sp_help 'customers';


-- 測試7
SELECT * FROM customers WHERE customer_id = 'CUS081';

EXEC sp_help 'orders';

EXEC sp_help 'vehicles';
EXEC sp_help 'salespersons';

SELECT TOP 3 vehicle_id, brand, model_name FROM vehicles;

SELECT TOP 3 s.salesperson_id, e.employee_name
FROM salespersons s
JOIN employees e ON s.employee_id = e.employee_id;

SELECT * FROM sys.check_constraints WHERE parent_object_id = OBJECT_ID('orders');

現在拿到兩個關鍵資料了：

車輛：VEH001（Toyota Corolla Cross）、VEH002（Toyota RAV4）、VEH003（Toyota Altis）
業務員：S001（王大明）、S002（李佳穎）、S003（陳建宏）

check_constraints 那個查詢有查到 1 筆結果，但螢幕上看到的是欄位標題列（type_desc、definition 等），沒有看到實際內容值，可能是視窗太窄，definition 欄位的內容被卡在畫面外看不到。

麻煩用這個更簡單、只抓關鍵欄位的查詢再跑一次：

SELECT definition FROM sys.check_constraints WHERE parent_object_id = OBJECT_ID('orders');

-- 1.很棒!測試cus081

-- 第一步
INSERT INTO orders (
    customer_id, vehicle_id, salesperson_id,
    total_amount, deposit_amount, payment_method, order_status
)
VALUES (
    'CUS081', 'VEH001', 'S001',
    800000, 50000, 'CASH', 'PENDING'
);

-- 第二步



-- 2.刪除cus0081


-- 第一步：先刪除這筆測試訂單
DELETE FROM orders WHERE customer_id = 'CUS081';

-- 第二步：再刪除這筆測試客戶
DELETE FROM customers WHERE customer_id = 'CUS081';

SELECT * FROM orders WHERE customer_id = 'CUS081';





SELECT * FROM orders WHERE customer_id = 'CUS081';
SELECT * FROM customers WHERE customer_id = 'CUS081';