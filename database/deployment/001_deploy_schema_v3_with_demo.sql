-- File: 001_deploy_schema_v3_with_demo.sql
-- Version: v3
-- Module: deployment
-- Purpose: Deploy the formal CarERP Schema v3 set and then load non-production demo salespersons.
-- Database: CarERP
-- Dependencies: 000_deploy_schema_v3.sql, seed/demo/990_seed_demo_salespersons_v3.sql
-- Execution order: 001
-- 中文整合來源說明：以正式 v3 全量部署為基底，額外加入展示用業務 demo seed；刻意不引用 migration。

:ON ERROR EXIT

:r .\000_deploy_schema_v3.sql
:r ..\seed\demo\990_seed_demo_salespersons_v3.sql
