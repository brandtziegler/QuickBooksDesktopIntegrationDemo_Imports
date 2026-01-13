/*
------------------------------------------------------------------------------
Procedure: dbo.Qbwc_StartSession

Purpose:
    Initializes a new QuickBooks Web Connector (QBWC) sync session.
    This procedure creates a persistent audit record representing the
    start of a single QBWC execution lifecycle.

Context:
    - Invoked during the authenticate() phase of the QBWC SOAP handshake
    - Establishes the canonical RunId used to correlate all subsequent
      requests, responses, and audit log entries for the session
    - The session record remains active until explicitly closed by
      dbo.Qbwc_EndSession

Parameters:
    @RunId        Unique identifier for the QBWC sync execution
    @QbwcUser     QBWC username provided during authentication
    @CompanyFile  QuickBooks company file name supplied by QBWC (if available)
    @Ticket       QBWC-generated session ticket used for subsequent calls

Behavior:
    - Inserts a single row into dbo.QbwcSession
    - Does not perform validation or duplication checks; callers are
      responsible for ensuring RunId uniqueness
    - All timestamps are expected to be managed by table defaults or
      companion procedures

Notes:
    - This procedure should be called exactly once per QBWC session
    - RunId is treated as immutable for the lifetime of the session
    - Designed for observability, diagnostics, and replay analysis
------------------------------------------------------------------------------
*/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE   PROCEDURE [dbo].[Qbwc_StartSession]
    @RunId uniqueidentifier,
    @QbwcUser nvarchar(100),
    @CompanyFile nvarchar(400),
    @Ticket nvarchar(200)
AS
BEGIN
    INSERT INTO dbo.QbwcSession(RunId, QbwcUser, CompanyFile, Ticket)
    VALUES(@RunId, @QbwcUser, @CompanyFile, @Ticket);
END

GO
