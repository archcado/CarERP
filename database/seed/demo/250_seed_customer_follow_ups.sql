SET NOCOUNT ON;
SET XACT_ABORT ON;
GO
MERGE dbo.customer_follow_ups AS target
USING (SELECT raw.*, c.customer_id, o.opportunity_id, s.salesperson_id FROM (VALUES
        (N'FU001', N'C001', N'OPP001', N'sales01@carerp.test', N'2026-07-08T09:30:00+08:00', N'phoneCall', N'確認購車預算與貸款方案', N'high', N'scheduled', NULL, NULL, NULL, NULL, N'上午聯絡較方便。', N'2026-07-01T10:00:00+08:00', N'2026-07-01T10:00:00+08:00'),
        (N'FU002', N'C002', N'OPP002', N'sales01@carerp.test', N'2026-07-09T10:30:00+08:00', N'message', N'確認 HR-V 車型與預算區間', N'normal', N'scheduled', NULL, NULL, NULL, NULL, N'先以 LINE 聯繫。', N'2026-07-02T11:00:00+08:00', N'2026-07-02T11:00:00+08:00'),
        (N'FU003', N'C003', N'OPP003', N'sales01@carerp.test', N'2026-07-06T14:00:00+08:00', N'phoneCall', N'追蹤 BMW 320i 車型比較結果', N'urgent', N'scheduled', NULL, NULL, NULL, NULL, N'已超過原定追蹤時間。', N'2026-07-03T09:00:00+08:00', N'2026-07-03T09:00:00+08:00'),
        (N'FU004', N'C005', N'OPP005', N'sales01@carerp.test', N'2026-07-08T15:00:00+08:00', N'testDrive', N'確認試乘時間與同行人數', N'normal', N'scheduled', NULL, NULL, NULL, NULL, N'客戶偏好下午時段。', N'2026-07-04T12:00:00+08:00', N'2026-07-04T12:00:00+08:00'),
        (N'FU005', N'C006', N'OPP006', N'sales01@carerp.test', N'2026-07-05T11:00:00+08:00', N'phoneCall', N'確認購買時程', N'normal', N'completed', N'2026-07-05T11:20:00+08:00', NULL, N'已聯絡', N'客戶暫緩購車，後續視需求重新聯絡。', N'', N'2026-07-01T09:00:00+08:00', N'2026-07-05T11:20:00+08:00'),
        (N'FU006', N'C007', N'OPP007', N'sales01@carerp.test', N'2026-07-07T11:00:00+08:00', N'quotation', N'確認報價接受度與預算落差', N'high', N'cancelled', NULL, N'2026-07-07T09:30:00+08:00', NULL, NULL, N'商機已流失，取消後續銷售追蹤。', N'2026-07-03T15:00:00+08:00', N'2026-07-07T09:30:00+08:00'),
        (N'FU007', N'C008', N'OPP008', N'sales01@carerp.test', N'2026-07-04T16:00:00+08:00', N'quotation', N'補充報價方案', N'normal', N'cancelled', NULL, N'2026-07-04T10:00:00+08:00', NULL, NULL, N'客戶要求延後，待重新安排。', N'2026-07-02T16:00:00+08:00', N'2026-07-04T10:00:00+08:00'),
        (N'FU008', N'C009', N'OPP009', N'sales02@carerp.test', N'2026-07-10T13:30:00+08:00', N'quotation', N'確認最終報價與付款方式', N'normal', N'scheduled', NULL, NULL, NULL, NULL, N'', N'2026-07-05T09:30:00+08:00', N'2026-07-05T09:30:00+08:00'),
        (N'FU009', N'C011', N'OPP011', N'sales02@carerp.test', N'2026-07-08T16:30:00+08:00', N'contractDiscussion', N'確認合約文件與交車準備', N'high', N'scheduled', NULL, NULL, NULL, NULL, N'需提醒攜帶證件。', N'2026-07-06T14:00:00+08:00', N'2026-07-06T14:00:00+08:00'),
        (N'FU010', N'C012', N'OPP012', N'sales02@carerp.test', N'2026-07-03T10:00:00+08:00', N'followUp', N'交車後滿意度確認', N'normal', N'completed', N'2026-07-03T10:15:00+08:00', NULL, N'已聯絡', N'客戶已完成交車，使用狀況正常。', N'', N'2026-07-01T12:00:00+08:00', N'2026-07-03T10:15:00+08:00'),
        (N'FU011', N'C013', N'OPP013', N'sales02@carerp.test', N'2026-07-08T10:00:00+08:00', N'phoneCall', N'首次需求確認', N'normal', N'scheduled', NULL, NULL, NULL, NULL, N'', N'2026-07-05T10:00:00+08:00', N'2026-07-05T10:00:00+08:00'),
        (N'FU012', N'C016', N'OPP016', N'sales03@carerp.test', N'2026-07-06T15:00:00+08:00', N'message', N'確認是否仍有購車需求', N'high', N'scheduled', NULL, NULL, NULL, NULL, N'', N'2026-07-03T10:00:00+08:00', N'2026-07-03T10:00:00+08:00'),
        (N'FU013', N'C018', N'OPP018', N'sales03@carerp.test', N'2026-07-09T14:00:00+08:00', N'testDrive', N'確認試乘安排', N'normal', N'scheduled', NULL, NULL, NULL, NULL, N'', N'2026-07-05T11:00:00+08:00', N'2026-07-05T11:00:00+08:00'),
        (N'FU014', N'C023', N'OPP023', N'sales04@carerp.test', N'2026-07-08T15:30:00+08:00', N'contractDiscussion', N'確認合約簽署文件', N'high', N'scheduled', NULL, NULL, NULL, NULL, N'', N'2026-07-06T09:00:00+08:00', N'2026-07-06T09:00:00+08:00'),
        (N'FU015', N'C025', N'OPP025', N'sales04@carerp.test', N'2026-07-08T11:30:00+08:00', N'phoneCall', N'首次聯絡與需求確認', N'normal', N'scheduled', NULL, NULL, NULL, NULL, N'', N'2026-07-05T09:00:00+08:00', N'2026-07-05T09:00:00+08:00'),
        (N'FU016', N'C030', N'OPP030', N'sales05@carerp.test', N'2026-07-07T13:00:00+08:00', N'quotation', N'追蹤報價回覆', N'urgent', N'scheduled', NULL, NULL, NULL, NULL, N'', N'2026-07-04T13:00:00+08:00', N'2026-07-04T13:00:00+08:00'),
        (N'FU017', N'C033', N'OPP033', N'sales05@carerp.test', N'2026-07-10T10:00:00+08:00', N'contractDiscussion', N'確認簽約時間', N'high', N'scheduled', NULL, NULL, NULL, NULL, N'', N'2026-07-06T13:00:00+08:00', N'2026-07-06T13:00:00+08:00')
) AS raw (follow_up_code,customer_code,opportunity_code,employee_email,scheduled_at,follow_up_type_code,purpose,priority_code,status_code,completed_at,cancelled_at,result,completion_summary,note,created_at,updated_at)
JOIN dbo.customers c ON c.customer_code=raw.customer_code
LEFT JOIN dbo.sales_opportunities o ON o.opportunity_code=raw.opportunity_code
JOIN dbo.employees e ON e.employee_email=raw.employee_email
JOIN dbo.salespersons s ON s.employee_id=e.employee_id) AS source
ON target.follow_up_code=source.follow_up_code
WHEN MATCHED THEN UPDATE SET salesperson_id=source.salesperson_id,scheduled_at=source.scheduled_at,follow_up_type_code=source.follow_up_type_code,purpose=source.purpose,priority_code=source.priority_code,status_code=source.status_code,completed_at=source.completed_at,cancelled_at=source.cancelled_at,result=source.result,completion_summary=source.completion_summary,note=source.note,updated_at=source.updated_at
WHEN NOT MATCHED THEN INSERT (follow_up_code,customer_id,opportunity_id,salesperson_id,scheduled_at,follow_up_type_code,purpose,priority_code,status_code,completed_at,cancelled_at,result,completion_summary,note,created_at,updated_at) VALUES (source.follow_up_code,source.customer_id,source.opportunity_id,source.salesperson_id,source.scheduled_at,source.follow_up_type_code,source.purpose,source.priority_code,source.status_code,source.completed_at,source.cancelled_at,source.result,source.completion_summary,source.note,source.created_at,source.updated_at);
GO
