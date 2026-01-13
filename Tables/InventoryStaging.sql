/****** Object:  Table [dbo].[InventoryStaging]    Script Date: 2026-01-12 7:16:35 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [dbo].[InventoryStaging](
	[Id] [bigint] IDENTITY(1,1) NOT NULL,
	[RunId] [uniqueidentifier] NOT NULL,
	[ListID] [nvarchar](64) NOT NULL,
	[FullName] [nvarchar](300) NOT NULL,
	[EditSequence] [nvarchar](50) NULL,
	[QuantityOnHand] [decimal](18, 4) NOT NULL,
	[SalesPrice] [decimal](18, 4) NULL,
	[PurchaseCost] [decimal](18, 4) NULL,
	[CreatedAtUtc] [datetime2](3) NOT NULL,
	[Name] [nvarchar](100) NULL,
	[SalesDesc] [nvarchar](4000) NULL,
	[PurchaseDesc] [nvarchar](4000) NULL,
	[ManufacturerPartNum] [nvarchar](100) NULL,
	[TimeModified] [datetime2](3) NULL,
PRIMARY KEY CLUSTERED 
(
	[Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO

ALTER TABLE [dbo].[InventoryStaging] ADD  DEFAULT (sysutcdatetime()) FOR [CreatedAtUtc]
GO