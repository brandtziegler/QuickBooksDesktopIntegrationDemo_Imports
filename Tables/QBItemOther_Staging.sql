/****** Object:  Table [dbo].[QBItemOther_Staging]    Script Date: 2026-01-13 1:21:20 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [dbo].[QBItemOther_Staging](
	[Id] [bigint] IDENTITY(1,1) NOT NULL,
	[RunId] [uniqueidentifier] NOT NULL,
	[ListID] [nvarchar](64) NOT NULL,
	[Type] [nvarchar](32) NOT NULL,
	[Name] [nvarchar](300) NULL,
	[FullName] [nvarchar](300) NULL,
	[SalesDesc] [nvarchar](4000) NULL,
	[PurchaseDesc] [nvarchar](4000) NULL,
	[SalesPrice] [decimal](18, 4) NULL,
	[PurchaseCost] [decimal](18, 4) NULL,
	[IsActive] [bit] NULL,
	[TimeModified] [datetime2](3) NULL,
	[CreatedAtUtc] [datetime2](3) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO

ALTER TABLE [dbo].[QBItemOther_Staging] ADD  CONSTRAINT [DF_QBItemOther_Staging_CreatedAtUtc]  DEFAULT (sysutcdatetime()) FOR [CreatedAtUtc]
GO
