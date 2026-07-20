/* =====================================================================
   檔案：021_migrate_customer_sources_camel_case.sql
   資料庫：CarERP（SQL Server）
   目的：在保留既有 source_id 與外鍵關聯的前提下，統一客戶來源代碼。

   影響資料表：
   1. dbo.customer_sources
   2. dbo.customers（只有合併重複 walkIn 時更新 source_id）

   SOCIAL_MEDIA 無法由現有欄位可靠拆分平台：
   - 無客戶引用時直接刪除。
   - 有客戶引用時改為 socialMediaLegacy 並停用，等待人工分類。
   ===================================================================== */

SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @walkInKeepId TINYINT;
    DECLARE @walkInDuplicateId TINYINT;
    DECLARE @socialMediaId TINYINT;

    /* 1. 合併 WALK_IN 與 walkIn，優先保留既有 WALK_IN 的 source_id。 */
    SELECT @walkInKeepId = [source_id]
    FROM [dbo].[customer_sources]
    WHERE [source_name] = 'WALK_IN';

    SELECT @walkInDuplicateId = [source_id]
    FROM [dbo].[customer_sources]
    WHERE [source_name] = 'walkIn';

    IF @walkInKeepId IS NULL AND @walkInDuplicateId IS NOT NULL
    BEGIN
        SET @walkInKeepId = @walkInDuplicateId;
        SET @walkInDuplicateId = NULL;
    END;

    IF @walkInKeepId IS NULL
    BEGIN
        INSERT INTO [dbo].[customer_sources]
        (
            [source_name],
            [description],
            [is_active]
        )
        VALUES
        (
            'walkIn',
            CONVERT(VARCHAR(200), N'門市來客'),
            1
        );

        SET @walkInKeepId = CONVERT(TINYINT, SCOPE_IDENTITY());
    END;

    IF @walkInDuplicateId IS NOT NULL
       AND @walkInDuplicateId <> @walkInKeepId
    BEGIN
        UPDATE [dbo].[customers]
        SET [source_id] = @walkInKeepId,
            [updated_at] = SYSDATETIME()
        WHERE [source_id] = @walkInDuplicateId;

        DELETE FROM [dbo].[customer_sources]
        WHERE [source_id] = @walkInDuplicateId;
    END;

    UPDATE [dbo].[customer_sources]
    SET [source_name] = 'walkIn',
        [description] = CONVERT(VARCHAR(200), N'門市來客'),
        [is_active] = 1
    WHERE [source_id] = @walkInKeepId;

    /* 2. 原地更新代碼，保留各來源原本的 source_id。 */
    UPDATE [dbo].[customer_sources]
    SET [source_name] = 'officialWebsite',
        [description] = CONVERT(VARCHAR(200), N'官方網站'),
        [is_active] = 1
    WHERE [source_name] IN ('website', 'WEBSITE');

    UPDATE [dbo].[customer_sources]
    SET [source_name] = 'googleSearch',
        [description] = CONVERT(VARCHAR(200), N'Google 搜尋'),
        [is_active] = 1
    WHERE [source_name] = 'google';

    UPDATE [dbo].[customer_sources]
    SET [source_name] = 'lineOfficial',
        [description] = CONVERT(VARCHAR(200), N'LINE 官方帳號'),
        [is_active] = 1
    WHERE [source_name] = 'line';

    UPDATE [dbo].[customer_sources]
    SET [source_name] = 'customerReferral',
        [description] = CONVERT(VARCHAR(200), N'客戶轉介'),
        [is_active] = 1
    WHERE [source_name] IN ('referral', 'REFERRAL');

    UPDATE [dbo].[customer_sources]
    SET [source_name] = 'other',
        [description] = CONVERT(VARCHAR(200), N'其他'),
        [is_active] = 1
    WHERE [source_name] = 'OTHER';

    UPDATE [dbo].[customer_sources]
    SET [description] = CONVERT(VARCHAR(200), N'Facebook'),
        [is_active] = 1
    WHERE [source_name] = 'facebook';

    UPDATE [dbo].[customer_sources]
    SET [description] = CONVERT(VARCHAR(200), N'Instagram'),
        [is_active] = 1
    WHERE [source_name] = 'instagram';

    UPDATE [dbo].[customer_sources]
    SET [description] = CONVERT(VARCHAR(200), N'活動名單'),
        [is_active] = 1
    WHERE [source_name] = 'event';

    /* 3. SOCIAL_MEDIA 採過渡處理，不猜測實際平台。 */
    SELECT @socialMediaId = [source_id]
    FROM [dbo].[customer_sources]
    WHERE [source_name] = 'SOCIAL_MEDIA';

    IF @socialMediaId IS NOT NULL
    BEGIN
        IF EXISTS
        (
            SELECT 1
            FROM [dbo].[customers]
            WHERE [source_id] = @socialMediaId
        )
        BEGIN
            UPDATE [dbo].[customer_sources]
            SET [source_name] = 'socialMediaLegacy',
                [description] = CONVERT(VARCHAR(200), N'歷史社群媒體資料，待人工分類'),
                [is_active] = 0
            WHERE [source_id] = @socialMediaId;
        END
        ELSE
        BEGIN
            DELETE FROM [dbo].[customer_sources]
            WHERE [source_id] = @socialMediaId;
        END;
    END;

    /* 4. 補齊正式來源。 */
    INSERT INTO [dbo].[customer_sources]
    (
        [source_name],
        [description],
        [is_active]
    )
    SELECT
        source.[source_name],
        CONVERT(VARCHAR(200), source.[description]),
        1
    FROM
    (
        VALUES
            ('officialWebsite', N'官方網站'),
            ('googleSearch', N'Google 搜尋'),
            ('facebook', N'Facebook'),
            ('instagram', N'Instagram'),
            ('lineOfficial', N'LINE 官方帳號'),
            ('walkIn', N'門市來客'),
            ('customerReferral', N'客戶轉介'),
            ('event', N'活動名單'),
            ('other', N'其他'),
            ('auto8891', N'8891 汽車平台'),
            ('sumPlatform', N'SUM 汽車平台'),
            ('hotPlatform', N'HOT 大聯盟'),
            ('phoneInquiry', N'電話來詢')
    ) AS source ([source_name], [description])
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM [dbo].[customer_sources] target
        WHERE target.[source_name] = source.[source_name]
    );

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;
END CATCH;
GO

/* 5. 執行結果與待人工分類資料。 */
SELECT
    source.[source_id],
    source.[source_name],
    source.[description],
    source.[is_active],
    COUNT(customer.[customer_id]) AS [customer_count]
FROM [dbo].[customer_sources] source
LEFT JOIN [dbo].[customers] customer
    ON customer.[source_id] = source.[source_id]
GROUP BY
    source.[source_id],
    source.[source_name],
    source.[description],
    source.[is_active]
ORDER BY source.[source_id];

SELECT
    customer.[customer_id],
    customer.[customer_name],
    customer.[customer_phone],
    customer.[customer_email],
    customer.[customer_note]
FROM [dbo].[customers] customer
INNER JOIN [dbo].[customer_sources] source
    ON source.[source_id] = customer.[source_id]
WHERE source.[source_name] = 'socialMediaLegacy'
ORDER BY customer.[customer_id];
GO
