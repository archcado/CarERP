SET NOCOUNT ON;
SET XACT_ABORT ON;
GO

IF OBJECT_ID(N'dbo.customer_sources', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.customer_sources (
        source_code VARCHAR(30) NOT NULL CONSTRAINT pk_customer_sources PRIMARY KEY,
        source_name NVARCHAR(50) NOT NULL CONSTRAINT uq_customer_sources_name UNIQUE,
        sort_order TINYINT NULL,
        is_active BIT NOT NULL CONSTRAINT df_customer_sources_active DEFAULT (1)
    );
END;
GO

IF OBJECT_ID(N'dbo.customer_statuses', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.customer_statuses (
        status_code VARCHAR(30) NOT NULL CONSTRAINT pk_customer_statuses PRIMARY KEY,
        status_name NVARCHAR(50) NOT NULL CONSTRAINT uq_customer_statuses_name UNIQUE,
        sort_order TINYINT NULL,
        is_active BIT NOT NULL CONSTRAINT df_customer_statuses_active DEFAULT (1)
    );
END;
GO
