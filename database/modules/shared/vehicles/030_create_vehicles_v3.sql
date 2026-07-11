-- =====================================================================
-- File: 030_create_vehicles_v3.sql
-- Version: v3
-- Module: shared/vehicles
-- Purpose: Define the formal shared vehicles table for Schema v3 deployments.
-- Database: CarERP
-- Dependencies: none
-- Execution order: 030
-- 中文整合來源說明：以專案既有車輛主檔為基礎收斂為正式 v3 共用資料表，供訂單、採購、帳務與文件模組共用。
-- =====================================================================

CREATE TABLE [dbo].[vehicles] (
    [vehicle_seq]      INT           IDENTITY (1, 1) NOT NULL,
    [vehicle_id]       AS            (CONVERT([varchar](6),'VEH'+right('000'+CONVERT([varchar](3),[vehicle_seq]),(3)))) PERSISTED NOT NULL,
    [vin]              VARCHAR (17)  NOT NULL,
    [license_plate]    VARCHAR (15)  NULL,
    [brand]            VARCHAR (50)  NOT NULL,
    [model_name]       VARCHAR (50)  NOT NULL,
    [manufacture_year] SMALLINT      NOT NULL,
    [color]            VARCHAR (20)  NULL,
    [displacement]     INT           NULL,
    [mileage]          INT           DEFAULT ((0)) NOT NULL,
    [current_status]   VARCHAR (30)  DEFAULT ('STOCK') NOT NULL,
    [note]             VARCHAR (500) NULL,
    [created_at]       DATETIME      DEFAULT (getdate()) NOT NULL,
    [updated_at]       DATETIME      DEFAULT (getdate()) NOT NULL,
    [price]            INT           NOT NULL,
    PRIMARY KEY CLUSTERED ([vehicle_id] ASC),
    CONSTRAINT [uq_vehicles_vin] UNIQUE NONCLUSTERED ([vin] ASC)
);
GO
