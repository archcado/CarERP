-- =====================================================================
-- File: 140_create_documents_v3.sql
-- Version: v3
-- Module: documents
-- Purpose: Define the formal shared documents table for Schema v3 deployments.
-- Database: CarERP
-- Dependencies: vehicles, customers, orders, procurements, employees
-- Execution order: 140
-- 中文整合來源說明：以專案既有文件管理主檔為基礎收斂為正式 v3 共用資料表，並對齊訂單與採購編號長度。
-- =====================================================================

CREATE TABLE [dbo].[documents] (
    [document_seq]   INT           IDENTITY (1, 1) NOT NULL,
    [document_id]    AS            (CONVERT([varchar](6),'DOC'+right('000'+CONVERT([varchar](3),[document_seq]),(3)))) PERSISTED NOT NULL,
    [vehicle_id]     VARCHAR (6)   NULL,
    [customer_id]    VARCHAR (6)   NULL,
    [order_id]       VARCHAR (12)  NULL,
    [procurement_id] VARCHAR (12)  NULL,
    [employee_id]    VARCHAR (6)   NOT NULL,
    [doc_type]       VARCHAR (50)  NOT NULL,
    [file_path]      VARCHAR (255) NOT NULL,
    [note]           VARCHAR (500) NULL,
    [created_at]     DATETIME      DEFAULT (getdate()) NOT NULL,
    [updated_at]     DATETIME      DEFAULT (getdate()) NOT NULL,
    [sign_date]      DATETIME      NOT NULL,
    [customer_sign]  INT           NOT NULL,
    [sale_sign]      INT           NOT NULL,
    PRIMARY KEY CLUSTERED ([document_id] ASC),
    CONSTRAINT [fk_documents_customer] FOREIGN KEY ([customer_id]) REFERENCES [dbo].[customers] ([customer_id]),
    CONSTRAINT [fk_documents_employee] FOREIGN KEY ([employee_id]) REFERENCES [dbo].[employees] ([employee_id]),
    CONSTRAINT [fk_documents_order] FOREIGN KEY ([order_id]) REFERENCES [dbo].[orders] ([order_id]),
    CONSTRAINT [fk_documents_procurement] FOREIGN KEY ([procurement_id]) REFERENCES [dbo].[procurements] ([procurement_id]),
    CONSTRAINT [fk_documents_vehicle] FOREIGN KEY ([vehicle_id]) REFERENCES [dbo].[vehicles] ([vehicle_id])
);
GO
