-- =====================================================================
-- 檔案：920_seed_roles_v3.sql
-- 版本：Schema v3（帳務、訂單、採購與驗證整合版本）
-- 資料庫：CarERP（SQL Server）
-- 原始依據：原版 Schema、既有銷售資料模型、帳務頁面與 JSON 欄位差異分析
-- 注意：本檔為既有資料模型的整合結果，不是憑空建立
-- =====================================================================

-- File: 920_seed_roles_v3.sql
-- Version: v3
-- Module: seed/base
-- Purpose: Seed authorization roles for user_accounts.
-- Database: CarERP
-- Dependencies: roles
-- Depended by: authentication and authorization
-- Execution order: 920
-- Production/demo classification: production

USE [CarERP];
GO

MERGE [dbo].[roles] AS target
USING (VALUES
    ('ADMIN',   N'管理員', N'管理系統、帳號、覆核與全部模組'),
    ('SALES',   N'業務',   N'管理本人客戶、商機與銷售流程'),
    ('FINANCE', N'財務',   N'管理帳務、覆核、付款與報表')
) AS source ([role_code], [role_name], [description])
ON target.[role_code] = source.[role_code]
WHEN MATCHED THEN UPDATE SET
    [role_name] = source.[role_name],
    [description] = source.[description],
    [is_active] = 1,
    [updated_at] = SYSDATETIME()
WHEN NOT MATCHED THEN INSERT
    ([role_code], [role_name], [description])
    VALUES (source.[role_code], source.[role_name], source.[description]);
GO
