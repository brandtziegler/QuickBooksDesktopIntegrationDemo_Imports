# Architecture Diagrams

This file contains lightweight, repo-friendly diagrams using **Mermaid**.
GitHub renders Mermaid diagrams natively in Markdown, so no external tools are required.

---

## 1. High-Level QBWC Sync Flow

```mermaid
sequenceDiagram
    participant QB as QuickBooks Desktop
    participant WC as QB Web Connector
    participant API as QBWC SOAP Service
    participant SS as Session Store
    participant RH as Response Handler
    participant DB as SQL Server

    QB->>WC: qbXML Request
    WC->>API: authenticate / sendRequestXML
    API->>SS: StartSession / GetIterator
    API->>DB: Log Request (Audit / XML)
    API-->>WC: qbXML Response Request
    WC->>QB: qbXML

    QB->>WC: qbXML Response
    WC->>API: receiveResponseXML
    API->>DB: Log Response (Audit / XML)
    API->>RH: Parse qbXML
    RH->>DB: Staging Tables
    DB->>DB: Stored Procedures (Upsert / Recompute)
    API->>SS: Update Iterator / EndSession
```

---

## 2. Data Promotion Pipeline

```mermaid
flowchart LR
    QBXML[qbXML Payload]
    DTO[Parsed DTOs]
    STAGING[Staging Tables]
    VIEWS[Diff Views]
    SP[Stored Procedures]
    CORE[Core Tables]

    QBXML --> DTO
    DTO --> STAGING
    STAGING --> VIEWS
    VIEWS --> SP
    SP --> CORE
```

---

## 3. Customer Hierarchy Maintenance

```mermaid
flowchart TD
    BACKUP[CustomerBackup]
    VIEW[vwCustomerBackup_UpsertWork]
    CUSTOMER[Customer Table]
    PATHS[Rebuild Paths]
    ACTIVE[Recompute EffectiveActive]

    BACKUP --> VIEW
    VIEW --> CUSTOMER
    CUSTOMER --> PATHS
    PATHS --> ACTIVE
```

---

## Notes

- Mermaid diagrams render automatically on GitHub.
- This file can live beside README.md or in /Diagrams.
- For slide decks or PDFs, these can later be exported to PNG/SVG.

