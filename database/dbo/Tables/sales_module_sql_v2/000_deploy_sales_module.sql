USE [CarERP];
GO

-- SQLCMD mode deploy order:
:r .\110_create_employee_positions_v2.sql
:r .\120_create_employees_v2.sql
:r .\130_create_salespersons_v2.sql
:r .\900_insert_salespersons_demo.sql
GO
