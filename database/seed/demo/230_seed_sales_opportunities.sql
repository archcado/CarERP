SET NOCOUNT ON;
SET XACT_ABORT ON;
GO
MERGE dbo.sales_opportunities AS target
USING (SELECT raw.*, c.customer_id, s.salesperson_id FROM (VALUES
        (N'OPP001', N'C001', N'sales01@carerp.test', N'assignedCustomer', N'open', 900000, 850000, 30, N'2026-06-01T09:00:00+08:00', N'2026-07-31', NULL, NULL, NULL, NULL, NULL, N''),
        (N'OPP002', N'C002', N'sales01@carerp.test', N'assignedCustomer', N'open', 950000, 895000, 35, N'2026-06-02T09:00:00+08:00', N'2026-07-31', NULL, NULL, NULL, NULL, NULL, N''),
        (N'OPP003', N'C003', N'sales01@carerp.test', N'requirementConfirmed', N'open', 1000000, 940000, 40, N'2026-06-03T09:00:00+08:00', N'2026-07-31', NULL, NULL, NULL, NULL, NULL, N''),
        (N'OPP004', N'C004', N'sales01@carerp.test', N'requirementConfirmed', N'open', 1050000, 985000, 45, N'2026-06-04T09:00:00+08:00', N'2026-07-31', NULL, NULL, NULL, NULL, NULL, N''),
        (N'OPP005', N'C005', N'sales01@carerp.test', N'storeExperienceCompleted', N'open', 1100000, 1030000, 50, N'2026-06-05T09:00:00+08:00', N'2026-07-31', NULL, NULL, NULL, NULL, NULL, N''),
        (N'OPP006', N'C006', N'sales01@carerp.test', N'storeExperienceCompleted', N'lost', 1150000, 1075000, 55, N'2026-06-06T09:00:00+08:00', N'2026-07-31', NULL, N'2026-06-22T11:00:00+08:00', N'storeExperienceCompleted', N'2026-06-22T11:00:00+08:00', N'timeline', N''),
        (N'OPP007', N'C007', N'sales01@carerp.test', N'quotationSent', N'lost', 1200000, 1120000, 60, N'2026-06-07T09:00:00+08:00', N'2026-07-31', NULL, N'2026-06-20T10:00:00+08:00', N'quotationSent', N'2026-06-20T10:00:00+08:00', N'budget', N''),
        (N'OPP008', N'C008', N'sales01@carerp.test', N'quotationSent', N'open', 1250000, 1165000, 65, N'2026-06-08T09:00:00+08:00', N'2026-07-31', NULL, NULL, NULL, NULL, NULL, N''),
        (N'OPP009', N'C009', N'sales02@carerp.test', N'quotationSent', N'open', 1300000, 1210000, 70, N'2026-06-09T09:00:00+08:00', N'2026-07-31', NULL, NULL, NULL, NULL, NULL, N''),
        (N'OPP010', N'C010', N'sales02@carerp.test', N'contractSigned', N'open', 1350000, 1255000, 75, N'2026-06-10T09:00:00+08:00', N'2026-07-31', NULL, NULL, NULL, NULL, NULL, N''),
        (N'OPP011', N'C011', N'sales02@carerp.test', N'contractSigned', N'open', 900000, 1300000, 80, N'2026-06-11T09:00:00+08:00', N'2026-07-31', NULL, NULL, NULL, NULL, NULL, N''),
        (N'OPP012', N'C012', N'sales02@carerp.test', N'dealCompleted', N'won', 950000, 1345000, 85, N'2026-06-12T09:00:00+08:00', N'2026-07-31', N'2026-06-25T14:30:00+08:00', NULL, NULL, N'2026-06-25T14:30:00+08:00', NULL, N''),
        (N'OPP013', N'C013', N'sales02@carerp.test', N'assignedCustomer', N'open', 900000, 850000, 30, N'2026-06-01T09:00:00+08:00', N'2026-07-31', NULL, NULL, NULL, NULL, NULL, N''),
        (N'OPP014', N'C014', N'sales02@carerp.test', N'assignedCustomer', N'open', 950000, 895000, 35, N'2026-06-02T09:00:00+08:00', N'2026-07-31', NULL, NULL, NULL, NULL, NULL, N''),
        (N'OPP015', N'C015', N'sales02@carerp.test', N'assignedCustomer', N'open', 1000000, 940000, 40, N'2026-06-03T09:00:00+08:00', N'2026-07-31', NULL, NULL, NULL, NULL, NULL, N''),
        (N'OPP016', N'C016', N'sales03@carerp.test', N'requirementConfirmed', N'lost', 1050000, 985000, 45, N'2026-06-04T09:00:00+08:00', N'2026-07-31', NULL, N'2026-06-18T13:00:00+08:00', N'requirementConfirmed', N'2026-06-18T13:00:00+08:00', N'competing', N''),
        (N'OPP017', N'C017', N'sales03@carerp.test', N'requirementConfirmed', N'open', 1100000, 1030000, 50, N'2026-06-05T09:00:00+08:00', N'2026-07-31', NULL, NULL, NULL, NULL, NULL, N''),
        (N'OPP018', N'C018', N'sales03@carerp.test', N'storeExperienceCompleted', N'open', 1150000, 1075000, 55, N'2026-06-06T09:00:00+08:00', N'2026-07-31', NULL, NULL, NULL, NULL, NULL, N''),
        (N'OPP019', N'C019', N'sales03@carerp.test', N'storeExperienceCompleted', N'open', 1200000, 1120000, 60, N'2026-06-07T09:00:00+08:00', N'2026-07-31', NULL, NULL, NULL, NULL, NULL, N''),
        (N'OPP020', N'C020', N'sales03@carerp.test', N'quotationSent', N'open', 1250000, 1165000, 65, N'2026-06-08T09:00:00+08:00', N'2026-07-31', NULL, NULL, NULL, NULL, NULL, N''),
        (N'OPP021', N'C021', N'sales03@carerp.test', N'quotationSent', N'lost', 1300000, 1210000, 70, N'2026-06-09T09:00:00+08:00', N'2026-07-31', NULL, N'2026-06-19T09:00:00+08:00', N'quotationSent', N'2026-06-19T09:00:00+08:00', N'interest', N''),
        (N'OPP022', N'C022', N'sales03@carerp.test', N'quotationSent', N'open', 1350000, 1255000, 75, N'2026-06-10T09:00:00+08:00', N'2026-07-31', NULL, NULL, NULL, NULL, NULL, N''),
        (N'OPP023', N'C023', N'sales04@carerp.test', N'contractSigned', N'open', 900000, 1300000, 80, N'2026-06-11T09:00:00+08:00', N'2026-07-31', NULL, NULL, NULL, NULL, NULL, N''),
        (N'OPP024', N'C024', N'sales04@carerp.test', N'contractSigned', N'open', 950000, 1345000, 85, N'2026-06-12T09:00:00+08:00', N'2026-07-31', NULL, NULL, NULL, NULL, NULL, N''),
        (N'OPP025', N'C025', N'sales04@carerp.test', N'assignedCustomer', N'open', 900000, 850000, 30, N'2026-06-01T09:00:00+08:00', N'2026-07-31', NULL, NULL, NULL, NULL, NULL, N''),
        (N'OPP026', N'C026', N'sales04@carerp.test', N'requirementConfirmed', N'open', 950000, 895000, 35, N'2026-06-02T09:00:00+08:00', N'2026-07-31', NULL, NULL, NULL, NULL, NULL, N''),
        (N'OPP027', N'C027', N'sales04@carerp.test', N'requirementConfirmed', N'open', 1000000, 940000, 40, N'2026-06-03T09:00:00+08:00', N'2026-07-31', NULL, NULL, NULL, NULL, NULL, N''),
        (N'OPP028', N'C028', N'sales04@carerp.test', N'storeExperienceCompleted', N'open', 1050000, 985000, 45, N'2026-06-04T09:00:00+08:00', N'2026-07-31', NULL, NULL, NULL, NULL, NULL, N''),
        (N'OPP029', N'C029', N'sales04@carerp.test', N'storeExperienceCompleted', N'open', 1100000, 1030000, 50, N'2026-06-05T09:00:00+08:00', N'2026-07-31', NULL, NULL, NULL, NULL, NULL, N''),
        (N'OPP030', N'C030', N'sales05@carerp.test', N'quotationSent', N'lost', 1150000, 1075000, 55, N'2026-06-06T09:00:00+08:00', N'2026-07-31', NULL, N'2026-06-21T10:00:00+08:00', N'quotationSent', N'2026-06-21T10:00:00+08:00', N'budget', N''),
        (N'OPP031', N'C031', N'sales05@carerp.test', N'quotationSent', N'lost', 1200000, 1120000, 60, N'2026-06-07T09:00:00+08:00', N'2026-07-31', NULL, N'2026-06-21T10:00:00+08:00', N'quotationSent', N'2026-06-21T10:00:00+08:00', N'budget', N''),
        (N'OPP032', N'C032', N'sales05@carerp.test', N'quotationSent', N'open', 1250000, 1165000, 65, N'2026-06-08T09:00:00+08:00', N'2026-07-31', NULL, NULL, NULL, NULL, NULL, N''),
        (N'OPP033', N'C033', N'sales05@carerp.test', N'contractSigned', N'open', 1300000, 1210000, 70, N'2026-06-09T09:00:00+08:00', N'2026-07-31', NULL, NULL, NULL, NULL, NULL, N''),
        (N'OPP034', N'C034', N'sales05@carerp.test', N'contractSigned', N'open', 1350000, 1255000, 75, N'2026-06-10T09:00:00+08:00', N'2026-07-31', NULL, NULL, NULL, NULL, NULL, N''),
        (N'OPP035', N'C035', N'sales05@carerp.test', N'dealCompleted', N'won', 900000, 1300000, 80, N'2026-06-11T09:00:00+08:00', N'2026-07-31', N'2026-06-25T14:30:00+08:00', NULL, NULL, N'2026-06-25T14:30:00+08:00', NULL, N''),
        (N'OPP036', N'C036', N'sales05@carerp.test', N'dealCompleted', N'won', 950000, 1345000, 85, N'2026-06-12T09:00:00+08:00', N'2026-07-31', N'2026-06-25T14:30:00+08:00', NULL, NULL, N'2026-06-25T14:30:00+08:00', NULL, N'')
) AS raw (opportunity_code,customer_code,employee_email,stage_code,status_code,expected_amount,quoted_amount,probability,created_at,expected_close_date,completed_at,lost_at,lost_stage_code,closed_at,lost_reason_code,note)
JOIN dbo.customers c ON c.customer_code=raw.customer_code
JOIN dbo.employees e ON e.employee_email=raw.employee_email
JOIN dbo.salespersons s ON s.employee_id=e.employee_id) AS source
ON target.opportunity_code=source.opportunity_code
WHEN MATCHED THEN UPDATE SET owner_salesperson_id=source.salesperson_id,stage_code=source.stage_code,status_code=source.status_code,expected_amount=source.expected_amount,quoted_amount=source.quoted_amount,probability=source.probability,expected_close_date=source.expected_close_date,completed_at=source.completed_at,lost_at=source.lost_at,lost_stage_code=source.lost_stage_code,closed_at=source.closed_at,lost_reason_code=source.lost_reason_code,note=source.note
WHEN NOT MATCHED THEN INSERT (opportunity_code,customer_id,owner_salesperson_id,stage_code,status_code,expected_amount,quoted_amount,probability,created_at,expected_close_date,completed_at,lost_at,lost_stage_code,closed_at,lost_reason_code,note) VALUES (source.opportunity_code,source.customer_id,source.salesperson_id,source.stage_code,source.status_code,source.expected_amount,source.quoted_amount,source.probability,source.created_at,source.expected_close_date,source.completed_at,source.lost_at,source.lost_stage_code,source.closed_at,source.lost_reason_code,source.note);
GO
