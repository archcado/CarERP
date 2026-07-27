USE [CarERP];
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID(N'dbo.user_accounts', N'U') IS NULL
BEGIN
    THROW 52000, N'缺少 dbo.user_accounts，請先完成 CarERP 核心資料表部署。', 1;
END;
GO

IF OBJECT_ID(N'dbo.password_reset_codes', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[password_reset_codes] (
        [reset_id] BIGINT IDENTITY(1,1) NOT NULL,
        [user_id] BIGINT NOT NULL,
        [code_hash] VARCHAR(255) NOT NULL,
        [expires_at] DATETIME2(0) NOT NULL,
        [attempt_count] INT NOT NULL CONSTRAINT [df_password_reset_codes_attempt_count] DEFAULT ((0)),
        [last_sent_at] DATETIME2(0) NOT NULL,
        [used_at] DATETIME2(0) NULL,
        [created_at] DATETIME2(0) NOT NULL CONSTRAINT [df_password_reset_codes_created_at] DEFAULT (SYSDATETIME()),
        CONSTRAINT [pk_password_reset_codes] PRIMARY KEY CLUSTERED ([reset_id]),
        CONSTRAINT [fk_password_reset_codes_user] FOREIGN KEY ([user_id])
            REFERENCES [dbo].[user_accounts]([user_id]),
        CONSTRAINT [ck_password_reset_codes_attempt_count] CHECK ([attempt_count] >= 0)
    );

    CREATE INDEX [ix_password_reset_codes_user_latest]
        ON [dbo].[password_reset_codes] ([user_id], [reset_id] DESC);
END;
GO
