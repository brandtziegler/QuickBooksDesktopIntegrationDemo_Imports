# QuickBooks Integration Demo (QBWC)

> **Where this comes from:** extracted from **TaskFuel**, a work-order and invoicing platform for truck repair shops that I designed and built (ASP.NET Core, SQL Server, Azure, React Native). The full codebase is private; this repo shows the architecture.

This repository is a clean, end-to-end demonstration of a QuickBooks Desktop (QBWC) integration, focused on real-world architecture rather than toy examples.

It implements:
- QB Web Connector SOAP endpoints
- Robust session tracking
- XML payload auditing
- Staging → promote data pipelines
- Hierarchical customer sync
- Inventory and item catalog imports
- Clear separation of concerns across services, DTOs, SQL objects, and interfaces

This is not a full production system, but it is production-grade in structure, flow, and intent.

---

## High-Level Architecture

QuickBooks (Desktop)  
→ qbXML over SOAP  
→ QBWC SOAP Service  
→ Session Store + Audit Logging  
→ Response Parsing → DTOs  
→ Staging Tables  
→ Stored Procedures (Upsert / Recompute)  
→ Core Tables

Design goals:
- Deterministic, auditable sync runs
- Idempotent database operations
- Safe retries (QBWC iterator support)
- Explicit boundaries between parsing, transport, persistence, and promotion

---

## Folder Structure

/Services  
/Interfaces  
/DTOs  
/StoredProcedures  
/Views  
/Tables  
/Diagrams (optional)

---

## Services

| Service | Responsibility |
|------|---------------|
| QbwcSoapService | Implements QBWC SOAP surface |
| QbwcSessionStore | Tracks run lifecycle, tickets, iterators |
| QbwcResponseHandler | Parses qbXML into DTOs |
| AuditLogger | Session + message logging |
| QbXmlLogger | Stores full XML payloads |
| CustomerImportService | Customer/job imports |
| InventoryImportService | Inventory staging + promotion |
| QBItemCatalogImportService | Service item imports |
| QBItemOtherImportService | Non-inventory / tax items |

---

## Interfaces

All services expose explicit interfaces:
- IQBWebConnectorSvc
- IQBWCSessionStore
- IQBWCResponseHandler
- IAuditLogger
- ICustomerImportService
- IInventoryImportService
- IQBItemCatalogImportService
- IQBItemOtherImportService
- IQbXmlLogger

---

## DTOs

| DTO | Purpose |
|---|---|
| ReceiveParseResult | Parsed response + iterator info |
| InventoryItemDto | Inventory items |
| CatalogItemDto | Service / non-inventory items |
| CustomerData | Customer/job hierarchy |
| InventoryBackupSyncResult | Sync result summary |

---

## Tables

| Table | Purpose |
|---|---|
| Customer | Canonical customer/job data |
| CustomerBackup | Raw QB snapshot |
| InventoryData | Canonical inventory |
| InventoryStaging | Inventory staging |
| QBItemCatalog_Staging | Service item staging |
| QBItemOther_Staging | Non-inventory item staging |
| QbwcSession | Sync run tracking |
| QbwcMessage | Session messages |
| QbXmlLog | Full XML audit log |

---

## Views

| View | Purpose |
|---|---|
| vwCustomerBackup_UpsertWork | Determines INSERT/UPDATE deltas |
| vw_InventoryDelta | Inventory NEW/CHANGED/DELETED logic |

---

## Stored Procedures

### Session / Audit
- Qbwc_StartSession
- Qbwc_LogMessage
- Qbwc_EndSession

### Customer Pipeline
- Customer_SyncFromBackup_FullRefresh
- Customer_RebuildPaths_All
- Customer_RecomputeEffectiveActive_All

### Inventory Pipeline
- Inventory_Upsert_FromStagingWork

All procedures are transactional, idempotent, and retry-safe.

---

## Design Highlights

- Application locks prevent concurrent destructive syncs
- Dry-run support for customer syncs
- Materialized paths for hierarchy traversal
- Full XML payload hashing for forensic debugging
- Centralized SQL diff logic via views

---

## Purpose of This Repo

This project demonstrates:
- Real QuickBooks Desktop integration patterns
- Hybrid C# + SQL orchestration
- Defensive engineering practices
- Clean architectural separation

It is designed to be explainable, reviewable, and extensible.

---

Status: Repo-ready, interview-ready, and intentionally scoped.
