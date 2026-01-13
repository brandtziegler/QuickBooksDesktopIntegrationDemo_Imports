/*
------------------------------------------------------------------------------
Procedure: dbo.Qbwc_EndSession

Purpose:
    Marks the completion of a QuickBooks Web Connector (QBWC) sync session.
    This procedure records the UTC end timestamp and any terminal error
    message associated with the session run.

Context:
    - Each QBWC sync execution is identified by a unique RunId (GUID)
    - RunId is created at authentication time and persists for the life
      of the QBWC session
    - This procedure is invoked when QBWC calls closeConnection() or when
      a terminal error condition is reached

Parameters:
    @RunId      Unique identifier for the QBWC sync session
    @LastError  Optional error message captured at session termination

Behavior:
    - Updates EndedAtUtc using sysutcdatetime() for consistency
    - Persists the final error state, if provided
    - No rows are inserted or deleted; this is a terminal state update

Notes:
    - Idempotent by design: calling multiple times updates the same row
    - Intended for auditability and post-run diagnostics
------------------------------------------------------------------------------
*/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE   PROCEDURE [dbo].[Qbwc_EndSession]
    @RunId uniqueidentifier,
    @LastError nvarchar(max) = NULL
AS
BEGIN
    UPDATE dbo.QbwcSession
    SET EndedAtUtc = sysutcdatetime(), LastError = @LastError
    WHERE RunId = @RunId;
END

GO


