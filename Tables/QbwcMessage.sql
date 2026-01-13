/****** Object:  Table [dbo].[QbwcMessage]    Script Date: 2026-01-12 6:42:45 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [dbo].[QbwcMessage](
	[Id] [bigint] IDENTITY(1,1) NOT NULL,
	[RunId] [uniqueidentifier] NOT NULL,
	[CreatedAtUtc] [datetime2](3) NOT NULL,
	[Method] [varchar](40) NOT NULL,
	[Direction] [varchar](10) NOT NULL,
	[StatusCode] [int] NULL,
	[HResult] [nvarchar](50) NULL,
	[Message] [nvarchar](4000) NULL,
	[CompanyFile] [nvarchar](400) NULL,
	[PayloadXml] [xml] NULL,
PRIMARY KEY CLUSTERED 
(
	[Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO

ALTER TABLE [dbo].[QbwcMessage] ADD  DEFAULT (sysutcdatetime()) FOR [CreatedAtUtc]
GO
