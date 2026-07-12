SET NOCOUNT ON;
SET XACT_ABORT ON;
GO

IF OBJECT_ID(N'dbo.customers', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.customers (
        customer_id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT pk_customers PRIMARY KEY,
        customer_code VARCHAR(20) NOT NULL CONSTRAINT uq_customers_code UNIQUE,
        customer_name NVARCHAR(100) NOT NULL,
        phone VARCHAR(30) NOT NULL,
        email VARCHAR(255) NULL,
        customer_source_code VARCHAR(30) NOT NULL,
        customer_status_code VARCHAR(30) NOT NULL,
        preferred_brand NVARCHAR(80) NULL,
        preferred_model NVARCHAR(100) NULL,
        budget_min DECIMAL(12,2) NULL,
        budget_max DECIMAL(12,2) NULL,
        note NVARCHAR(500) NULL,
        created_at DATETIMEOFFSET(0) NOT NULL,
        updated_at DATETIMEOFFSET(0) NOT NULL CONSTRAINT df_customers_updated DEFAULT (SYSDATETIMEOFFSET()),
        CONSTRAINT fk_customers_source FOREIGN KEY (customer_source_code) REFERENCES dbo.customer_sources(source_code),
        CONSTRAINT fk_customers_status FOREIGN KEY (customer_status_code) REFERENCES dbo.customer_statuses(status_code),
        CONSTRAINT ck_customers_budget CHECK (budget_min IS NULL OR budget_max IS NULL OR budget_min <= budget_max)
    );
    CREATE INDEX ix_customers_status_source ON dbo.customers(customer_status_code, customer_source_code);
    CREATE INDEX ix_customers_name_phone ON dbo.customers(customer_name, phone);
END;
GO
