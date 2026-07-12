:ON ERROR EXIT

-- File: 010_deploy_sales_schema_v3.sql
-- Version: v3
-- Module: deployment/sales
-- Purpose: Deploy the formal shared employee/customer and sales workflow tables for Schema v3.
-- Database: CarERP
-- Dependencies: SQLCMD mode; referenced shared and sales module scripts
-- Execution order: 010
-- 中文整合來源說明：整合共用人員、客戶主檔與銷售流程正式資料表，供全域 v3 部署入口引用。
:r ..\modules\shared\employees\001_create_employee_positions_v3.sql
:r ..\modules\shared\employees\010_create_employees_v3.sql
:r ..\modules\shared\customers\001_create_customer_sources_v3.sql
:r ..\modules\shared\customers\002_create_customer_statuses_v3.sql
:r ..\modules\sales\tables\040_create_salespersons_v3.sql
:r ..\modules\shared\customers\050_create_customers_v3.sql
:r ..\modules\sales\dictionaries\060_create_sales_dictionaries_v3.sql
:r ..\modules\sales\tables\070_create_customer_assignments_v3.sql
:r ..\modules\sales\tables\080_create_sales_opportunities_v3.sql
:r ..\modules\sales\tables\090_create_sales_activities_v3.sql
:r ..\modules\sales\tables\100_create_customer_follow_ups_v3.sql
:r .\170_add_sales_extended_properties_v3.sql
