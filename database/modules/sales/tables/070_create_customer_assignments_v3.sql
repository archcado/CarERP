-- =====================================================================
-- 檔案：070_create_customer_assignments_v3.sql
-- 版本：Schema v3（正式整合版本）
-- 資料庫：CarERP（SQL Server）
-- 原始依據：智富車庫 ERP 原版 Schema + 既有銷售模組資料模型
-- 整合原則：保留既有業務流程，依 v3 模組路徑與共用資料邊界整理
-- 注意：本檔不是憑空建立；欄位與關聯均由既有 SQL 整合而來
-- =====================================================================

-- ============================================================================
-- 檔案名稱：070_create_customer_assignments_v3.sql
-- 資料庫：SQL Server
-- 模組：客戶分配管理
--
-- 用途：
--   保存客戶分配給業務人員的完整歷史，包括首次分配、重新分配、
--   指派來源、分配時間與解除分配時間。
--
-- 前端對應：
--   customer-distribute.js 需要 assignmentId、employeeId、customerId、
--   assignedAt、isCurrent、assignmentSource、unassignedAt。
--
-- 核心商業規則：
--   1. 同一位客戶同一時間只能有一筆 is_current = 1 的分配。
--   2. 重新分配時，應在同一個資料庫 Transaction 中：
--      a. 將舊紀錄 is_current 改為 0。
--      b. 寫入 unassigned_at。
--      c. 新增新的目前分配紀錄。
--   3. 歷史紀錄不可直接刪除，否則無法追蹤業務交接。
--
-- 相依關係：
--   customers
--   salespersons
--   assignment_sources
-- ============================================================================

-- 建立客戶分配歷史表。
CREATE TABLE [dbo].[customer_assignments] (
    -- 產生前端使用的 A001、A002 等分配紀錄代碼。
    [assignment_seq]         INT           IDENTITY (1, 1) NOT NULL,
    [assignment_id]          AS (
        CONVERT(
            VARCHAR(6),
            'A' + RIGHT('000' + CONVERT(VARCHAR(3), [assignment_seq]), 3)
        )
    ) PERSISTED NOT NULL,

    -- 分配的客戶、負責業務與分配來源。
    [customer_id]            VARCHAR(6)    NOT NULL,
    [salesperson_id]         VARCHAR(6)    NOT NULL,
    [assignment_source_code] VARCHAR(30)   NOT NULL,

    -- 目前分配的 unassigned_at 必須為 NULL；歷史分配則保留解除時間。
    [assigned_at]            DATETIME2(0)  NOT NULL
        CONSTRAINT [df_customer_assignments_assigned_at] DEFAULT (SYSDATETIME()),
    [unassigned_at]          DATETIME2(0)  NULL,
    [is_current]             BIT           NOT NULL
        CONSTRAINT [df_customer_assignments_is_current] DEFAULT ((1)),

    [note]                   NVARCHAR(500) NULL,
    [created_at]             DATETIME2(0)  NOT NULL
        CONSTRAINT [df_customer_assignments_created_at] DEFAULT (SYSDATETIME()),

    CONSTRAINT [pk_customer_assignments]
        PRIMARY KEY CLUSTERED ([assignment_id] ASC),

    CONSTRAINT [fk_customer_assignments_customer]
        FOREIGN KEY ([customer_id])
        REFERENCES [dbo].[customers] ([customer_id]),

    CONSTRAINT [fk_customer_assignments_salesperson]
        FOREIGN KEY ([salesperson_id])
        REFERENCES [dbo].[salespersons] ([salesperson_id]),

    CONSTRAINT [fk_customer_assignments_source]
        FOREIGN KEY ([assignment_source_code])
        REFERENCES [dbo].[assignment_sources] ([assignment_source_code]),

    CONSTRAINT [ck_customer_assignments_dates]
        CHECK (
            [unassigned_at] IS NULL
            OR [unassigned_at] >= [assigned_at]
        ),

    CONSTRAINT [ck_customer_assignments_current_state]
        CHECK (
            ([is_current] = 1 AND [unassigned_at] IS NULL)
            OR
            ([is_current] = 0)
        )
);
GO

-- 關鍵約束：同一位客戶只能有一筆目前有效的分配。
CREATE UNIQUE INDEX [ux_customer_assignments_current_customer]
ON [dbo].[customer_assignments] ([customer_id])
WHERE [is_current] = 1;
GO

-- 支援計算各業務目前負載與名下客戶。
CREATE INDEX [ix_customer_assignments_salesperson_current]
ON [dbo].[customer_assignments] (
    [salesperson_id],
    [is_current],
    [assigned_at] DESC
);
GO

-- 支援查看單一客戶的分配與交接歷史。
CREATE INDEX [ix_customer_assignments_customer_history]
ON [dbo].[customer_assignments] (
    [customer_id],
    [assigned_at] DESC
);
GO
