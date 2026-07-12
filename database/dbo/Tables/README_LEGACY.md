# Legacy SQL 說明

此目錄（`database/dbo/Tables`）為舊版 SQL 保存區，僅供歷史用途。

- 原版分檔（Schema v1）已停止作為正式部署來源。
- `sales_module_sql_v2`（Sales Schema v2）已停止作為正式部署來源。
- 正式部署入口僅為：`database/deployment/000_deploy_schema_v3.sql`。
- 舊檔僅供差異比對、Migration 分析與歷史回溯。
- 不應在新資料庫中單獨執行任一舊版 SQL 檔案。
- Legacy 檔案仍可能與 Schema v3 建立同名 `dbo` 物件，若誤執行將造成衝突風險。
