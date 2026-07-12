SET NOCOUNT ON;
SET XACT_ABORT ON;
GO
MERGE dbo.sales_activities AS target
USING (SELECT raw.*, c.customer_id, o.opportunity_id, s.salesperson_id FROM (VALUES
        (N'ACT0001', N'C001', N'OPP001', N'sales01@carerp.test', N'phoneCall', N'2026-06-02T09:00:00+08:00', N'待跟進', N'待跟進', N'待跟進', NULL, N''),
        (N'ACT0002', N'C002', N'OPP002', N'sales01@carerp.test', N'phoneCall', N'2026-06-03T09:00:00+08:00', N'待跟進', N'待跟進', N'待跟進', NULL, N''),
        (N'ACT0003', N'C003', N'OPP003', N'sales01@carerp.test', N'message', N'2026-06-04T09:00:00+08:00', N'車型討論', N'車型討論', N'待跟進', NULL, N''),
        (N'ACT0004', N'C003', N'OPP003', N'sales01@carerp.test', N'message', N'2026-06-04T11:00:00+08:00', N'車型討論', N'車型討論', N'待跟進', NULL, N''),
        (N'ACT0005', N'C004', N'OPP004', N'sales01@carerp.test', N'message', N'2026-06-05T09:00:00+08:00', N'需求確認', N'需求確認', N'待跟進', NULL, N''),
        (N'ACT0006', N'C005', N'OPP005', N'sales01@carerp.test', N'vehicleViewing', N'2026-06-06T09:00:00+08:00', N'試乘測試', N'試乘測試', N'待跟進', NULL, N''),
        (N'ACT0007', N'C005', N'OPP005', N'sales01@carerp.test', N'vehicleViewing', N'2026-06-06T11:00:00+08:00', N'試乘測試', N'試乘測試', N'待跟進', NULL, N''),
        (N'ACT0008', N'C006', N'OPP006', N'sales01@carerp.test', N'vehicleViewing', N'2026-06-07T09:00:00+08:00', N'試乘測試', N'試乘測試', N'流失', NULL, N''),
        (N'ACT0009', N'C007', N'OPP007', N'sales01@carerp.test', N'quotation', N'2026-06-08T09:00:00+08:00', N'方案提交', N'方案提交', N'流失', NULL, N''),
        (N'ACT0010', N'C007', N'OPP007', N'sales01@carerp.test', N'quotation', N'2026-06-08T11:00:00+08:00', N'方案提交', N'方案提交', N'流失', NULL, N''),
        (N'ACT0011', N'C008', N'OPP008', N'sales01@carerp.test', N'quotation', N'2026-06-09T09:00:00+08:00', N'報價', N'報價', N'待跟進', NULL, N''),
        (N'ACT0012', N'C008', N'OPP008', N'sales01@carerp.test', N'quotation', N'2026-06-09T11:00:00+08:00', N'報價', N'報價', N'待跟進', NULL, N''),
        (N'ACT0013', N'C009', N'OPP009', N'sales02@carerp.test', N'quotation', N'2026-06-10T09:00:00+08:00', N'方案提交', N'方案提交', N'待跟進', NULL, N''),
        (N'ACT0014', N'C009', N'OPP009', N'sales02@carerp.test', N'quotation', N'2026-06-10T11:00:00+08:00', N'方案提交', N'方案提交', N'待跟進', NULL, N''),
        (N'ACT0015', N'C010', N'OPP010', N'sales02@carerp.test', N'contractDiscussion', N'2026-06-11T09:00:00+08:00', N'簽署程序', N'簽署程序', N'待跟進', NULL, N''),
        (N'ACT0016', N'C011', N'OPP011', N'sales02@carerp.test', N'contractDiscussion', N'2026-06-12T09:00:00+08:00', N'簽署程序', N'簽署程序', N'待跟進', NULL, N''),
        (N'ACT0017', N'C011', N'OPP011', N'sales02@carerp.test', N'contractDiscussion', N'2026-06-12T11:00:00+08:00', N'簽署程序', N'簽署程序', N'待跟進', NULL, N''),
        (N'ACT0018', N'C012', N'OPP012', N'sales02@carerp.test', N'followUp', N'2026-06-13T09:00:00+08:00', N'交車完成', N'交車完成', N'成交', NULL, N''),
        (N'ACT0019', N'C013', N'OPP013', N'sales02@carerp.test', N'phoneCall', N'2026-06-14T09:00:00+08:00', N'待跟進', N'待跟進', N'待跟進', NULL, N''),
        (N'ACT0020', N'C014', N'OPP014', N'sales02@carerp.test', N'phoneCall', N'2026-06-15T09:00:00+08:00', N'初次聯絡', N'初次聯絡', N'待跟進', NULL, N''),
        (N'ACT0021', N'C015', N'OPP015', N'sales02@carerp.test', N'phoneCall', N'2026-06-16T09:00:00+08:00', N'初次聯絡', N'初次聯絡', N'待跟進', NULL, N''),
        (N'ACT0022', N'C016', N'OPP016', N'sales03@carerp.test', N'message', N'2026-06-17T09:00:00+08:00', N'需求確認', N'需求確認', N'流失', NULL, N''),
        (N'ACT0023', N'C016', N'OPP016', N'sales03@carerp.test', N'message', N'2026-06-17T11:00:00+08:00', N'需求確認', N'需求確認', N'流失', NULL, N''),
        (N'ACT0024', N'C017', N'OPP017', N'sales03@carerp.test', N'message', N'2026-06-18T09:00:00+08:00', N'需求確認', N'需求確認', N'待跟進', NULL, N''),
        (N'ACT0025', N'C018', N'OPP018', N'sales03@carerp.test', N'vehicleViewing', N'2026-06-19T09:00:00+08:00', N'試乘測試', N'試乘測試', N'待跟進', NULL, N''),
        (N'ACT0026', N'C018', N'OPP018', N'sales03@carerp.test', N'vehicleViewing', N'2026-06-19T11:00:00+08:00', N'試乘測試', N'試乘測試', N'待跟進', NULL, N''),
        (N'ACT0027', N'C019', N'OPP019', N'sales03@carerp.test', N'vehicleViewing', N'2026-06-20T09:00:00+08:00', N'到店賞車', N'到店賞車', N'待跟進', NULL, N''),
        (N'ACT0028', N'C019', N'OPP019', N'sales03@carerp.test', N'vehicleViewing', N'2026-06-20T11:00:00+08:00', N'到店賞車', N'到店賞車', N'待跟進', NULL, N''),
        (N'ACT0029', N'C020', N'OPP020', N'sales03@carerp.test', N'quotation', N'2026-06-21T09:00:00+08:00', N'報價', N'報價', N'待跟進', NULL, N''),
        (N'ACT0030', N'C021', N'OPP021', N'sales03@carerp.test', N'quotation', N'2026-06-22T09:00:00+08:00', N'方案提交', N'方案提交', N'流失', NULL, N''),
        (N'ACT0031', N'C021', N'OPP021', N'sales03@carerp.test', N'quotation', N'2026-06-22T11:00:00+08:00', N'方案提交', N'方案提交', N'流失', NULL, N''),
        (N'ACT0032', N'C022', N'OPP022', N'sales03@carerp.test', N'quotation', N'2026-06-23T09:00:00+08:00', N'報價', N'報價', N'待跟進', NULL, N''),
        (N'ACT0033', N'C022', N'OPP022', N'sales03@carerp.test', N'quotation', N'2026-06-23T11:00:00+08:00', N'報價', N'報價', N'待跟進', NULL, N''),
        (N'ACT0034', N'C023', N'OPP023', N'sales04@carerp.test', N'contractDiscussion', N'2026-06-24T09:00:00+08:00', N'合約簽署', N'合約簽署', N'待跟進', NULL, N''),
        (N'ACT0035', N'C023', N'OPP023', N'sales04@carerp.test', N'contractDiscussion', N'2026-06-24T11:00:00+08:00', N'合約簽署', N'合約簽署', N'待跟進', NULL, N''),
        (N'ACT0036', N'C024', N'OPP024', N'sales04@carerp.test', N'contractDiscussion', N'2026-06-25T09:00:00+08:00', N'簽署程序', N'簽署程序', N'待跟進', NULL, N''),
        (N'ACT0037', N'C024', N'OPP024', N'sales04@carerp.test', N'contractDiscussion', N'2026-06-25T11:00:00+08:00', N'簽署程序', N'簽署程序', N'待跟進', NULL, N''),
        (N'ACT0038', N'C025', N'OPP025', N'sales04@carerp.test', N'phoneCall', N'2026-06-26T09:00:00+08:00', N'待跟進', N'待跟進', N'待跟進', NULL, N''),
        (N'ACT0039', N'C026', N'OPP026', N'sales04@carerp.test', N'message', N'2026-06-27T09:00:00+08:00', N'需求確認', N'需求確認', N'待跟進', NULL, N''),
        (N'ACT0040', N'C026', N'OPP026', N'sales04@carerp.test', N'message', N'2026-06-27T11:00:00+08:00', N'需求確認', N'需求確認', N'待跟進', NULL, N''),
        (N'ACT0041', N'C027', N'OPP027', N'sales04@carerp.test', N'message', N'2026-06-28T09:00:00+08:00', N'車型討論', N'車型討論', N'待跟進', NULL, N''),
        (N'ACT0042', N'C028', N'OPP028', N'sales04@carerp.test', N'vehicleViewing', N'2026-06-01T09:00:00+08:00', N'試乘測試', N'試乘測試', N'待跟進', NULL, N''),
        (N'ACT0043', N'C028', N'OPP028', N'sales04@carerp.test', N'vehicleViewing', N'2026-06-01T11:00:00+08:00', N'試乘測試', N'試乘測試', N'待跟進', NULL, N''),
        (N'ACT0044', N'C029', N'OPP029', N'sales04@carerp.test', N'vehicleViewing', N'2026-06-02T09:00:00+08:00', N'試乘測試', N'試乘測試', N'待跟進', NULL, N''),
        (N'ACT0045', N'C030', N'OPP030', N'sales05@carerp.test', N'quotation', N'2026-06-03T09:00:00+08:00', N'方案提交', N'方案提交', N'流失', NULL, N''),
        (N'ACT0046', N'C030', N'OPP030', N'sales05@carerp.test', N'quotation', N'2026-06-03T11:00:00+08:00', N'方案提交', N'方案提交', N'流失', NULL, N''),
        (N'ACT0047', N'C031', N'OPP031', N'sales05@carerp.test', N'quotation', N'2026-06-04T09:00:00+08:00', N'方案提交', N'方案提交', N'流失', NULL, N''),
        (N'ACT0048', N'C031', N'OPP031', N'sales05@carerp.test', N'quotation', N'2026-06-04T11:00:00+08:00', N'方案提交', N'方案提交', N'流失', NULL, N''),
        (N'ACT0049', N'C032', N'OPP032', N'sales05@carerp.test', N'quotation', N'2026-06-05T09:00:00+08:00', N'方案提交', N'方案提交', N'待跟進', NULL, N''),
        (N'ACT0050', N'C033', N'OPP033', N'sales05@carerp.test', N'contractDiscussion', N'2026-06-06T09:00:00+08:00', N'簽署程序', N'簽署程序', N'待跟進', NULL, N''),
        (N'ACT0051', N'C033', N'OPP033', N'sales05@carerp.test', N'contractDiscussion', N'2026-06-06T11:00:00+08:00', N'簽署程序', N'簽署程序', N'待跟進', NULL, N''),
        (N'ACT0052', N'C034', N'OPP034', N'sales05@carerp.test', N'contractDiscussion', N'2026-06-07T09:00:00+08:00', N'合約簽署', N'合約簽署', N'待跟進', NULL, N''),
        (N'ACT0053', N'C034', N'OPP034', N'sales05@carerp.test', N'contractDiscussion', N'2026-06-07T11:00:00+08:00', N'合約簽署', N'合約簽署', N'待跟進', NULL, N''),
        (N'ACT0054', N'C035', N'OPP035', N'sales05@carerp.test', N'followUp', N'2026-06-08T09:00:00+08:00', N'交車', N'交車', N'成交', NULL, N''),
        (N'ACT0055', N'C036', N'OPP036', N'sales05@carerp.test', N'followUp', N'2026-06-09T09:00:00+08:00', N'交車完成', N'交車完成', N'成交', NULL, N''),
        (N'ACT0056', N'C036', N'OPP036', N'sales05@carerp.test', N'followUp', N'2026-06-09T11:00:00+08:00', N'交車完成', N'交車完成', N'成交', NULL, N'')
) AS raw (activity_code,customer_code,opportunity_code,employee_email,activity_type_code,activity_at,summary,description,result,next_follow_up_at,note)
JOIN dbo.customers c ON c.customer_code=raw.customer_code
LEFT JOIN dbo.sales_opportunities o ON o.opportunity_code=raw.opportunity_code
JOIN dbo.employees e ON e.employee_email=raw.employee_email
JOIN dbo.salespersons s ON s.employee_id=e.employee_id) AS source
ON target.activity_code=source.activity_code
WHEN MATCHED THEN UPDATE SET salesperson_id=source.salesperson_id,activity_type_code=source.activity_type_code,activity_at=source.activity_at,summary=source.summary,description=source.description,result=source.result,next_follow_up_at=source.next_follow_up_at,note=source.note
WHEN NOT MATCHED THEN INSERT (activity_code,customer_id,opportunity_id,salesperson_id,activity_type_code,activity_at,summary,description,result,next_follow_up_at,note) VALUES (source.activity_code,source.customer_id,source.opportunity_id,source.salesperson_id,source.activity_type_code,source.activity_at,source.summary,source.description,source.result,source.next_follow_up_at,source.note);
GO
