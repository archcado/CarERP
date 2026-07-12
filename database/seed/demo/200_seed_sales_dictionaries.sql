SET NOCOUNT ON;
SET XACT_ABORT ON;
GO
BEGIN TRANSACTION;
GO
MERGE dbo.customer_sources AS target USING (VALUES
        (N'website', N'官方網站', 1, NULL),
        (N'line', N'LINE 官方帳號', 2, NULL),
        (N'facebook', N'Facebook 廣告', 3, NULL),
        (N'google', N'Google 搜尋', 4, NULL),
        (N'walkIn', N'門市來客', 5, NULL),
        (N'referral', N'舊客轉介紹', 6, NULL),
        (N'instagram', N'Instagram', 7, NULL),
        (N'event', N'活動名單', 8, NULL)
) AS source (source_code, source_name, sort_order, is_active) ON target.source_code=source.source_code
WHEN MATCHED THEN UPDATE SET target.source_name=source.source_name, target.sort_order=source.sort_order, target.is_active=source.is_active
WHEN NOT MATCHED THEN INSERT (source_code, source_name, sort_order, is_active) VALUES (source.source_code, source.source_name, source.sort_order, source.is_active);
GO
MERGE dbo.customer_statuses AS target USING (VALUES
        (N'active', N'有效客戶', 1, 1),
        (N'won', N'已成交客戶', 2, 1),
        (N'lost', N'已流失客戶', 3, 1),
        (N'dormant', N'沉睡客戶', 4, 1),
        (N'inactive', N'停用客戶', 5, 1)
) AS source (status_code, status_name, sort_order, is_active) ON target.status_code=source.status_code
WHEN MATCHED THEN UPDATE SET target.status_name=source.status_name, target.sort_order=source.sort_order, target.is_active=source.is_active
WHEN NOT MATCHED THEN INSERT (status_code, status_name, sort_order, is_active) VALUES (source.status_code, source.status_name, source.sort_order, source.is_active);
GO
MERGE dbo.sales_stages AS target USING (VALUES
        (N'assignedCustomer', N'已分配客戶', 1, 1),
        (N'requirementConfirmed', N'需求已確認', 2, 1),
        (N'storeExperienceCompleted', N'已到店體驗', 3, 1),
        (N'quotationSent', N'報價已送出', 4, 1),
        (N'contractSigned', N'合約已簽署', 5, 1),
        (N'dealCompleted', N'交易已完成', 6, 1)
) AS source (stage_code, stage_name, sort_order, is_active) ON target.stage_code=source.stage_code
WHEN MATCHED THEN UPDATE SET target.stage_name=source.stage_name, target.sort_order=source.sort_order, target.is_active=source.is_active
WHEN NOT MATCHED THEN INSERT (stage_code, stage_name, sort_order, is_active) VALUES (source.stage_code, source.stage_name, source.sort_order, source.is_active);
GO
MERGE dbo.opportunity_statuses AS target USING (VALUES
        (N'open', N'進行中', 1),
        (N'won', N'已成交', 1),
        (N'lost', N'已流失', 1),
        (N'cancelled', N'已取消', 1)
) AS source (status_code, status_name, is_active) ON target.status_code=source.status_code
WHEN MATCHED THEN UPDATE SET target.status_name=source.status_name, target.is_active=source.is_active
WHEN NOT MATCHED THEN INSERT (status_code, status_name, is_active) VALUES (source.status_code, source.status_name, source.is_active);
GO
MERGE dbo.activity_types AS target USING (VALUES
        (N'phoneCall', N'電話聯絡', 1),
        (N'message', N'訊息聯繫', 1),
        (N'vehicleViewing', N'到店看車', 1),
        (N'testDrive', N'試乘', 1),
        (N'quotation', N'報價', 1),
        (N'contractDiscussion', N'合約討論', 1),
        (N'followUp', N'追蹤', 1)
) AS source (type_code, type_name, is_active) ON target.type_code=source.type_code
WHEN MATCHED THEN UPDATE SET target.type_name=source.type_name, target.is_active=source.is_active
WHEN NOT MATCHED THEN INSERT (type_code, type_name, is_active) VALUES (source.type_code, source.type_name, source.is_active);
GO
MERGE dbo.assignment_sources AS target USING (VALUES
        (N'manager', N'主管指派', 1),
        (N'autoLoadBalance', N'自動負載分配', 1),
        (N'manualAdjust', N'手動調整', 1),
        (N'systemMigration', N'系統轉移', 1)
) AS source (source_code, source_name, is_active) ON target.source_code=source.source_code
WHEN MATCHED THEN UPDATE SET target.source_name=source.source_name, target.is_active=source.is_active
WHEN NOT MATCHED THEN INSERT (source_code, source_name, is_active) VALUES (source.source_code, source.source_name, source.is_active);
GO
MERGE dbo.lost_reasons AS target USING (VALUES
        (N'budget', N'預算不足', 1),
        (N'timeline', N'購買時程不符', 1),
        (N'competing', N'競品比較中', 1),
        (N'interest', N'客戶興趣不足', 1),
        (N'priceTooHigh', N'價格因素', 1),
        (N'competitorWon', N'競品成交', 1)
) AS source (reason_code, reason_name, is_active) ON target.reason_code=source.reason_code
WHEN MATCHED THEN UPDATE SET target.reason_name=source.reason_name, target.is_active=source.is_active
WHEN NOT MATCHED THEN INSERT (reason_code, reason_name, is_active) VALUES (source.reason_code, source.reason_name, source.is_active);
GO
COMMIT TRANSACTION;
GO
