USE [CarERP];
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;
GO

BEGIN TRY
    BEGIN TRAN;

    IF OBJECT_ID(N'dbo.employee_positions', N'U') IS NULL
        THROW 50100, 'Missing table dbo.employee_positions.', 1;

    IF OBJECT_ID(N'dbo.employees', N'U') IS NULL
        THROW 50101, 'Missing table dbo.employees.', 1;

    IF OBJECT_ID(N'dbo.salespersons', N'U') IS NULL
        THROW 50102, 'Missing table dbo.salespersons.', 1;

    IF NOT EXISTS (SELECT 1 FROM [dbo].[employee_positions] WHERE [position_code] = 'SALES')
    BEGIN
        INSERT INTO [dbo].[employee_positions] (
            [position_code], [position_name], [description], [is_active], [created_at], [updated_at]
        )
        VALUES ('SALES', N'SALES', N'業務人員', 1, SYSDATETIME(), SYSDATETIME());
    END;

    DECLARE @sales_position_id TINYINT;
    SELECT TOP (1) @sales_position_id = [position_id]
    FROM [dbo].[employee_positions]
    WHERE [position_code] = 'SALES'
       OR [position_name] = N'SALES'
    ORDER BY CASE WHEN [position_code] = 'SALES' THEN 0 ELSE 1 END, [position_id];

    IF @sales_position_id IS NULL
        THROW 50103, 'Cannot resolve SALES position_id from dbo.employee_positions.', 1;

    DECLARE @demo_employees TABLE (
        [employee_name] NVARCHAR(50) NOT NULL,
        [employee_email] VARCHAR(100) NOT NULL,
        [employee_phone] VARCHAR(20) NULL
    );

    INSERT INTO @demo_employees ([employee_name], [employee_email], [employee_phone])
    VALUES
        (N'王志明', 'sales01@carerp.test', '0900000001'),
        (N'李佳穎', 'sales02@carerp.test', '0900000002'),
        (N'陳建宏', 'sales03@carerp.test', '0900000003'),
        (N'林雅婷', 'sales04@carerp.test', '0900000004'),
        (N'張家豪', 'sales05@carerp.test', '0900000005');

    INSERT INTO [dbo].[employees] (
        [employee_name],
        [national_id],
        [employee_phone],
        [employee_email],
        [position_id],
        [employment_status],
        [hire_date],
        [birth_date],
        [avatar_url],
        [terminated_at],
        [note],
        [created_at],
        [updated_at]
    )
    SELECT
        d.[employee_name],
        NULL,
        d.[employee_phone],
        d.[employee_email],
        @sales_position_id,
        'active',
        CAST(GETDATE() AS DATE),
        NULL,
        NULL,
        NULL,
        N'Demo sales seed data',
        SYSDATETIME(),
        SYSDATETIME()
    FROM @demo_employees d
    WHERE NOT EXISTS (
        SELECT 1
        FROM [dbo].[employees] e
        WHERE e.[employee_email] = d.[employee_email]
    );

    INSERT INTO [dbo].[salespersons] (
        [employee_id],
        [max_active_opportunities],
        [accepting_assignments],
        [note],
        [created_at],
        [updated_at]
    )
    SELECT
        e.[employee_id],
        20,
        1,
        N'Demo salesperson seed data',
        SYSDATETIME(),
        SYSDATETIME()
    FROM [dbo].[employees] e
    INNER JOIN @demo_employees d
        ON d.[employee_email] = e.[employee_email]
    WHERE NOT EXISTS (
        SELECT 1
        FROM [dbo].[salespersons] s
        WHERE s.[employee_id] = e.[employee_id]
    );

    COMMIT TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRAN;
    THROW;
END CATCH;
GO
