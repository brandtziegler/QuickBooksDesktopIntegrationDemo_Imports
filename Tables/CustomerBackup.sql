/****** Object:  Table [dbo].[CustomerBackup]    Script Date: 2026-01-12 6:44:44 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [dbo].[CustomerBackup](
	[CustomerID] [int] IDENTITY(1,1) NOT NULL,
	[ID] [nvarchar](64) NOT NULL,
	[ParentID] [nvarchar](64) NULL,
	[CustomerName] [nvarchar](255) NOT NULL,
	[ParentName] [nvarchar](255) NULL,
	[Company] [nvarchar](255) NULL,
	[FullName] [nvarchar](255) NULL,
	[FirstName] [nvarchar](100) NULL,
	[LastName] [nvarchar](100) NULL,
	[AccountNumber] [nvarchar](50) NULL,
	[Phone] [nvarchar](50) NULL,
	[Email] [nvarchar](255) NULL,
	[Notes] [nvarchar](max) NULL,
	[JobStatus] [nvarchar](100) NULL,
	[JobStartDate] [date] NULL,
	[JobProjectedEndDate] [date] NULL,
	[JobDescription] [nvarchar](max) NULL,
	[JobType] [nvarchar](100) NULL,
	[JobTypeId] [nvarchar](50) NULL,
	[Description] [nvarchar](max) NULL,
	[SubLevelId] [int] NOT NULL,
	[FullAddress] [varchar](max) NULL,
	[LastUpdated] [datetime2](7) NOT NULL,
	[UpdateType] [char](1) NOT NULL,
	[MaterializedPath] [nvarchar](1024) NULL,
	[PathIds] [nvarchar](512) NULL,
	[Depth] [int] NULL,
	[RootId] [int] NULL,
	[QBLastUpdated] [datetime2](3) NULL,
	[IsActive] [bit] NOT NULL,
	[ServerUpdatedAt] [datetime2](3) NOT NULL,
	[ChangeVersion] [timestamp] NOT NULL,
	[EffectiveActive] [bit] NOT NULL,
	[ParentCustomerID] [int] NULL,
	[EditSequence] [nvarchar](50) NULL,
 CONSTRAINT [PK_CustomerBackup] PRIMARY KEY CLUSTERED 
(
	[CustomerID] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO
