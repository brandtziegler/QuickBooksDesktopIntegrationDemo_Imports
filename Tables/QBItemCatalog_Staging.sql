/****** Object:  Table [dbo].[QBItemCatalog_Staging]    Script Date: 2026-01-13 1:14:06 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [dbo].[QBItemCatalog_Staging](
	[RunId] [uniqueidentifier] NOT NULL,
	[ListID] [nvarchar](64) NOT NULL,
	[Type] [nvarchar](20) NOT NULL,
	[Name] [nvarchar](100) NULL,
	[FullName] [nvarchar](300) NULL,
	[EditSequence] [nvarchar](50) NULL,
	[SalesPrice] [decimal](18, 4) NULL,
	[PurchaseCost] [decimal](18, 4) NULL,
	[SalesDesc] [nvarchar](4000) NULL,
	[PurchaseDesc] [nvarchar](4000) NULL,
	[IsActive] [bit] NULL,
	[TimeModified] [datetime2](3) NULL,
	[CreatedAtUtc] [datetime2](3) NOT NULL,
 CONSTRAINT [PK_QBItemCatalog_Staging] PRIMARY KEY CLUSTERED 
(
	[RunId] ASC,
	[ListID] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO

ALTER TABLE [dbo].[QBItemCatalog_Staging] ADD  CONSTRAINT [DF_QBItemCatalog_Staging_CreatedAtUtc]  DEFAULT (sysutcdatetime()) FOR [CreatedAtUtc]
GO