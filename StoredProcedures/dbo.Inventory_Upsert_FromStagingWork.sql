/*****************************************************************************************
 File:        Inventory_Upsert_FromStagingWork.sql
 Object:      dbo.Inventory_Upsert_FromStagingWork
 Type:        Stored Procedure
 Database:    SQL Server

 Purpose:
 --------
 Upserts inventory records from the staging *work* view
 `vwInventory_StagingUpsertWork` into `dbo.InventoryData`.

 This procedure is designed to be:
 - Idempotent (safe to re-run for the same staging batch)
 - Deterministic (behavior controlled by ActionCode)
 - Transactionally safe (single explicit transaction with XACT_ABORT)

 Source:
 -------
 Input rows come from:
   dbo.vwInventory_StagingUpsertWork

 Required columns:
   - ListID                  (QuickBooks inventory identifier)
   - SalesDesc               (item name / description)
   - PurchaseCost
   - SalesPrice
   - QuantityOnHand
   - ManufacturerPartNum
   - ActionCode              ('I' = Insert, 'U' = Update)

 Logic Overview:
 ---------------
 - MATCHED rows with ActionCode = 'U'
     → UPDATE existing InventoryData row
 - NOT MATCHED rows with ActionCode = 'I'
     → INSERT new InventoryData row
 - Rows with mismatched ActionCode are ignored by design

 Data Handling Rules:
 --------------------
 - String fields are trimmed and converted to NULL when empty
 - Monetary values are rounded to 2 decimals
 - QuantityOnHand is rounded and cast to INT
 - Inventory items are always marked IsActive = 1
 - LastUpdated is set using SYSUTCDATETIME()
 - LastTrans is stamped as 'I' or 'U'

 Transaction & Safety:
 ---------------------
 - Runs inside an explicit transaction
 - SET XACT_ABORT ON ensures automatic rollback on error
 - MERGE output is captured to summarize applied changes

 Output:
 -------
 Returns a summary result set:
   AppliedAction | Cnt
   --------------+----
   I             | <insert count>
   U             | <update count>

 Notes:
 ------
 - MERGE is used intentionally; ensure upstream staging logic
   prevents duplicate ListID rows per execution.
 - No deletes are performed by this procedure.
 - Designed for QuickBooks inventory sync workflows.

*****************************************************************************************/

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE   PROCEDURE [dbo].[Inventory_Upsert_FromStagingWork]
AS
BEGIN
  SET NOCOUNT ON;
  SET XACT_ABORT ON;

  BEGIN TRAN;

  -- summarize what MERGE does
  DECLARE @mergeSummary TABLE (ActionName nvarchar(10));

  ;WITH SourceRows AS (
    SELECT
      w.ListID,
      w.SalesDesc,
      w.PurchaseCost,
      w.SalesPrice,
      w.QuantityOnHand,
      w.ManufacturerPartNum,
      w.ActionCode       -- 'I' or 'U'
    FROM dbo.vwInventory_StagingUpsertWork AS w
  )
  MERGE dbo.InventoryData AS tgt
  USING SourceRows AS src
    ON tgt.QuickBooksInvID = src.ListID
  WHEN MATCHED AND src.ActionCode = 'U' THEN
    UPDATE SET
      ItemName               = NULLIF(LTRIM(RTRIM(src.SalesDesc)), ''),
      Description            = NULLIF(LTRIM(RTRIM(src.SalesDesc)), ''),
      Cost                   = ROUND(ISNULL(src.PurchaseCost, 0.00), 2),
      SalesPrice             = ROUND(ISNULL(src.SalesPrice , 0.00), 2),
      OnHand                 = CAST(ROUND(ISNULL(src.QuantityOnHand, 0.0), 0) AS int),
      ManufacturerPartNumber = NULLIF(LTRIM(RTRIM(src.ManufacturerPartNum)), ''),
      IsActive               = 1,
      LastUpdated            = SYSUTCDATETIME(),
      LastTrans              = 'U'
  WHEN NOT MATCHED BY TARGET AND src.ActionCode = 'I' THEN
    INSERT
      ( ItemName, ManufacturerPartNumber, Description, Cost, SalesPrice,
        ReorderPoint, OnHand, AverageCost, IncomeAccountID,
        QuickBooksInvID, LastRestockedDate, IsActive, LastUpdated, LastTrans )
    VALUES
      ( NULLIF(LTRIM(RTRIM(src.SalesDesc)), ''),
        NULLIF(LTRIM(RTRIM(src.ManufacturerPartNum)), ''),
        NULLIF(LTRIM(RTRIM(src.SalesDesc)), ''),
        ROUND(ISNULL(src.PurchaseCost, 0.00), 2),
        ROUND(ISNULL(src.SalesPrice , 0.00), 2),
        NULL,
        CAST(ROUND(ISNULL(src.QuantityOnHand, 0.0), 0) AS int),
        NULL, NULL,
        src.ListID, NULL, 1, SYSUTCDATETIME(), 'I')
  OUTPUT $action INTO @mergeSummary(ActionName);

  COMMIT;

  -- Return a quick summary (U/A counts)
  SELECT
    AppliedAction =
      CASE ActionName WHEN 'INSERT' THEN 'I' WHEN 'UPDATE' THEN 'U' ELSE ActionName END,
    Cnt = COUNT(*)
  FROM @mergeSummary
  GROUP BY ActionName;
END

GO
