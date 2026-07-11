:ON ERROR EXIT

-- File: 020_deploy_accounting_schema_v3.sql
-- Version: v3
-- Module: deployment/accounting
-- Purpose: Deploy the formal auth, orders, procurement, accounting schema objects and accounting base seed for Schema v3.
-- Database: CarERP
-- Dependencies: SQLCMD mode; sales/shared/vehicles tables already created
-- Execution order: 020
-- 中文整合來源說明：整合驗證、訂單、採購、帳務主檔與正式帳務字典 seed，供全域 v3 部署入口引用。
:r ..\modules\auth\020_create_auth_tables_v3.sql
:r ..\modules\orders\110_create_orders_v3.sql
:r ..\modules\procurement\120_create_procurement_tables_v3.sql
:r ..\modules\accounting\130_create_accounting_tables_v3.sql
:r ..\seed\base\920_seed_roles_v3.sql
:r ..\seed\base\930_seed_accounting_dictionaries_v3.sql
:r ..\modules\accounting\150_create_accounting_views_v3.sql
:r .\180_add_accounting_extended_properties_v3.sql
