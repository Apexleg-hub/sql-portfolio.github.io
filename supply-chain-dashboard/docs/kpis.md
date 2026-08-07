# Supply Chain KPIs

Every KPI below is calculated in this project (see `sql/06_eda_queries.sql`, `sql/08_business_questions.sql`, and the views in `sql/09_views.sql`).

| KPI | Formula | Where it is calculated |
|---|---|---|
| Inventory Turnover Ratio | COGS / Average Inventory Value | EDA query 3 |
| Fill Rate | Quantity Shipped / Quantity Ordered | EDA query 6, `sales.fn_OrderFulfillmentRate` |
| Perfect Order Rate | Orders that are on-time AND complete AND damage-free / Total Orders | Business question 56 |
| Order Cycle Time | AVG(DATEDIFF(day, OrderDate, ShippedDate)) | Business question 37 |
| Supplier Lead Time | AVG(DATEDIFF(day, OrderDate, ReceivedDate)) | `proc.fn_SupplierLeadTime`, EDA query 11 |
| Delivery Lead Time | AVG(DATEDIFF(day, ShipDate, ActualArrival)) | EDA query 27 (by service level) |
| On-Time Delivery % | Shipments delivered on or before ExpectedArrival / Total delivered shipments | EDA query 7 |
| Inventory Days on Hand | QuantityOnHand / Average Daily Demand | EDA query 7 |
| Warehouse Utilization % | Units Stored / CapacityUnits | EDA query 5, `inv.fn_WarehouseCapacityUtilization` |
| Transportation Cost per Shipment | Total Freight Cost / Shipment Count | EDA query 9 |
| Freight Cost per Unit | Total Freight Cost / Total Units Shipped | Business question 25 |
| Procurement Cost | SUM(QuantityOrdered * UnitCost) | EDA query 2 |
| Return Rate | Quantity Returned / Quantity Shipped | EDA query 15, Business question 32 |
| Supplier Defect / Late Rate | Late deliveries / Total deliveries | Business question 12 |
| Customer Order Fulfillment % | Quantity Shipped / Quantity Ordered, by segment | Business question 35 |

## Notes on interpretation

Inventory Turnover and Days on Hand should be read together: a low turnover ratio combined with a high days-on-hand figure for a specific category usually points to overbuying rather than weak sales, so cross-check against the demand trend before cutting a purchase order.

Perfect Order Rate is the single most useful executive-level number in this project because it rolls three separate failure modes (late, incomplete, damaged) into one metric, but it should never replace the underlying components when diagnosing a problem.
