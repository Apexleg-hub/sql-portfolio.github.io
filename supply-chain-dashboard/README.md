# Supply Chain Performance Dashboard

A full, GitHub-ready SQL Server (T-SQL) portfolio project simulating an enterprise supply chain analytics platform for a global manufacturing and distribution company. Built to demonstrate database design, data engineering, and business intelligence skills at a level suitable for a data analyst or BI developer portfolio.

## Project Overview

Supply Chain Performance Dashboard models the operations of a company that manages suppliers, warehouses, distribution centers, transportation providers, and customers, and answers the questions leadership actually asks: where is inventory tied up, which suppliers and carriers are underperforming, and where should the next dollar of investment go.

## Business Problem

Supply chain data at most mid-size and large companies is scattered across procurement, warehouse, logistics, and sales systems, which makes it hard to see the full order-to-delivery picture in one place. This project consolidates that data into a single, normalized SQL Server database and builds the reporting layer (views, procedures, functions) that a BI tool or dashboard would sit on top of.

## Business Objectives

- Monitor inventory health across a multi-warehouse network
- Evaluate supplier reliability and cost performance
- Track shipment and carrier performance against service-level targets
- Measure customer order fulfillment and profitability by segment
- Surface the executive-level insights and recommendations that turn raw data into decisions

## Architecture and Data Flow

```
Suppliers --> Purchase Orders --> Warehouses (Inventory) --> Shipments (via Carriers)
                                        |                          |
                                        v                          v
                              Inventory Transactions      Distribution Centers
                                                                    |
                                                                    v
                                                          Customer Orders --> Returns
```

Reference data (Countries, Regions, Employees) supports every domain. All objects are grouped into SQL Server schemas by business domain: `ref`, `proc` (procurement), `inv` (inventory), `logi` (logistics), `sales`, and `audit`.

## Entity Relationship Diagram

See `diagrams/er_diagram.mmd` for the full Mermaid source. Rendered version:

```mermaid
erDiagram
    COUNTRIES ||--o{ REGIONS : has
    REGIONS ||--o{ WAREHOUSES : contains
    SUPPLIERS ||--o{ PURCHASEORDERS : receives
    WAREHOUSES ||--o{ PURCHASEORDERS : delivered_to
    PURCHASEORDERS ||--o{ PURCHASEORDERDETAILS : contains
    PRODUCTS ||--o{ PURCHASEORDERDETAILS : ordered_as
    WAREHOUSES ||--o{ INVENTORY : stores
    PRODUCTS ||--o{ INVENTORY : stocked_as
    WAREHOUSES ||--o{ TRANSPORTATIONROUTES : origin
    DISTRIBUTIONCENTERS ||--o{ TRANSPORTATIONROUTES : destination
    TRANSPORTATIONROUTES ||--o{ SHIPMENTS : used_by
    CUSTOMERS ||--o{ CUSTOMERORDERS : places
    CUSTOMERORDERS ||--o{ CUSTOMERORDERDETAILS : contains
    CUSTOMERORDERDETAILS ||--o{ RETURNS : may_generate
```

## Technologies Used

Microsoft SQL Server 2019+ (T-SQL), SQL Server Management Studio or Azure Data Studio, Mermaid for the ER diagram.

## Database Design

21 tables in third normal form (3NF), organized into 6 schemas:

- `ref`: Countries, Regions, Employees
- `proc`: Suppliers, SupplierContacts, PurchaseOrders, PurchaseOrderDetails
- `inv`: ProductCategories, Products, Warehouses, DistributionCenters, Inventory, InventoryTransactions
- `logi`: Carriers, TransportationRoutes, Shipments, ShipmentDetails
- `sales`: Customers, CustomerOrders, CustomerOrderDetails, Returns
- `audit`: PurchaseOrderAudit, ShipmentAudit, DeletedTransactionLog

Every table uses identity primary keys, foreign key constraints, check constraints for business rules (non-negative costs, valid status enums, date ordering), and sensible defaults.

## Setup Instructions

1. Open the `sql/` folder in order; each script is numbered and self-contained.
2. Run `01_create_database.sql` to create the database and schemas.
3. Run `02_create_tables.sql` to create all 21 tables with constraints.
4. Run `03_indexes_and_relationships.sql` to add supporting indexes.
5. Run `04_sample_data_generation.sql` to populate the database. This script uses set-based generation and a `@Scale` variable at the top; leave it at `1.0` for full target volumes or lower it (e.g. `0.1`) for a fast local sample.
6. Run scripts `05` through `13` in order to build out data cleaning, EDA, SQL concept demos, business questions, views, stored procedures, functions, triggers, and performance tuning examples.

Estimated run time for the full `@Scale = 1.0` data load is several minutes depending on hardware, since it generates roughly 100,000 customer orders and 250,000+ order detail lines.

## Key SQL Concepts Demonstrated

Beginner: SELECT, WHERE, ORDER BY, GROUP BY, HAVING, TOP, LIKE, BETWEEN, IN, aggregate functions.

Intermediate: all join types, UNION/UNION ALL, CASE, COALESCE, NULLIF, string/date/conversion functions.

Advanced: CTEs, recursive CTEs, window functions (ROW_NUMBER, RANK, DENSE_RANK, NTILE, LEAD, LAG, FIRST_VALUE, LAST_VALUE), running totals, moving averages, correlated subqueries, EXISTS/NOT EXISTS, CROSS/OUTER APPLY, PIVOT/UNPIVOT, MERGE, and dynamic SQL.

See `sql/07_sql_concepts_demo.sql` for all of the above in one place.

## KPIs Analyzed

Inventory turnover ratio, fill rate, perfect order rate, order cycle time, supplier and delivery lead time, on-time delivery percentage, inventory days on hand, warehouse utilization, transportation and freight cost, procurement cost, return rate, supplier defect/late rate, and customer order fulfillment percentage. Full detail in `docs/kpis.md`.

## Business Insights

60+ business questions are answered in `sql/08_business_questions.sql`, grouped into inventory, suppliers, logistics, customer orders, procurement, and executive insights. A text-only version for quick reference lives in `docs/business_questions.md`.

## Recommendations

Strategic, data-backed recommendations for cost reduction, supplier management, warehouse optimization, delivery performance, and resilience are in `docs/recommendations.md`.

## Repository Structure

```
supply-chain-dashboard/
├── README.md
├── LICENSE
├── diagrams/
│   └── er_diagram.mmd
├── docs/
│   ├── business_questions.md
│   ├── kpis.md
│   ├── recommendations.md
│   └── resume_bullets.md
├── screenshots/
└── sql/
    ├── 01_create_database.sql
    ├── 02_create_tables.sql
    ├── 03_indexes_and_relationships.sql
    ├── 04_sample_data_generation.sql
    ├── 05_data_cleaning.sql
    ├── 06_eda_queries.sql
    ├── 07_sql_concepts_demo.sql
    ├── 08_business_questions.sql
    ├── 09_views.sql
    ├── 10_stored_procedures.sql
    ├── 11_functions.sql
    ├── 12_triggers.sql
    └── 13_performance_optimization.sql
```

## Skills Showcased

Microsoft SQL Server (T-SQL), database design, data modeling, data cleaning, supply chain analytics, inventory management, procurement analytics, logistics analytics, performance tuning, query optimization, window functions, stored procedures, triggers, views, business intelligence, KPI reporting, analytical thinking, and executive reporting.

## Future Enhancements

- Connect Power BI or Tableau to the views in `sql/09_views.sql` for a live dashboard layer
- Add a Python or SSIS ETL pipeline to simulate ongoing data loads instead of a one-time generation script
- Extend the schema with a Forecasting module (demand planning, safety stock calculations)
- Add role-based security (SQL Server logins/roles) to demonstrate access control design
- Containerize the database with a SQL Server Docker image and a restore script for one-command setup

## Resume Content

ATS-friendly bullet points describing this project are in `docs/resume_bullets.md`.

## License

MIT License. See `LICENSE` for details.
