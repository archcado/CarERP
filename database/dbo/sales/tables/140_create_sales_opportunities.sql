SET NOCOUNT ON;
SET XACT_ABORT ON;
GO
IF OBJECT_ID(N'dbo.sales_opportunities', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.sales_opportunities (
        opportunity_id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT pk_sales_opportunities PRIMARY KEY,
        opportunity_code VARCHAR(20) NOT NULL CONSTRAINT uq_sales_opportunities_code UNIQUE,
        customer_id BIGINT NOT NULL,
        owner_salesperson_id VARCHAR(6) NOT NULL,
        stage_code VARCHAR(40) NOT NULL,
        status_code VARCHAR(30) NOT NULL,
        expected_amount DECIMAL(12,2) NULL,
        quoted_amount DECIMAL(12,2) NULL,
        probability TINYINT NULL,
        created_at DATETIMEOFFSET(0) NOT NULL,
        expected_close_date DATE NULL,
        completed_at DATETIMEOFFSET(0) NULL,
        lost_at DATETIMEOFFSET(0) NULL,
        lost_stage_code VARCHAR(40) NULL,
        closed_at DATETIMEOFFSET(0) NULL,
        lost_reason_code VARCHAR(40) NULL,
        note NVARCHAR(500) NULL,
        CONSTRAINT fk_opportunities_customer FOREIGN KEY (customer_id) REFERENCES dbo.customers(customer_id),
        CONSTRAINT fk_opportunities_salesperson FOREIGN KEY (owner_salesperson_id) REFERENCES dbo.salespersons(salesperson_id),
        CONSTRAINT fk_opportunities_stage FOREIGN KEY (stage_code) REFERENCES dbo.sales_stages(stage_code),
        CONSTRAINT fk_opportunities_status FOREIGN KEY (status_code) REFERENCES dbo.opportunity_statuses(status_code),
        CONSTRAINT fk_opportunities_lost_stage FOREIGN KEY (lost_stage_code) REFERENCES dbo.sales_stages(stage_code),
        CONSTRAINT fk_opportunities_lost_reason FOREIGN KEY (lost_reason_code) REFERENCES dbo.lost_reasons(reason_code),
        CONSTRAINT ck_opportunities_probability CHECK (probability BETWEEN 0 AND 100)
    );
    CREATE INDEX ix_opportunities_owner_stage ON dbo.sales_opportunities(owner_salesperson_id, status_code, stage_code);
    CREATE INDEX ix_opportunities_customer ON dbo.sales_opportunities(customer_id);
END;
GO
