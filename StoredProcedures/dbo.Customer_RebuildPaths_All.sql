/*
------------------------------------------------------------------------------
Procedure: dbo.Customer_RebuildPaths_All

Purpose:
    Rebuilds hierarchical path metadata for all customers based on
    ParentCustomerID relationships. This procedure computes materialized
    hierarchy paths, depth, and root identifiers for the entire customer tree.

Context:
    - Intended to be executed after bulk customer imports, parent resolution,
      or structural changes to the customer hierarchy
    - Typically invoked as part of a full customer sync workflow
      (e.g., Customer_SyncFromBackup_FullRefresh)

Computed Fields:
    - PathIds           : Slash-delimited numeric ancestry path (e.g. /1/4/9)
    - MaterializedPath  : Human-readable hierarchy path (e.g. Root>Child>Leaf)
    - Depth             : Zero-based depth within the hierarchy
    - RootId            : Top-most ancestor CustomerID

Algorithm:
    - Identify root customers (no parent or missing parent)
    - Traverse the hierarchy recursively using a CTE
    - Prevent cycles using a visited-node guard
    - Persist computed paths to a temporary table
    - Update all affected customer records in a single set-based operation

Behavior:
    - Uses MAXRECURSION 32767 to support deep hierarchies
    - Overwrites existing path metadata deterministically
    - Does not insert or delete customer records

Notes:
    - Safe to re-run; results are deterministic
    - Assumes ParentCustomerID relationships have already been normalized
    - Designed for correctness and observability, not incremental updates
------------------------------------------------------------------------------
*/

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE PROCEDURE [dbo].[Customer_RebuildPaths_All]
AS
BEGIN
  SET NOCOUNT ON;

  IF OBJECT_ID('tempdb..#paths') IS NOT NULL DROP TABLE #paths;

  ;WITH roots AS (
      SELECT c.CustomerID, c.ParentCustomerID, c.CustomerName
      FROM dbo.Customer c
      LEFT JOIN dbo.Customer p ON p.CustomerID = c.ParentCustomerID
      WHERE c.CustomerID IS NOT NULL
        AND (c.ParentCustomerID IS NULL OR p.CustomerID IS NULL)
  ),
  tree AS (
      SELECT
          r.CustomerID,
          r.ParentCustomerID,
          r.CustomerName,
          CAST('/' + CAST(r.CustomerID AS NVARCHAR(32)) AS NVARCHAR(512))     AS PathIds,
          CAST(r.CustomerName AS NVARCHAR(1024))                               AS MaterializedPath,
          0                                                                    AS Depth,
          r.CustomerID                                                         AS RootId,
          CAST('/' + CAST(r.CustomerID AS NVARCHAR(32)) + '/' AS NVARCHAR(MAX)) AS visit
      FROM roots r

      UNION ALL

      SELECT
          c.CustomerID,
          c.ParentCustomerID,
          c.CustomerName,
          CAST(t.PathIds + '/' + CAST(c.CustomerID AS NVARCHAR(32)) AS NVARCHAR(512)),
          CAST(t.MaterializedPath + N'>' + c.CustomerName AS NVARCHAR(1024)),
          t.Depth + 1,
          t.RootId,
          CAST(t.visit + CAST(c.CustomerID AS NVARCHAR(32)) + '/' AS NVARCHAR(MAX))
      FROM dbo.Customer c
      JOIN tree t ON c.ParentCustomerID = t.CustomerID
      WHERE CHARINDEX('/' + CAST(c.CustomerID AS NVARCHAR(32)) + '/', t.visit) = 0
  )
  SELECT CustomerID, PathIds, MaterializedPath, Depth, RootId
  INTO #paths
  FROM tree
  OPTION (MAXRECURSION 32767);

  UPDATE c
     SET c.PathIds          = p.PathIds,
         c.MaterializedPath = p.MaterializedPath,
         c.Depth            = p.Depth,
         c.RootId           = p.RootId
  FROM dbo.Customer c
  JOIN #paths p ON p.CustomerID = c.CustomerID;
END

GO


