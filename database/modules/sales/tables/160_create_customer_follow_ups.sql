SET NOCOUNT ON;
SET XACT_ABORT ON;
GO
IF OBJECT_ID(N'dbo.customer_follow_ups', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.customer_follow_ups (
        follow_up_id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT pk_customer_follow_ups PRIMARY KEY,
        follow_up_code VARCHAR(20) NOT NULL CONSTRAINT uq_customer_follow_ups_code UNIQUE,
        customer_id BIGINT NOT NULL,
        opportunity_id BIGINT NULL,
        salesperson_id VARCHAR(6) NOT NULL,
        scheduled_at DATETIMEOFFSET(0) NOT NULL,
        follow_up_type_code VARCHAR(40) NOT NULL,
        purpose NVARCHAR(300) NOT NULL,
        priority_code VARCHAR(20) NOT NULL,
        status_code VARCHAR(20) NOT NULL,
        completed_at DATETIMEOFFSET(0) NULL,
        cancelled_at DATETIMEOFFSET(0) NULL,
        result NVARCHAR(300) NULL,
        completion_summary NVARCHAR(500) NULL,
        note NVARCHAR(500) NULL,
        created_at DATETIMEOFFSET(0) NOT NULL,
        updated_at DATETIMEOFFSET(0) NOT NULL,
        CONSTRAINT fk_followups_customer FOREIGN KEY (customer_id) REFERENCES dbo.customers(customer_id),
        CONSTRAINT fk_followups_opportunity FOREIGN KEY (opportunity_id) REFERENCES dbo.sales_opportunities(opportunity_id),
        CONSTRAINT fk_followups_salesperson FOREIGN KEY (salesperson_id) REFERENCES dbo.salespersons(salesperson_id),
        CONSTRAINT fk_followups_type FOREIGN KEY (follow_up_type_code) REFERENCES dbo.activity_types(type_code),
        CONSTRAINT ck_followups_priority CHECK (priority_code IN ('normal','high','urgent')),
        CONSTRAINT ck_followups_status CHECK (status_code IN ('scheduled','completed','cancelled'))
    );
    CREATE INDEX ix_followups_salesperson_schedule ON dbo.customer_follow_ups(salesperson_id, status_code, scheduled_at);
END;
GO
