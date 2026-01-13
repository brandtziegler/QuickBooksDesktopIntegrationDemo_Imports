/****** Object:  View [dbo].[vw_InventoryDelta]    Script Date: 2026-01-13 12:40:15 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



CREATE   VIEW [dbo].[vw_InventoryDelta]
AS
/* latest staging row per ListID */
WITH s AS (
  SELECT *,
         ROW_NUMBER() OVER (
           PARTITION BY ListID
           ORDER BY COALESCE(TimeModified, CreatedAtUtc) DESC, CreatedAtUtc DESC
         ) rn
  FROM dbo.InventoryStaging
),
s1 AS (
  SELECT * FROM s WHERE rn = 1
),

/* 1) NEW: in staging, not in backup */
new_rows AS (
  SELECT
    s1.ListID,
    CAST(NULL AS nvarchar(100))               AS Data_MPN,
    s1.ManufacturerPartNum                    AS Staging_MPN,
    CAST(NULL AS nvarchar(255))               AS Data_Desc,
    s1.PurchaseDesc                           AS Staging_Desc,
    CAST(ROUND(s1.PurchaseCost,2) AS decimal(10,2)) AS Staging_Cost,
    CAST(ROUND(s1.SalesPrice,2) AS decimal(10,2))   AS Staging_SalesPrice,
    CAST(NULL AS decimal(10,2))               AS Data_Cost,
    CAST(NULL AS decimal(10,2))               AS Data_SalesPrice,
    CAST(ROUND(s1.QuantityOnHand,0) AS int)   AS Staging_OnHand,
    CAST(NULL AS int)                          AS Data_OnHand,
    s1.TimeModified, s1.CreatedAtUtc,
    1 AS Diff_MPN, 1 AS Diff_Desc, 1 AS Diff_Cost, 1 AS Diff_SalesPrice, 1 AS Diff_OnHand,
    'NEW' AS Status
  FROM s1
  LEFT JOIN dbo.InventoryData b
         ON TRIM(b.QuickBooksInvID) = TRIM(s1.ListID)
  WHERE b.InventoryID IS NULL
),

/* 2) MATCHED: in both -> CHANGED / UNCHANGED */
matched AS (
  SELECT
    s1.ListID,
    b.ManufacturerPartNumber                         AS Data_MPN,
    s1.ManufacturerPartNum                           AS Staging_MPN,
    b.[Description]                                  AS Data_Desc,
    s1.PurchaseDesc                                  AS Staging_Desc,
    b.Cost                                           AS Data_Cost,
    CAST(ROUND(s1.PurchaseCost,2) AS decimal(10,2))  AS Staging_Cost,
    b.SalesPrice                                     AS Data_SalesPrice,
    CAST(ROUND(s1.SalesPrice,2) AS decimal(10,2))    AS Staging_SalesPrice,
    b.OnHand                                         AS Data_OnHand,
    CAST(ROUND(s1.QuantityOnHand,0) AS int)          AS Staging_OnHand,
    s1.TimeModified, s1.CreatedAtUtc,

    /* Diff_MPN now compares against normalized staging MPN (handles NBSP etc.) */
    CASE WHEN ISNULL(b.ManufacturerPartNumber,'') <>
              ISNULL(LTRIM(RTRIM(REPLACE(s1.ManufacturerPartNum, CHAR(160), ' '))), '')
         THEN 1 ELSE 0 END AS Diff_MPN,

    /* Diff_Desc normalized to varchar(255) to match storage */
    CASE WHEN ISNULL(b.[Description],'') <>
              ISNULL(
                CAST(LEFT(CONCAT(
                  COALESCE(TRIM(s1.ManufacturerPartNum), ''),
                  CASE WHEN NULLIF(TRIM(s1.ManufacturerPartNum),'') IS NOT NULL
                        AND NULLIF(TRIM(s1.PurchaseDesc),'') IS NOT NULL THEN '-' ELSE '' END,
                  COALESCE(TRIM(s1.PurchaseDesc), '')
                ),255) AS varchar(255))
              ,'') THEN 1 ELSE 0 END AS Diff_Desc,

    CASE WHEN ROUND(ISNULL(b.Cost,0),2)       <> ROUND(ISNULL(s1.PurchaseCost,0),2) THEN 1 ELSE 0 END AS Diff_Cost,
    CASE WHEN ROUND(ISNULL(b.SalesPrice,0),2) <> ROUND(ISNULL(s1.SalesPrice,0),2)   THEN 1 ELSE 0 END AS Diff_SalesPrice,
    CASE WHEN ISNULL(b.OnHand,0)              <> ISNULL(CAST(ROUND(s1.QuantityOnHand,0) AS int),0) THEN 1 ELSE 0 END AS Diff_OnHand,

    CASE WHEN    ISNULL(b.ManufacturerPartNumber,'') <>
                    ISNULL(LTRIM(RTRIM(REPLACE(s1.ManufacturerPartNum, CHAR(160), ' '))), '')
              OR ROUND(ISNULL(b.Cost,0),2)           <> ROUND(ISNULL(s1.PurchaseCost,0),2)
              OR ROUND(ISNULL(b.SalesPrice,0),2)     <> ROUND(ISNULL(s1.SalesPrice,0),2)
              OR ISNULL(b.OnHand,0)                  <> ISNULL(CAST(ROUND(s1.QuantityOnHand,0) AS int),0)
              OR ISNULL(b.[Description],'')          <> ISNULL(
                    CAST(LEFT(CONCAT(
                      COALESCE(TRIM(s1.ManufacturerPartNum), ''),
                      CASE WHEN NULLIF(TRIM(s1.ManufacturerPartNum),'') IS NOT NULL
                            AND NULLIF(TRIM(s1.PurchaseDesc),'') IS NOT NULL THEN '-' ELSE '' END,
                      COALESCE(TRIM(s1.PurchaseDesc), '')
                    ),255) AS varchar(255))
                 ,'')
         THEN 'CHANGED' ELSE 'UNCHANGED' END AS Status
  FROM s1
  JOIN dbo.InventoryData b
    ON TRIM(b.QuickBooksInvID) = TRIM(s1.ListID)
),

/* 3) DELETED: in backup, not in staging — EXCEPT the special item */
deleted_rows AS (
  SELECT
    b.QuickBooksInvID                               AS ListID,
    b.ManufacturerPartNumber                        AS Data_MPN,
    CAST(NULL AS nvarchar(100))                     AS Staging_MPN,
    b.[Description]                                 AS Data_Desc,
    CAST(NULL AS nvarchar(4000))                    AS Staging_Desc,
    b.Cost                                          AS Data_Cost,
    CAST(NULL AS decimal(10,2))                     AS Staging_Cost,
    b.SalesPrice                                    AS Data_SalesPrice,
    CAST(NULL AS decimal(10,2))                     AS Staging_SalesPrice,
    b.OnHand                                        AS Data_OnHand,
    CAST(NULL AS int)                               AS Staging_OnHand,
    CAST(NULL AS datetime2(3))                      AS TimeModified,
    CAST(NULL AS datetime2(7))                      AS CreatedAtUtc,
    1 AS Diff_MPN, 1 AS Diff_Desc, 1 AS Diff_Cost, 1 AS Diff_SalesPrice, 1 AS Diff_OnHand,
    'DELETED' AS Status
  FROM dbo.InventoryData b
  LEFT JOIN s1 ON TRIM(b.QuickBooksInvID) = TRIM(s1.ListID)
  WHERE s1.ListID IS NULL
    AND ISNULL(b.ManufacturerPartNumber,'') <> '__TRAVEL_RECEIPT__'
)

SELECT * FROM new_rows
UNION ALL
SELECT * FROM matched
UNION ALL
SELECT * FROM deleted_rows;

GO



