-- File: 160_add_extended_properties_v3.sql
-- Version: v3
-- Module: deployment
-- Purpose: Add or update v3 MS_Description metadata for formal accounting summary views.
-- Database: CarERP
-- Dependencies: vw_sales_accounting_summary_v3, vw_sales_accounting_ledger_v3, vw_purchase_accounting_summary_v3
-- Execution order: 160
-- 中文整合來源說明：集中管理正式帳務 View 的中文描述，避免與資料表註解腳本重複。

DECLARE @descriptions TABLE (
    [object_type] VARCHAR(10) NOT NULL,
    [object_name] SYSNAME NOT NULL,
    [column_name] SYSNAME NULL,
    [description] NVARCHAR(4000) NOT NULL
);

INSERT INTO @descriptions ([object_type], [object_name], [column_name], [description]) VALUES
('VIEW', N'vw_sales_accounting_summary_v3', NULL, N'銷售帳務彙總 View，先聚合收入、收款、整備與佣金後再輸出單筆摘要。'),
('VIEW', N'vw_sales_accounting_ledger_v3', NULL, N'銷售帳務流水 View，保留每筆分錄的現金與收入變動，以及累計餘額。'),
('VIEW', N'vw_purchase_accounting_summary_v3', NULL, N'採購帳務彙總 View，先聚合付款與沖回後再輸出單筆應付摘要。');

DECLARE
    @object_type VARCHAR(10),
    @object_name SYSNAME,
    @column_name SYSNAME,
    @description NVARCHAR(4000),
    @object_id INT,
    @column_id INT;

DECLARE description_cursor CURSOR LOCAL FAST_FORWARD FOR
SELECT [object_type], [object_name], [column_name], [description]
FROM @descriptions
ORDER BY [object_type], [object_name], [column_name];

OPEN description_cursor;

FETCH NEXT FROM description_cursor INTO @object_type, @object_name, @column_name, @description;

WHILE @@FETCH_STATUS = 0
BEGIN
    SET @object_id = OBJECT_ID(N'[dbo].[' + @object_name + N']');

    IF @object_id IS NULL
    BEGIN
        THROW 50001, N'Extended property target object not found.', 1;
    END;

    IF @column_name IS NULL
    BEGIN
        IF EXISTS (
            SELECT 1
            FROM sys.extended_properties ep
            WHERE ep.[class] = 1
              AND ep.[major_id] = @object_id
              AND ep.[minor_id] = 0
              AND ep.[name] = N'MS_Description'
        )
        BEGIN
            EXEC sys.sp_updateextendedproperty
                @name = N'MS_Description',
                @value = @description,
                @level0type = N'SCHEMA',
                @level0name = N'dbo',
                @level1type = @object_type,
                @level1name = @object_name;
        END
        ELSE
        BEGIN
            EXEC sys.sp_addextendedproperty
                @name = N'MS_Description',
                @value = @description,
                @level0type = N'SCHEMA',
                @level0name = N'dbo',
                @level1type = @object_type,
                @level1name = @object_name;
        END;
    END
    ELSE
    BEGIN
        SET @column_id = COLUMNPROPERTY(@object_id, @column_name, 'ColumnId');

        IF @column_id IS NULL
        BEGIN
            THROW 50002, N'Extended property target column not found.', 1;
        END;

        IF EXISTS (
            SELECT 1
            FROM sys.extended_properties ep
            WHERE ep.[class] = 1
              AND ep.[major_id] = @object_id
              AND ep.[minor_id] = @column_id
              AND ep.[name] = N'MS_Description'
        )
        BEGIN
            EXEC sys.sp_updateextendedproperty
                @name = N'MS_Description',
                @value = @description,
                @level0type = N'SCHEMA',
                @level0name = N'dbo',
                @level1type = @object_type,
                @level1name = @object_name,
                @level2type = N'COLUMN',
                @level2name = @column_name;
        END
        ELSE
        BEGIN
            EXEC sys.sp_addextendedproperty
                @name = N'MS_Description',
                @value = @description,
                @level0type = N'SCHEMA',
                @level0name = N'dbo',
                @level1type = @object_type,
                @level1name = @object_name,
                @level2type = N'COLUMN',
                @level2name = @column_name;
        END;
    END;

    FETCH NEXT FROM description_cursor INTO @object_type, @object_name, @column_name, @description;
END;

CLOSE description_cursor;
DEALLOCATE description_cursor;
GO