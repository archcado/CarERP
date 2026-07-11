/*
========================================================================
LEGACY SQL — 已停用，禁止用於正式部署

本檔為舊版 Schema（Sales Schema v2），僅供歷史比對與資料遷移分析。
正式資料庫請使用：

database/deployment/000_deploy_schema_v3.sql

禁止單獨執行本檔，避免與 Schema v3 建立同名資料表。
========================================================================
*/

USE [CarERP];
GO

-- SQLCMD mode deploy order:
:r .\110_create_employee_positions_v2.sql
:r .\120_create_employees_v2.sql
:r .\130_create_salespersons_v2.sql
:r .\900_insert_salespersons_demo.sql
GO
