SET NOCOUNT ON;
SET XACT_ABORT ON;
GO

IF OBJECT_ID(N'dbo.sales_stages', N'U') IS NULL
CREATE TABLE dbo.sales_stages (stage_code VARCHAR(40) NOT NULL CONSTRAINT pk_sales_stages PRIMARY KEY, stage_name NVARCHAR(50) NOT NULL, sort_order TINYINT NOT NULL, is_active BIT NOT NULL DEFAULT (1));
GO
IF OBJECT_ID(N'dbo.opportunity_statuses', N'U') IS NULL
CREATE TABLE dbo.opportunity_statuses (status_code VARCHAR(30) NOT NULL CONSTRAINT pk_opportunity_statuses PRIMARY KEY, status_name NVARCHAR(50) NOT NULL, is_active BIT NOT NULL DEFAULT (1));
GO
IF OBJECT_ID(N'dbo.activity_types', N'U') IS NULL
CREATE TABLE dbo.activity_types (type_code VARCHAR(40) NOT NULL CONSTRAINT pk_activity_types PRIMARY KEY, type_name NVARCHAR(50) NOT NULL, is_active BIT NOT NULL DEFAULT (1));
GO
IF OBJECT_ID(N'dbo.assignment_sources', N'U') IS NULL
CREATE TABLE dbo.assignment_sources (source_code VARCHAR(40) NOT NULL CONSTRAINT pk_assignment_sources PRIMARY KEY, source_name NVARCHAR(50) NOT NULL, is_active BIT NOT NULL DEFAULT (1));
GO
IF OBJECT_ID(N'dbo.lost_reasons', N'U') IS NULL
CREATE TABLE dbo.lost_reasons (reason_code VARCHAR(40) NOT NULL CONSTRAINT pk_lost_reasons PRIMARY KEY, reason_name NVARCHAR(50) NOT NULL, is_active BIT NOT NULL DEFAULT (1));
GO
