/*
------------------------------------------------------------------------------
Procedure: dbo.Customer_SyncFromBackup_FullRefresh

Purpose:
    Performs a full, authoritative synchronization of customer data from the
    CustomerBackup staging table into the primary Customer table. This procedure
    is intended to be executed only after all pages of QuickBooks customer data
    have been successfully ingested into staging.

High-Level Workflow:
    1. Acquire an exclusive application lock to prevent concurrent sync runs
    2. Upsert new and updated customers from staging (insert / update)
    3. Resolve ParentCustomerID relationships post-merge
    4. Soft-inactivate customers missing from the backup snapshot (optional)
    5. Rebuild hierarchical paths for all customers
    6. Recompute EffectiveActive flags across the full customer tree
    7. Emit a summary of actions performed

Parameters:
    @DryRun
        When set to 1, no data is modified. Instead, preview result sets are
        returned for upserts and soft-inactivations.

    @EnableSoftInactivate
        Controls whether customers missing from the backup snapshot are
        soft-deactivated (IsActive = 0).

    @SoftDeleteUpdateType
        UpdateType value applied to soft-inactivated customers.

Concurrency & Safety:
    - Uses sp_getapplock with an Exclusive lock to ensure only one full sync
      runs at a time.
    - All write operations are transactional and atomic per phase.
    - Lock is explicitly released on both success and failure.

Notes:
    - This procedure assumes CustomerBackup represents a complete snapshot
      of QuickBooks customer state.
    - Intended for scheduled or operator-controlled execution, not per-page syncs.
------------------------------------------------------------------------------
*/

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE   PROCEDURE [dbo].[Customer_SyncFromBackup_FullRefresh]
  @DryRun bit = 0,                      -- 1 = preview only
  @EnableSoftInactivate bit = 1,        -- 0 = skip soft-deletes
  @SoftDeleteUpdateType char(1) = 'D'   -- UpdateType for soft-deletes
AS
BEGIN
  SET NOCOUNT ON;
  SET XACT_ABORT ON;

  DECLARE @lock int;

  -- Acquire exclusive lock for this workflow
  EXEC @lock = sys.sp_getapplock
       @Resource    = 'customer_sync_from_backup',
       @LockMode    = 'Exclusive',
       @LockOwner   = 'Session',
       @LockTimeout = 15000;  -- <-- correct param

  IF (@lock < 0)
  BEGIN
    RAISERROR('Could not acquire applock for customer sync. Code: %d',16,1,@lock);
    RETURN;
  END

  BEGIN TRY
    /* ---------- STEP 1: UPSERT from vwCustomerBackup_UpsertWork ---------- */
    DECLARE @mergeSummary TABLE(ActionName nvarchar(10));

    ;WITH src AS (
      SELECT * FROM dbo.vwCustomerBackup_UpsertWork WHERE ActionCode IN ('I','U')
    )
    SELECT * INTO #UpsertPreview FROM src;  -- snapshot for dry run / merge input

    IF @DryRun = 1
    BEGIN
      SELECT 'UPSERT_PREVIEW' AS Kind, * FROM #UpsertPreview;
    END
    ELSE
    BEGIN
      BEGIN TRAN;

        MERGE dbo.Customer AS tgt
        USING #UpsertPreview AS src
          ON tgt.ID = src.ID
        WHEN MATCHED AND src.ActionCode = 'U' THEN
          UPDATE SET
            ParentID        = src.ParentID,
            CustomerName    = src.CustomerName,
            ParentName      = src.ParentName,
            Company         = src.Company,
            FullName        = src.FullName,
            LastUpdated     = SYSUTCDATETIME(),
            UpdateType      = 'U',
            ServerUpdatedAt = SYSUTCDATETIME()
        WHEN NOT MATCHED BY TARGET AND src.ActionCode = 'I' THEN
          INSERT (ID, ParentID, CustomerName, ParentName, Company, FullName,
                  LastUpdated, UpdateType, ServerUpdatedAt)
          VALUES (src.ID, src.ParentID, src.CustomerName, src.ParentName, src.Company, src.FullName,
                  SYSUTCDATETIME(), 'I', SYSUTCDATETIME())
        OUTPUT $action INTO @mergeSummary(ActionName);

        -- Link ParentCustomerID by ParentID -> ID
        UPDATE c
           SET c.ParentCustomerID = p.CustomerID
        FROM dbo.Customer c
        LEFT JOIN dbo.Customer p ON p.ID = c.ParentID
        WHERE (c.ParentID IS NULL AND c.ParentCustomerID IS NOT NULL)
           OR (c.ParentID IS NOT NULL AND ISNULL(c.ParentCustomerID,0) <> ISNULL(p.CustomerID,0));

      COMMIT;
    END

    /* ---------- STEP 2: SOFT INACTIVATE missing (only on full-refresh) ---------- */
    DECLARE @inactPreview TABLE(CustomerID int, ID nvarchar(50), CustomerName nvarchar(255));
    DECLARE @inactCount int = 0;

    INSERT INTO @inactPreview(CustomerID, ID, CustomerName)
    SELECT c.CustomerID, c.ID, c.CustomerName
    FROM dbo.Customer c
    LEFT JOIN dbo.CustomerBackup b ON b.ID = c.ID
    WHERE b.ID IS NULL AND c.IsActive = 1;

    IF @EnableSoftInactivate = 1
    BEGIN
      IF @DryRun = 1
      BEGIN
        SELECT 'SOFT_INACTIVATE_PREVIEW' AS Kind, * FROM @inactPreview;
      END
      ELSE
      BEGIN
        BEGIN TRAN;
          UPDATE c
             SET c.IsActive = 0,
                 c.LastUpdated = SYSUTCDATETIME(),
                 c.UpdateType = @SoftDeleteUpdateType,
                 c.ServerUpdatedAt = SYSUTCDATETIME()
          FROM dbo.Customer c
          JOIN @inactPreview v ON v.CustomerID = c.CustomerID;

          SET @inactCount = @@ROWCOUNT;
        COMMIT;
      END
    END

    /* ---------- STEP 3: Rebuild paths ---------- */
    IF @DryRun = 1
      SELECT 'REBUILD_PATHS_PENDING' AS Note;
    ELSE
      EXEC dbo.Customer_RebuildPaths_All;

    /* ---------- STEP 4: Recompute EffectiveActive ---------- */
    IF @DryRun = 1
      SELECT 'RECOMPUTE_EFFECTIVE_PENDING' AS Note;
    ELSE
      EXEC dbo.Customer_RecomputeEffectiveActive_All;

    /* ---------- Summary ---------- */
    SELECT
      Inserted         = SUM(CASE WHEN ActionName='INSERT' THEN 1 ELSE 0 END),
      Updated          = SUM(CASE WHEN ActionName='UPDATE' THEN 1 ELSE 0 END),
      SoftInactivated  = @inactCount,
      DryRun           = @DryRun
    FROM @mergeSummary;

  END TRY
  BEGIN CATCH
    -- Always release the applock before bubbling the error
    EXEC sys.sp_releaseapplock
         @Resource  = 'customer_sync_from_backup',
         @LockOwner = 'Session';

    DECLARE @msg nvarchar(4000) = ERROR_MESSAGE(),
            @sev int = ERROR_SEVERITY(),
            @st  int = ERROR_STATE();
    RAISERROR(@msg, @sev, @st);
    RETURN;
  END CATCH

  -- Release applock on success
  EXEC sys.sp_releaseapplock
       @Resource  = 'customer_sync_from_backup',
       @LockOwner = 'Session';
END

GO
