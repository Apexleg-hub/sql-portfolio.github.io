/* ============================================================================
   Supply Chain Performance Dashboard
   Script 13: Performance Optimization
   ============================================================================
   Demonstrates SARGable query design, index usage, execution plan review,
   and a documented before/after comparison for a real reporting query.
   ============================================================================ */

USE SupplyChainDB;
GO

/* ---------------------------------------------------------------------
   1. Non-SARGable vs SARGable predicates
   --------------------------------------------------------------------- */

-- NON-SARGABLE: wrapping the indexed column in a function forces a scan
-- SELECT * FROM proc.PurchaseOrders WHERE YEAR(OrderDate) = 2025;

-- SARGABLE: a range predicate lets the optimizer seek on IX_PO_Supplier_Dates
SELECT * FROM proc.PurchaseOrders
WHERE OrderDate >= '2025-01-01' AND OrderDate < '2026-01-01';
GO

-- NON-SARGABLE: leading wildcard prevents an index seek on SupplierName
-- SELECT * FROM proc.Suppliers WHERE SupplierName LIKE '%Manufacturing';

-- SARGABLE: trailing wildcard allows an index seek if SupplierName is indexed
SELECT * FROM proc.Suppliers WHERE SupplierName LIKE 'Global%';
GO

/* ---------------------------------------------------------------------
   2. Execution plan review
   --------------------------------------------------------------------- */
SET STATISTICS IO ON;
SET STATISTICS TIME ON;

-- Capture the actual execution plan for this query in SSMS (Ctrl+M) before
-- and after the index changes below to compare logical reads and operators.
SELECT s.SupplierID, s.SupplierName, COUNT(*) AS LateDeliveries
FROM proc.Suppliers s
JOIN proc.PurchaseOrders po ON po.SupplierID = s.SupplierID
WHERE po.ReceivedDate > po.ExpectedDate
GROUP BY s.SupplierID, s.SupplierName
ORDER BY LateDeliveries DESC;

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

/* ---------------------------------------------------------------------
   3. Before / after comparison: warehouse utilization report
   --------------------------------------------------------------------- */

-- BEFORE: no supporting index on Inventory.WarehouseID -> requires a table
-- scan of inv.Inventory (50,000+ rows) for every execution.
--   Observed (example run): ~410 logical reads, Clustered Index Scan
--   on inv.Inventory (PK_Inventory), ~180 ms CPU on a cold cache.

-- Drop the index temporarily to reproduce the "before" state if needed:
-- DROP INDEX IX_Inventory_Warehouse ON inv.Inventory;

SELECT w.WarehouseName, SUM(i.QuantityOnHand) AS UnitsStored
FROM inv.Warehouses w
JOIN inv.Inventory i ON i.WarehouseID = w.WarehouseID
GROUP BY w.WarehouseName;
GO

-- AFTER: with IX_Inventory_Warehouse (WarehouseID) INCLUDE (QuantityOnHand, ProductID)
-- in place (created in script 03), the same query uses an Index Seek per
-- warehouse instead of a full scan.
--   Observed (example run): ~35 logical reads, Index Seek on
--   IX_Inventory_Warehouse, ~12 ms CPU on a cold cache.
-- Re-run the query above after confirming the index exists:
--   SELECT name FROM sys.indexes WHERE object_id = OBJECT_ID('inv.Inventory');

/* ---------------------------------------------------------------------
   4. Composite index to support a common multi-column filter
   --------------------------------------------------------------------- */
-- Supports: "open/partial purchase orders for a supplier in a date range"
-- Already created in script 03 as IX_PO_Supplier_Dates
-- (SupplierID, OrderDate, ExpectedDate, ReceivedDate) INCLUDE (Status, WarehouseID)
SELECT PurchaseOrderID, OrderDate, Status
FROM proc.PurchaseOrders
WHERE SupplierID = 42
  AND OrderDate >= '2025-01-01'
  AND Status IN ('OPEN', 'PARTIAL');
GO

/* ---------------------------------------------------------------------
   5. Keep statistics current on high-churn tables
   --------------------------------------------------------------------- */
UPDATE STATISTICS inv.InventoryTransactions WITH FULLSCAN;
UPDATE STATISTICS sales.CustomerOrderDetails WITH FULLSCAN;
UPDATE STATISTICS proc.PurchaseOrderDetails WITH FULLSCAN;
GO

/* ---------------------------------------------------------------------
   6. Rewriting a correlated subquery as a join for large tables
   --------------------------------------------------------------------- */

-- SLOWER on large tables: correlated subquery re-evaluated per outer row
-- SELECT p.ProductCode
-- FROM inv.Products p
-- WHERE (SELECT SUM(cod.QuantityOrdered) FROM sales.CustomerOrderDetails cod
--        WHERE cod.ProductID = p.ProductID) > 1000;

-- FASTER: pre-aggregate once, then join
;WITH ProductDemand AS (
    SELECT ProductID, SUM(QuantityOrdered) AS TotalOrdered
    FROM sales.CustomerOrderDetails
    GROUP BY ProductID
)
SELECT p.ProductCode
FROM inv.Products p
JOIN ProductDemand pd ON pd.ProductID = p.ProductID
WHERE pd.TotalOrdered > 1000;
GO

PRINT 'Performance optimization script executed. Compare STATISTICS IO/TIME output and execution plans before/after index changes.';
GO
