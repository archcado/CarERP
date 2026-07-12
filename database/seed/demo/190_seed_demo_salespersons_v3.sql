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

    DECLARE @sales_position_id TINYINT;
    SELECT TOP (1) @sales_position_id = [position_id]
    FROM [dbo].[employee_positions]
    WHERE [position_code] = 'SALES'
    ORDER BY [position_id];

    IF @sales_position_id IS NULL
        THROW 50103, 'Cannot resolve SALES position_id from dbo.employee_positions. Ensure employee_positions seed is applied first.', 1;

    DECLARE @demo_employees TABLE (
        [employee_name] NVARCHAR(50) NOT NULL,
        [employee_email] VARCHAR(100) NOT NULL,
        [employee_phone] VARCHAR(20) NULL
    );

    INSERT INTO @demo_employees ([employee_name], [employee_email], [employee_phone])
    VALUES
        (N'王大明', 'sales01@carerp.test', '0900000001'),
        (N'李佳穎', 'sales02@carerp.test', '0900000002'),
        (N'陳建宏', 'sales03@carerp.test', '0900000003'),
        (N'林雅婷', 'sales04@carerp.test', '0900000004'),
        (N'張家豪', 'sales05@carerp.test', '0900000005');

    UPDATE e
    SET
        e.[employee_name] = d.[employee_name],
        e.[employee_phone] = d.[employee_phone],
        e.[position_id] = @sales_position_id,
        e.[employment_status] = 'active',
        e.[hire_date] = CAST('2025-01-01' AS DATE),
        e.[terminated_at] = NULL,
        e.[note] = N'Demo salesperson seed data',
        e.[updated_at] = SYSDATETIME()
    FROM [dbo].[employees] e
    INNER JOIN @demo_employees d
        ON d.[employee_email] = e.[employee_email];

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
        CAST('2025-01-01' AS DATE),
        NULL,
        NULL,
        NULL,
        N'Demo salesperson seed data',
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

    UPDATE s
    SET
        s.[max_active_opportunities] = 20,
        s.[accepting_assignments] = 1,
        s.[note] = N'Demo salesperson seed data',
        s.[updated_at] = SYSDATETIME()
    FROM [dbo].[salespersons] s
    INNER JOIN [dbo].[employees] e
        ON e.[employee_id] = s.[employee_id]
    INNER JOIN @demo_employees d
        ON d.[employee_email] = e.[employee_email];

    COMMIT TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRAN;
    THROW;
END CATCH;
GO
