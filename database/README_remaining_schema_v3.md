# CarERP 其餘模組 Schema v3

本套件補齊車輛、文件與全域部署骨架，保留專案既有 `database/...` 相對路徑。

## 來源

- `vehicles`：原版 `vehicles.sql`
- `documents`：原版 `documents.sql`
- 全域部署：整合業務 v3 與帳務 v3 的獨立部署入口

本套件不是憑空建立，資料表內容以原有 Schema 為基準，加入 v3 目錄、中文來源標頭及 SQL Server `MS_Description`。

## 使用方式

將三份 ZIP 依序解壓至 `CarERP_V2` 根目錄：

1. `CarERP_database_sales_v3_commented.zip`
2. `CarERP_database_accounting_v3_commented.zip`
3. `CarERP_database_remaining_v3_commented.zip`

全域 SQLCMD 入口：

`database/deployment/000_deploy_schema_v3.sql`

## 重要限制

這是檔案整合骨架，交付時未執行資料庫。實際部署前仍須在測試資料庫驗證 FK 型別、執行順序、Seed 與 View。

正式全域部署不包含 demo seed 與 migration。
