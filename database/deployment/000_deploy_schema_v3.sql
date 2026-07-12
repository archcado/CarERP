:ON ERROR EXIT

-- File: 000_deploy_schema_v3.sql
-- Version: v3
-- Module: deployment
-- Purpose: Deploy the formal CarERP Schema v3 object set for clean-database provisioning.
-- Database: CarERP
-- Dependencies: SQLCMD mode; all referenced scripts under database/modules, database/seed, and database/deployment
-- Execution order: 000
-- 中文整合來源說明：整合共用、人員、客戶、業務、訂單、採購、帳務、文件與正式註解腳本，不包含 demo seed 與 migration。

-- CarERP Schema v3 全域 SQLCMD 部署入口。
-- 執行位置：database/deployment；必須啟用 SQLCMD mode。

:r .\010_deploy_sales_schema_v3.sql
:r ..\modules\shared\vehicles\030_create_vehicles_v3.sql
:r .\020_deploy_accounting_schema_v3.sql
:r ..\modules\documents\140_create_documents_v3.sql
:r .\011_deploy_sales_views_v3.sql
:r .\160_add_extended_properties_v3.sql
:r .\190_add_remaining_extended_properties_v3.sql

-- 正式部署刻意排除：
-- database/seed/demo/**
-- database/migration/**
