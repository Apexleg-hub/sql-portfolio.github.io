# Retail Sales Analytics — Project Overview

## Executive Summary
Retail Sales Analytics is an end-to-end SQL Server (T-SQL) portfolio project built to mirror the real work of a Data Analyst inside a nationwide, multi-channel retail company. It covers database design, data generation, data cleaning, exploratory analysis, 50 business questions, and production-style database objects (views, stored procedures, functions, triggers), plus performance tuning.

## Business Objectives
- Understand sales performance across stores, regions, and channels (physical vs. online).
- Identify top and underperforming products, categories, and brands.
- Understand customer behavior: spend, retention, churn risk, and lifetime value.
- Monitor inventory health and flag reorder risk.
- Evaluate employee and promotion effectiveness.
- Provide leadership with actionable, data-backed recommendations.

## Project Architecture
```
Raw synthetic data generation (set-based T-SQL)
        │
        ▼
Normalized OLTP schema (3NF) — 13 core tables
        │
        ▼
Data cleaning & validation layer
        │
        ▼
Analytics layer: EDA + beginner/intermediate/advanced queries
        │
        ▼
Business layer: 50 business questions, views, stored procedures,
functions, triggers
        │
        ▼
Performance layer: indexing & query optimization
```

## Dataset Overview
| Entity      | Approx. Volume |
|-------------|-----------------|
| Customers   | 1,000 |
| Products    | 500 |
| Stores      | 25 (physical + online) |
| Employees   | 120 |
| Sales (orders) | ~12,000 |
| Sales line items | ~24,000–30,000 |
| Time span   | 3 years of transactions |

All data is synthetically generated with set-based T-SQL (no external files needed) so the project can be rebuilt from scratch by running the scripts in order.

## Assumptions
- Currency is USD; all monetary columns use `DECIMAL`.
- "Revenue" = `Quantity * UnitPriceAtSale * (1 - DiscountPercent/100)`.
- "Profit" = Revenue minus `Quantity * UnitCost`.
- Cancelled orders are excluded from revenue and payment totals; returned orders are included unless a query says otherwise, to make return-rate analysis possible.
- Data is illustrative/synthetic, not real customer or transaction data.

## Business Value
This project demonstrates the full analytics lifecycle a retail Data Analyst is expected to own: schema design, data quality, reporting, ad-hoc business analysis, and reusable database objects that other teams (BI, engineering) can build on top of — all while following T-SQL performance best practices.
