# CarERP 業務模組 Schema v3

本套件保留專案的 `database/...` 相對路徑。請解壓至 `CarERP_V2` 專案根目錄。

本版本以 `sales_module_sql_v2` 為主要模型來源，並結合原版共用資料表相依進行 v3 整理，不是另行憑空建立的 Schema。

## 內容

- 共用人員與客戶主檔
- 業務人員、分配、商機、活動與追蹤資料表
- 業務字典與前端 View
- 中文來源標頭與 SQL Server `MS_Description` 表／重要欄位註解
- 獨立 SQLCMD 部署入口
- 選用的業務人員展示資料

## 部署入口

使用 SQLCMD mode 執行：

`database/deployment/010_deploy_sales_schema_v3.sql`

完整 v3 的 `orders` 建立後，再執行：

`database/deployment/011_deploy_sales_views_v3.sql`

正式環境不會自動執行展示資料：

`database/seed/base/990_seed_demo_salespersons_v3.sql`

## 外部相依

部分訂單與績效 View 需要完整 v3 的 `vehicles` 與 `orders`。若這兩張表尚未建立，請延後執行 View 檔案。

## 整合原則

- 新業務編號採 `S###`。
- 新客戶編號採 `C###`。
- 客戶目前負責業務以 `customer_assignments.is_current = 1` 為準。
- `orders.opportunity_id` 指向 `sales_opportunities`；商機表不保存 `order_id`。
- 本套件不包含舊版 SQL、帳務模組、Git 資料或 Java/前端檔案。
