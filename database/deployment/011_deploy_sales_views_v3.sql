:ON ERROR EXIT

-- File: 011_deploy_sales_views_v3.sql
-- Version: v3
-- Module: deployment/sales
-- Purpose: Deploy the formal sales compatibility and reporting views for Schema v3.
-- Database: CarERP
-- Dependencies: sales/shared/orders tables already created; SQLCMD mode
-- Execution order: 011
-- 中文整合來源說明：集中部署銷售前端相容與統計 View，避免與主表建置順序交錯。

:r ..\modules\sales\views\150_create_sales_views_v3.sql
