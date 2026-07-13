-- =====================================================================
-- 檔案：100_create_customer_follow_ups_v3.sql
-- 版本：Schema v3（正式整合版本）
-- 資料庫：CarERP（SQL Server）
-- 原始依據：智富車庫 ERP 原版 Schema + 既有銷售模組資料模型
-- 整合原則：保留既有業務流程，依 v3 模組路徑與共用資料邊界整理
-- 注意：本檔不是憑空建立；欄位與關聯均由既有 SQL 整合而來
-- =====================================================================

-- ============================================================================
-- 檔案名稱：100_create_customer_follow_ups_v3.sql
-- 資料庫：SQL Server
-- 模組：業務追蹤工作與行事曆
--
-- 用途：
--   保存未來追蹤工作及其完成／取消結果，支援業務工作台的月曆、
--   週曆、追蹤清單、今日待聯絡、逾期追蹤與本週已完成 KPI。
--
-- 狀態原則：
--   scheduled：尚未完成，completed_at 與 cancelled_at 必須為 NULL。
--   completed：必須有 completed_at，且不能同時存在 cancelled_at。
--   cancelled：必須有 cancelled_at，且不能同時存在 completed_at。
--
-- 注意：
--   「今日」與「逾期」不是資料庫永久狀態，而是依 scheduled_at 與目前時間
--   動態計算，因此不放入 follow_up_statuses。
--
-- 相依關係：
--   customers
--   salespersons
--   sales_opportunities
--   activity_types
--   follow_up_statuses
--   follow_up_priorities
-- ============================================================================

-- 建立未來追蹤工作與行事曆資料表。
CREATE TABLE [dbo].[customer_follow_ups] (
    -- 產生 FU001、FU002 等追蹤工作代碼。
    [follow_up_seq]       INT            IDENTITY (1, 1) NOT NULL,
    [follow_up_id]        AS (
        CONVERT(
            VARCHAR(10),
            'FU' + RIGHT('000' + CONVERT(VARCHAR(3), [follow_up_seq]), 3)
        )
    ) PERSISTED NOT NULL,

    -- 追蹤對象、負責業務與選擇性商機關聯。
    [customer_id]         VARCHAR(6)     NOT NULL,
    [salesperson_id]      VARCHAR(6)     NOT NULL,
    [opportunity_id]      VARCHAR(6)     NULL,
    [follow_up_type_code] VARCHAR(30)    NOT NULL,

    -- 排程、優先度與目前工作狀態。
    [scheduled_at]        DATETIME2(0)   NOT NULL,
    [priority_code]       VARCHAR(20)    NOT NULL
        CONSTRAINT [df_customer_follow_ups_priority] DEFAULT ('normal'),
    [status_code]         VARCHAR(20)    NOT NULL
        CONSTRAINT [df_customer_follow_ups_status] DEFAULT ('scheduled'),

    -- 執行內容與完成／取消結果。
    [purpose]             NVARCHAR(500)  NOT NULL,
    [result]              NVARCHAR(200)  NULL,
    [completion_summary]  NVARCHAR(500)  NULL,
    [completed_at]        DATETIME2(0)   NULL,
    [cancelled_at]        DATETIME2(0)   NULL,
    [note]                NVARCHAR(500)  NULL,

    [created_at]          DATETIME2(0)   NOT NULL
        CONSTRAINT [df_customer_follow_ups_created_at] DEFAULT (SYSDATETIME()),
    [updated_at]          DATETIME2(0)   NOT NULL
        CONSTRAINT [df_customer_follow_ups_updated_at] DEFAULT (SYSDATETIME()),

    CONSTRAINT [pk_customer_follow_ups]
        PRIMARY KEY CLUSTERED ([follow_up_id] ASC),

    CONSTRAINT [fk_customer_follow_ups_customer]
        FOREIGN KEY ([customer_id])
        REFERENCES [dbo].[customers] ([customer_id]),

    CONSTRAINT [fk_customer_follow_ups_salesperson]
        FOREIGN KEY ([salesperson_id])
        REFERENCES [dbo].[salespersons] ([salesperson_id]),

    CONSTRAINT [fk_customer_follow_ups_opportunity]
        FOREIGN KEY ([opportunity_id])
        REFERENCES [dbo].[sales_opportunities] ([opportunity_id]),

    CONSTRAINT [fk_customer_follow_ups_type]
        FOREIGN KEY ([follow_up_type_code])
        REFERENCES [dbo].[activity_types] ([activity_type_code]),

    CONSTRAINT [fk_customer_follow_ups_priority]
        FOREIGN KEY ([priority_code])
        REFERENCES [dbo].[follow_up_priorities] ([priority_code]),

    CONSTRAINT [fk_customer_follow_ups_status]
        FOREIGN KEY ([status_code])
        REFERENCES [dbo].[follow_up_statuses] ([follow_up_status_code]),

    -- 防止同一工作同時被標記完成與取消。
    CONSTRAINT [ck_customer_follow_ups_lifecycle]
        CHECK (
            (
                [status_code] = 'scheduled'
                AND [completed_at] IS NULL
                AND [cancelled_at] IS NULL
            )
            OR
            (
                [status_code] = 'completed'
                AND [completed_at] IS NOT NULL
                AND [cancelled_at] IS NULL
            )
            OR
            (
                [status_code] = 'cancelled'
                AND [cancelled_at] IS NOT NULL
                AND [completed_at] IS NULL
            )
        )
);
GO

-- 支援業務工作台查詢今日、逾期與待完成排程。
CREATE INDEX [ix_customer_follow_ups_salesperson_schedule]
ON [dbo].[customer_follow_ups] (
    [salesperson_id],
    [status_code],
    [scheduled_at]
);
GO

-- 支援查看單一客戶的追蹤歷史與下一次排程。
CREATE INDEX [ix_customer_follow_ups_customer_schedule]
ON [dbo].[customer_follow_ups] (
    [customer_id],
    [scheduled_at] DESC
);
GO

-- 只有有關聯商機的追蹤工作才納入此 filtered index。
CREATE INDEX [ix_customer_follow_ups_opportunity]
ON [dbo].[customer_follow_ups] ([opportunity_id])
WHERE [opportunity_id] IS NOT NULL;
GO
