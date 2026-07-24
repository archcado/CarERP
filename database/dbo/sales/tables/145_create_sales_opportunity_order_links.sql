/* ============================================================================
   檔案：145_create_sales_opportunity_order_links.sql
   模組：業務模組

   用途：
   在不修改 dbo.orders 結構與訂單模組程式的前提下，
   由業務模組保存銷售商機與既有訂單的一對一關聯。

   執行時機：
   dbo.sales_opportunities、dbo.orders、dbo.employees 建立完成後。
   ============================================================================ */

USE [CarERP];
GO

IF OBJECT_ID(N'dbo.sales_opportunity_order_links', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[sales_opportunity_order_links] (
        [opportunity_id]       VARCHAR(6)   NOT NULL,
        [order_id]             VARCHAR(6)   NOT NULL,
        [linked_by_employee_id] VARCHAR(6)  NOT NULL,
        [linked_at]            DATETIME2(0) NOT NULL
            CONSTRAINT [df_sales_opportunity_order_links_linked_at]
                DEFAULT (SYSDATETIME()),

        CONSTRAINT [pk_sales_opportunity_order_links]
            PRIMARY KEY CLUSTERED ([opportunity_id] ASC),

        CONSTRAINT [uq_sales_opportunity_order_links_order]
            UNIQUE ([order_id]),

        CONSTRAINT [fk_sales_opportunity_order_links_opportunity]
            FOREIGN KEY ([opportunity_id])
            REFERENCES [dbo].[sales_opportunities] ([opportunity_id]),

        CONSTRAINT [fk_sales_opportunity_order_links_order]
            FOREIGN KEY ([order_id])
            REFERENCES [dbo].[orders] ([order_id]),

        CONSTRAINT [fk_sales_opportunity_order_links_employee]
            FOREIGN KEY ([linked_by_employee_id])
            REFERENCES [dbo].[employees] ([employee_id])
    );

    CREATE INDEX [ix_sales_opportunity_order_links_linked_at]
        ON [dbo].[sales_opportunity_order_links] ([linked_at] DESC);
END;
GO
