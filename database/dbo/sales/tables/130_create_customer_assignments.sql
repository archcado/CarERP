SET NOCOUNT ON;
SET XACT_ABORT ON;
GO
IF OBJECT_ID(N'dbo.customer_assignments', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.customer_assignments (
        assignment_id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT pk_customer_assignments PRIMARY KEY,
        assignment_code VARCHAR(20) NOT NULL CONSTRAINT uq_customer_assignments_code UNIQUE,
        customer_id BIGINT NOT NULL,
        salesperson_id VARCHAR(6) NOT NULL,
        assigned_at DATETIMEOFFSET(0) NOT NULL,
        unassigned_at DATETIMEOFFSET(0) NULL,
        is_current BIT NOT NULL,
        assignment_source_code VARCHAR(40) NOT NULL,
        note NVARCHAR(500) NULL,
        CONSTRAINT fk_assignments_customer FOREIGN KEY (customer_id) REFERENCES dbo.customers(customer_id),
        CONSTRAINT fk_assignments_salesperson FOREIGN KEY (salesperson_id) REFERENCES dbo.salespersons(salesperson_id),
        CONSTRAINT fk_assignments_source FOREIGN KEY (assignment_source_code) REFERENCES dbo.assignment_sources(source_code),
        CONSTRAINT ck_assignments_dates CHECK (unassigned_at IS NULL OR unassigned_at >= assigned_at)
    );
    CREATE UNIQUE INDEX ux_assignments_current_customer ON dbo.customer_assignments(customer_id) WHERE is_current = 1;
    CREATE INDEX ix_assignments_salesperson_current ON dbo.customer_assignments(salesperson_id, is_current);
END;
GO
