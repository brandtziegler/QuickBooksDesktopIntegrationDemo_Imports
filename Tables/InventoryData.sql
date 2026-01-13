/****** Object:  Table [dbo].[InventoryData]    Script Date: 2026-01-13 12:39:13 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [dbo].[InventoryData](
	[InventoryID] [int] IDENTITY(1,1) NOT NULL,
	[ItemName] [varchar](100) NULL,
	[ManufacturerPartNumber] [varchar](max) NULL,
	[Description] [varchar](255) NULL,
	[Cost] [decimal](10, 2) NULL,
	[SalesPrice] [decimal](10, 2) NULL,
	[ReorderPoint] [int] NULL,
	[OnHand] [int] NULL,
	[AverageCost] [decimal](10, 2) NULL,
	[IncomeAccountID] [int] NULL,
	[QuickBooksInvID] [varchar](50) NULL,
	[LastRestockedDate] [datetime] NULL,
	[IsActive] [bit] NOT NULL,
	[LastUpdated] [datetime2](3) NULL,
	[LastTrans] [char](1) NULL,
PRIMARY KEY CLUSTERED 
(
	[InventoryID] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO

ALTER TABLE [dbo].[InventoryData] ADD  CONSTRAINT [DF_InventoryData_IsActive]  DEFAULT ((1)) FOR [IsActive]
GO

ALTER TABLE [dbo].[InventoryData]  WITH CHECK ADD FOREIGN KEY([IncomeAccountID])
REFERENCES [dbo].[IncomeAccount] ([IncomeAccountID])
GO

