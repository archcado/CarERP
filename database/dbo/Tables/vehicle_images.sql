/* ==================== 06_vehicle_images ==================== */
CREATE TABLE [dbo].[vehicle_images] (
    [image_id] BIGINT IDENTITY(1,1) NOT NULL,
    [vehicle_id] VARCHAR(6) NOT NULL,
    [image_url] NVARCHAR(500) NOT NULL,
    [is_main] BIT NOT NULL
        CONSTRAINT [df_vehicle_images_is_main] DEFAULT ((0)),
    [display_order] INT NOT NULL
        CONSTRAINT [df_vehicle_images_display_order] DEFAULT ((0)),
    [created_at] DATETIME2(0) NOT NULL
        CONSTRAINT [df_vehicle_images_created_at] DEFAULT (SYSDATETIME()),

    CONSTRAINT [pk_vehicle_images]
        PRIMARY KEY CLUSTERED ([image_id]),

    CONSTRAINT [fk_vehicle_images_vehicle]
        FOREIGN KEY ([vehicle_id])
        REFERENCES [dbo].[vehicles] ([vehicle_id]),

    CONSTRAINT [ck_vehicle_images_display_order]
        CHECK ([display_order] >= 0)
);
GO

CREATE INDEX [ix_vehicle_images_vehicle_order]
ON [dbo].[vehicle_images] ([vehicle_id], [display_order], [image_id]);
GO

CREATE UNIQUE INDEX [uq_vehicle_images_main]
ON [dbo].[vehicle_images] ([vehicle_id])
WHERE [is_main] = 1;
GO