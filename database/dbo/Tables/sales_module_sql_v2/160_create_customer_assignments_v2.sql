/*
========================================================================
LEGACY SQL — 已停用，禁止用於正式部署

本檔為舊版 Schema（Sales Schema v2），僅供歷史比對與資料遷移分析。
正式資料庫請使用：

database/deployment/000_deploy_schema_v3.sql

禁止單獨執行本檔，避免與 Schema v3 建立同名資料表。
========================================================================
*/

-- ============================================================================
-- 瑼??迂嚗?60_create_customer_assignments_v2.sql
-- 鞈?摨恬?SQL Server
-- 璅∠?嚗恥?嗅??恣??
--
-- ?券?
--   靽?摰Ｘ??蝯行平?犖?∠?摰甇瑕嚗??祇?甈∪????啣???
--   ?晷靘???????閫???????
--
-- ?垢撠?嚗?
--   customer-distribute.js ?閬?assignmentId?mployeeId?ustomerId??
--   assignedAt?sCurrent?ssignmentSource?nassignedAt??
--
-- ?詨??平閬?嚗?
--   1. ??雿恥?嗅?銝???芾??蝑?is_current = 1 ????
--   2. ???????????澈 Transaction 銝哨?
--      a. 撠?蝝??is_current ?寧 0??
--      b. 撖怠 unassigned_at??
--      c. ?啣??啁??桀???蝝??
--   3. 甇瑕蝝???舐?亙?歹??血??⊥?餈質馱璆剖?鈭斗??
--
-- ?訾???嚗?
--   customers
--   salespersons
--   assignment_sources
-- ============================================================================

-- 撱箇?摰Ｘ??甇瑕銵具?
CREATE TABLE [dbo].[customer_assignments] (
    -- ?Ｙ??垢雿輻??A001?002 蝑????誨蝣潦?
    [assignment_seq]         INT           IDENTITY (1, 1) NOT NULL,
    [assignment_id]          AS (
        CONVERT(
            VARCHAR(6),
            'A' + RIGHT('000' + CONVERT(VARCHAR(3), [assignment_seq]), 3)
        )
    ) PERSISTED NOT NULL,

    -- ???恥?嗚?鞎祆平????靘???
    [customer_id]            VARCHAR(6)    NOT NULL,
    [salesperson_id]         VARCHAR(6)    NOT NULL,
    [assignment_source_code] VARCHAR(30)   NOT NULL,

    -- ?桀?????unassigned_at 敹???NULL嚗風?脣???靽?閫?????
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

-- ?蝝?嚗?銝雿恥?嗅?賣?銝蝑????????
CREATE UNIQUE INDEX [ux_customer_assignments_current_customer]
ON [dbo].[customer_assignments] ([customer_id])
WHERE [is_current] = 1;
GO

-- ?舀閮??平???頛???摰Ｘ??
CREATE INDEX [ix_customer_assignments_salesperson_current]
ON [dbo].[customer_assignments] (
    [salesperson_id],
    [is_current],
    [assigned_at] DESC
);
GO

-- ?舀?亦??桐?摰Ｘ????鈭斗甇瑕??
CREATE INDEX [ix_customer_assignments_customer_history]
ON [dbo].[customer_assignments] (
    [customer_id],
    [assigned_at] DESC
);
GO
