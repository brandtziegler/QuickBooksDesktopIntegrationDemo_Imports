/*
------------------------------------------------------------------------------
View: dbo.vwCustomerBackup_UpsertWork

Purpose:
    Determines which customer records from CustomerBackup require insertion
    or update in the core Customer table during a full customer sync.
    This view acts as the authoritative “diff engine” for customer upserts.

Context:
    - Used by dbo.Customer_SyncFromBackup_FullRefresh
    - Compares the current backup snapshot (CustomerBackup) against the
      existing Customer table
    - Emits only actionable rows (Insert or Update), never no-ops

Output Semantics:
    ActionCode:
        'I' = Insert (customer exists in backup but not in core)
        'U' = Update (customer exists in both but has material differences)

    DiffColumns:
        Comma-delimited list of columns that differ between backup and core.
        Intended for diagnostics and audit visibility.

    DiffCount:
        Count of materially different columns driving the update decision.

Comparison Rules:
    - NULL-safe comparisons using ISNULL
    - Only business-relevant identity and naming fields are compared
    - Rows with no detected differences are excluded from the result set

Behavior:
    - Purely deterministic and side-effect free
    - Safe to query repeatedly
    - Designed to keep MERGE logic simple and auditable

Notes:
    - This view intentionally excludes soft-deletes and hierarchy logic;
      those concerns are handled downstream
    - Any change to comparison rules should be treated as a data-contract
      change and reviewed carefully
------------------------------------------------------------------------------
*/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE   VIEW [dbo].[vwCustomerBackup_UpsertWork]
AS
WITH Cmp AS (
  SELECT
    b.ID, b.ParentID, b.CustomerName, b.ParentName, b.Company, b.FullName,
    d.CustomerID AS CoreId,
    d.ParentID   AS d_ParentID, d.CustomerName AS d_CustomerName,
    d.ParentName AS d_ParentName, d.Company    AS d_Company,
    d.FullName   AS d_FullName
  FROM dbo.CustomerBackup b
  LEFT JOIN dbo.Customer d ON d.ID = b.ID
),
Labeled AS (
  SELECT
    ID, ParentID, CustomerName, ParentName, Company, FullName, CoreId,
    ActionCode =
      CASE
        WHEN CoreId IS NULL THEN 'I'
        WHEN ISNULL(ParentID,'')    <> ISNULL(d_ParentID,'')
          OR ISNULL(CustomerName,'')<> ISNULL(d_CustomerName,'')
          OR ISNULL(ParentName,'')  <> ISNULL(d_ParentName,'')
          OR ISNULL(Company,'')     <> ISNULL(d_Company,'')
          OR ISNULL(FullName,'')    <> ISNULL(d_FullName,'')
        THEN 'U'
      END,
    DiffColumns = LTRIM(STUFF(
        (CASE WHEN ISNULL(ParentID,'')    <> ISNULL(d_ParentID,'')     THEN ',ParentID'     ELSE '' END) +
        (CASE WHEN ISNULL(CustomerName,'')<> ISNULL(d_CustomerName,'')  THEN ',CustomerName' ELSE '' END) +
        (CASE WHEN ISNULL(ParentName,'')  <> ISNULL(d_ParentName,'')    THEN ',ParentName'   ELSE '' END) +
        (CASE WHEN ISNULL(Company,'')     <> ISNULL(d_Company,'')       THEN ',Company'      ELSE '' END) +
        (CASE WHEN ISNULL(FullName,'')    <> ISNULL(d_FullName,'')      THEN ',FullName'     ELSE '' END)
      ,1,1,'')),
    DiffCount =
        (CASE WHEN ISNULL(ParentID,'')    <> ISNULL(d_ParentID,'')    THEN 1 ELSE 0 END) +
        (CASE WHEN ISNULL(CustomerName,'')<> ISNULL(d_CustomerName,'') THEN 1 ELSE 0 END) +
        (CASE WHEN ISNULL(ParentName,'')  <> ISNULL(d_ParentName,'')  THEN 1 ELSE 0 END) +
        (CASE WHEN ISNULL(Company,'')     <> ISNULL(d_Company,'')     THEN 1 ELSE 0 END) +
        (CASE WHEN ISNULL(FullName,'')    <> ISNULL(d_FullName,'')    THEN 1 ELSE 0 END)
  FROM Cmp
)
SELECT
  ID, ParentID, CustomerName, ParentName, Company, FullName,
  ActionCode, DiffColumns, DiffCount
FROM Labeled
WHERE ActionCode IN ('I','U');   -- only actionable rows

GO
