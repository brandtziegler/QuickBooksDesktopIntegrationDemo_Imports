SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [dbo].[QbwcSession](
	[Id] [bigint] IDENTITY(1,1) NOT NULL,
	[RunId] [uniqueidentifier] NOT NULL,
	[StartedAtUtc] [datetime2](3) NOT NULL,
	[EndedAtUtc] [datetime2](3) NULL,
	[QbwcUser] [nvarchar](100) NULL,
	[CompanyFile] [nvarchar](400) NULL,
	[Ticket] [nvarchar](200) NULL,
	[ClientVersion] [nvarchar](40) NULL,
	[ServerVersion] [nvarchar](40) NULL,
	[LastError] [nvarchar](max) NULL,
	[Notes] [nvarchar](400) NULL,
PRIMARY KEY CLUSTERED 
(
	[Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO

ALTER TABLE [dbo].[QbwcSession] ADD  DEFAULT (sysutcdatetime()) FOR [StartedAtUtc]
GO