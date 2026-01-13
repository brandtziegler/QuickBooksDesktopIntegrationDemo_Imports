/*
------------------------------------------------------------------------------
Procedure: dbo.Qbwc_LogMessage

Purpose:
    Persists structured audit records for QuickBooks Web Connector (QBWC)
    request and response activity during a sync session. Each call captures
    a single logical message event associated with a RunId.

Context:
    - Invoked throughout the QBWC lifecycle (authenticate, sendRequestXML,
      receiveResponseXML, error handling, etc.)
    - Provides a chronological, correlated record of QBWC behavior for
      diagnostics, replay, and troubleshooting
    - All entries are linked to a parent session via RunId

Parameters:
    @RunId        Unique identifier for the QBWC sync session
    @Method       QBWC SOAP method name (e.g., authenticate, sendRequestXML)
    @Direction    Message direction: 'req' (request) or 'resp' (response)
    @StatusCode   Optional QBWC return code (e.g., 1, 100)
    @HResult      Optional HRESULT value returned by QuickBooks
    @Message      Human-readable diagnostic or status message
    @CompanyFile  QuickBooks company file context (if provided by QBWC)
    @PayloadXml   Optional qbXML payload for deep inspection or replay

Behavior:
    - Inserts one row per message into dbo.QbwcMessage
    - Does not modify or aggregate existing records
    - PayloadXml is optional and may be NULL for non-XML messages

Notes:
    - Designed for high-volume logging; indexing strategy should consider
      RunId and insertion timestamp
    - Payload storage is intentional but optional and can be disabled or
      truncated in production environments if required
------------------------------------------------------------------------------
*/

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE   PROCEDURE [dbo].[Qbwc_LogMessage]
    @RunId uniqueidentifier,
    @Method varchar(40),
    @Direction varchar(10),
    @StatusCode int = NULL,
    @HResult nvarchar(50) = NULL,
    @Message nvarchar(4000) = NULL,
    @CompanyFile nvarchar(400) = NULL,
    @PayloadXml xml = NULL
AS
BEGIN
    INSERT INTO dbo.QbwcMessage(RunId, Method, Direction, StatusCode, HResult, Message, CompanyFile, PayloadXml)
    VALUES(@RunId, @Method, @Direction, @StatusCode, @HResult, @Message, @CompanyFile, @PayloadXml);
END

GO

