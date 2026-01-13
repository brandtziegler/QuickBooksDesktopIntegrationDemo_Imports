/****** Object:  Table [dbo].[QbXmlLog]    Script Date: 2026-01-13 1:48:46 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [dbo].[QbXmlLog](
	[LogId] [bigint] IDENTITY(1,1) NOT NULL,
	[RunId] [uniqueidentifier] NOT NULL,
	[RequestGuid] [uniqueidentifier] NOT NULL,
	[Direction] [nvarchar](25) NOT NULL,
	[Phase] [nvarchar](32) NOT NULL,
	[RequestType] [nvarchar](64) NULL,
	[CompanyFile] [nvarchar](260) NULL,
	[IteratorId] [nvarchar](100) NULL,
	[InvoiceId] [int] NULL,
	[RefNumber] [nvarchar](50) NULL,
	[StatusCode] [int] NULL,
	[HResult] [nvarchar](16) NULL,
	[Message] [nvarchar](4000) NULL,
	[PayloadSha256] [varbinary](32) NULL,
	[PayloadSizeBytes] [int] NULL,
	[DurationMs] [int] NULL,
	[PayloadXml] [nvarchar](max) NULL,
	[CreatedAtUtc] [datetime2](3) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[LogId] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO

ALTER TABLE [dbo].[QbXmlLog] ADD  CONSTRAINT [DF_QbXmlLog_CreatedAtUtc]  DEFAULT (sysutcdatetime()) FOR [CreatedAtUtc]
GO