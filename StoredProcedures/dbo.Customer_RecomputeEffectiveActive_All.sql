/*
------------------------------------------------------------------------------
Procedure: dbo.Customer_RecomputeEffectiveActive_All

Purpose:
    Recomputes the EffectiveActive flag for all customers based on hierarchical
    activity rules. A customer is considered effectively active only if both
    the customer itself and all ancestors in its hierarchy are active.

Rule:
    EffectiveActive = IsActive
                      AND (Parent.EffectiveActive, or TRUE if no parent exists)

Algorithm:
    - Identify root customers (no parent or missing parent)
    - Recursively traverse the customer hierarchy using a CTE
    - Propagate EffectiveActive state from parent to child
    - Persist results to a temporary table
    - Update only rows whose EffectiveActive value has changed

Behavior:
    - Uses a recursive CTE with MAXRECURSION 32767 to safely traverse deep trees
    - Avoids unnecessary rowversion updates by updating only changed rows
    - Does not insert or delete data; updates only EffectiveActive

Notes:
    - Intended to be executed after hierarchy changes or bulk imports
    - Safe to re-run; results are deterministic
    - Assumes parent-child relationships are already normalized
------------------------------------------------------------------------------
*/

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


/* Recompute EffectiveActive for ALL customers
   Rule: EffectiveActive = IsActive AND (parent.EffectiveActive or 1 if no parent) */
CREATE   PROCEDURE [dbo].[Customer_RecomputeEffectiveActive_All]
AS
BEGIN
  SET NOCOUNT ON;

  IF OBJECT_ID('tempdb..#eff') IS NOT NULL DROP TABLE #eff;

  ;WITH roots AS (
      SELECT c.ID, c.ParentID, c.CustomerID, c.IsActive
      FROM dbo.Customer c
      LEFT JOIN dbo.Customer p ON p.ID = LTRIM(RTRIM(c.ParentID))
      WHERE (NULLIF(LTRIM(RTRIM(c.ParentID)), '') IS NULL OR p.ID IS NULL)   -- true roots or parent missing
  ),
  tree AS (
      -- seed roots: effective = own IsActive
      SELECT
          r.ID,
          r.ParentID,
          r.CustomerID,
          CAST(CASE WHEN r.IsActive = 1 THEN 1 ELSE 0 END AS BIT) AS EffectiveActive
      FROM roots r

      UNION ALL

      -- propagate to children
      SELECT
          c.ID,
          c.ParentID,
          c.CustomerID,
          CAST(CASE WHEN t.EffectiveActive = 1 AND c.IsActive = 1 THEN 1 ELSE 0 END AS BIT) AS EffectiveActive
      FROM dbo.Customer c
      JOIN tree t ON LTRIM(RTRIM(c.ParentID)) = t.ID
  )
  SELECT ID, CustomerID, EffectiveActive
  INTO #eff
  FROM tree
  OPTION (MAXRECURSION 32767);

  -- Update only rows that actually changed (so rowversion bumps only when needed)
  UPDATE c
    SET c.EffectiveActive = e.EffectiveActive
  FROM dbo.Customer c
  JOIN #eff e ON e.ID = c.ID
  WHERE ISNULL(c.EffectiveActive, 0) <> e.EffectiveActive;
END

GO

