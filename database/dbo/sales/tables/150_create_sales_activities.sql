SET NOCOUNT ON;
SET XACT_ABORT ON;
GO
IF OBJECT_ID(N'dbo.sales_activities', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.sales_activities (
        activity_id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT pk_sales_activities PRIMARY KEY,
        activity_code VARCHAR(20) NOT NULL CONSTRAINT uq_sales_activities_code UNIQUE,
        customer_id BIGINT NOT NULL,
        opportunity_id BIGINT NULL,
        salesperson_id VARCHAR(6) NOT NULL,
        activity_type_code VARCHAR(40) NOT NULL,
        activity_at DATETIMEOFFSET(0) NOT NULL,
        summary NVARCHAR(200) NOT NULL,
        description NVARCHAR(1000) NULL,
        result NVARCHAR(300) NULL,
        next_follow_up_at DATETIMEOFFSET(0) NULL,
        note NVARCHAR(500) NULL,
        CONSTRAINT fk_activities_customer FOREIGN KEY (customer_id) REFERENCES dbo.customers(customer_id),
        CONSTRAINT fk_activities_opportunity FOREIGN KEY (opportunity_id) REFERENCES dbo.sales_opportunities(opportunity_id),
        CONSTRAINT fk_activities_salesperson FOREIGN KEY (salesperson_id) REFERENCES dbo.salespersons(salesperson_id),
        CONSTRAINT fk_activities_type FOREIGN KEY (activity_type_code) REFERENCES dbo.activity_types(type_code)
    );
    CREATE INDEX ix_activities_customer_time ON dbo.sales_activities(customer_id, activity_at DESC);
END;
GO
