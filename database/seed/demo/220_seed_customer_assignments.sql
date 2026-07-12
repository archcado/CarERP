SET NOCOUNT ON;
SET XACT_ABORT ON;
GO
IF EXISTS (SELECT 1 FROM (VALUES (N'sales01@carerp.test'),(N'sales02@carerp.test'),(N'sales03@carerp.test'),(N'sales04@carerp.test'),(N'sales05@carerp.test')) required(employee_email) WHERE NOT EXISTS (SELECT 1 FROM dbo.employees e JOIN dbo.salespersons s ON s.employee_id=e.employee_id WHERE e.employee_email=required.employee_email))
    THROW 51001, N'缺少五位 Demo 業務，請先執行 990_seed_demo_salespersons_v3.sql。', 1;
GO
MERGE dbo.customer_assignments AS target
USING (SELECT raw.*, c.customer_id, s.salesperson_id FROM (VALUES
        (N'A001', N'C001', N'sales01@carerp.test', N'2026-05-08T10:00:00+08:00', NULL, 1, N'systemMigration', N''),
        (N'A002', N'C002', N'sales01@carerp.test', N'2026-05-15T10:00:00+08:00', NULL, 1, N'systemMigration', N''),
        (N'A003', N'C003', N'sales01@carerp.test', N'2026-05-22T10:00:00+08:00', NULL, 1, N'systemMigration', N''),
        (N'A004', N'C004', N'sales01@carerp.test', N'2026-05-01T10:00:00+08:00', NULL, 1, N'systemMigration', N''),
        (N'A005', N'C005', N'sales01@carerp.test', N'2026-05-08T10:00:00+08:00', NULL, 1, N'systemMigration', N''),
        (N'A006', N'C006', N'sales01@carerp.test', N'2026-05-15T10:00:00+08:00', NULL, 1, N'systemMigration', N''),
        (N'A007', N'C007', N'sales01@carerp.test', N'2026-05-22T10:00:00+08:00', NULL, 1, N'systemMigration', N''),
        (N'A008', N'C008', N'sales01@carerp.test', N'2026-05-01T10:00:00+08:00', NULL, 1, N'systemMigration', N''),
        (N'A009', N'C009', N'sales02@carerp.test', N'2026-05-08T10:00:00+08:00', NULL, 1, N'systemMigration', N''),
        (N'A010', N'C010', N'sales02@carerp.test', N'2026-05-15T10:00:00+08:00', NULL, 1, N'systemMigration', N''),
        (N'A011', N'C011', N'sales02@carerp.test', N'2026-05-22T10:00:00+08:00', NULL, 1, N'systemMigration', N''),
        (N'A012', N'C012', N'sales02@carerp.test', N'2026-05-01T10:00:00+08:00', NULL, 1, N'systemMigration', N''),
        (N'A013', N'C013', N'sales02@carerp.test', N'2026-05-08T10:00:00+08:00', NULL, 1, N'systemMigration', N''),
        (N'A014', N'C014', N'sales02@carerp.test', N'2026-05-15T10:00:00+08:00', NULL, 1, N'systemMigration', N''),
        (N'A015', N'C015', N'sales02@carerp.test', N'2026-05-22T10:00:00+08:00', NULL, 1, N'systemMigration', N''),
        (N'A016', N'C016', N'sales03@carerp.test', N'2026-05-01T10:00:00+08:00', NULL, 1, N'systemMigration', N''),
        (N'A017', N'C017', N'sales03@carerp.test', N'2026-05-08T10:00:00+08:00', NULL, 1, N'systemMigration', N''),
        (N'A018', N'C018', N'sales03@carerp.test', N'2026-05-15T10:00:00+08:00', NULL, 1, N'systemMigration', N''),
        (N'A019', N'C019', N'sales03@carerp.test', N'2026-05-22T10:00:00+08:00', NULL, 1, N'systemMigration', N''),
        (N'A020', N'C020', N'sales03@carerp.test', N'2026-05-01T10:00:00+08:00', NULL, 1, N'systemMigration', N''),
        (N'A021', N'C021', N'sales03@carerp.test', N'2026-05-08T10:00:00+08:00', NULL, 1, N'systemMigration', N''),
        (N'A022', N'C022', N'sales03@carerp.test', N'2026-05-15T10:00:00+08:00', NULL, 1, N'systemMigration', N''),
        (N'A023', N'C023', N'sales04@carerp.test', N'2026-05-22T10:00:00+08:00', NULL, 1, N'systemMigration', N''),
        (N'A024', N'C024', N'sales04@carerp.test', N'2026-05-01T10:00:00+08:00', NULL, 1, N'systemMigration', N''),
        (N'A025', N'C025', N'sales04@carerp.test', N'2026-05-08T10:00:00+08:00', NULL, 1, N'systemMigration', N''),
        (N'A026', N'C026', N'sales04@carerp.test', N'2026-05-15T10:00:00+08:00', NULL, 1, N'systemMigration', N''),
        (N'A027', N'C027', N'sales04@carerp.test', N'2026-05-22T10:00:00+08:00', NULL, 1, N'systemMigration', N''),
        (N'A028', N'C028', N'sales04@carerp.test', N'2026-05-01T10:00:00+08:00', NULL, 1, N'systemMigration', N''),
        (N'A029', N'C029', N'sales04@carerp.test', N'2026-05-08T10:00:00+08:00', NULL, 1, N'systemMigration', N''),
        (N'A030', N'C030', N'sales05@carerp.test', N'2026-05-15T10:00:00+08:00', NULL, 1, N'systemMigration', N''),
        (N'A031', N'C031', N'sales05@carerp.test', N'2026-05-22T10:00:00+08:00', NULL, 1, N'systemMigration', N''),
        (N'A032', N'C032', N'sales05@carerp.test', N'2026-05-01T10:00:00+08:00', NULL, 1, N'systemMigration', N''),
        (N'A033', N'C033', N'sales05@carerp.test', N'2026-05-08T10:00:00+08:00', NULL, 1, N'systemMigration', N''),
        (N'A034', N'C034', N'sales05@carerp.test', N'2026-05-15T10:00:00+08:00', NULL, 1, N'systemMigration', N''),
        (N'A035', N'C035', N'sales05@carerp.test', N'2026-05-22T10:00:00+08:00', NULL, 1, N'systemMigration', N''),
        (N'A036', N'C036', N'sales05@carerp.test', N'2026-05-01T10:00:00+08:00', NULL, 1, N'systemMigration', N'')
) AS raw (assignment_code,customer_code,employee_email,assigned_at,unassigned_at,is_current,assignment_source_code,note)
JOIN dbo.customers c ON c.customer_code=raw.customer_code
JOIN dbo.employees e ON e.employee_email=raw.employee_email
JOIN dbo.salespersons s ON s.employee_id=e.employee_id) AS source
ON target.assignment_code=source.assignment_code
WHEN MATCHED THEN UPDATE SET salesperson_id=source.salesperson_id,assigned_at=source.assigned_at,unassigned_at=source.unassigned_at,is_current=source.is_current,assignment_source_code=source.assignment_source_code,note=source.note
WHEN NOT MATCHED THEN INSERT (assignment_code,customer_id,salesperson_id,assigned_at,unassigned_at,is_current,assignment_source_code,note) VALUES (source.assignment_code,source.customer_id,source.salesperson_id,source.assigned_at,source.unassigned_at,source.is_current,source.assignment_source_code,source.note);
GO
