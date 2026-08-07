/* ============================================================
   13_performance_optimization.sql
   Purpose: Demonstrate indexing, SARGable queries, and
            before/after performance comparisons
   ============================================================ */
USE RetailSalesAnalytics;
GO

-- ---------------------------------------------------------------
-- 1. NON-SARGABLE vs SARGABLE example
-- ---------------------------------------------------------------

-- BEFORE (non-SARGable — wraps the column in a function, blocks index use)
SELECT SaleID FROM Sales WHERE YEAR(SaleDate) = 2024;

-- AFTER (SARGable — a range predicate can use IX_Sales_SaleDate)
SELECT SaleID FROM Sales WHERE SaleDate >= '2024-01-01' AND SaleDate < '2025-01-01';

-- ---------------------------------------------------------------
-- 2. Covering index for a frequent report query
-- ---------------------------------------------------------------
-- The customer summary view repeatedly filters/joins on CustomerID
-- and reads Quantity/UnitPriceAtSale — add an index that "covers" it.
CREATE INDEX IX_SalesDetails_Covering
ON SalesDetails (SaleID)
INCLUDE (ProductID, Quantity, UnitPriceAtSale, DiscountPercent);
GO

-- ---------------------------------------------------------------
-- 3. Filtered index for a common WHERE condition
-- ---------------------------------------------------------------
-- Most inventory lookups only care about items needing reorder.
CREATE INDEX IX_Inventory_LowStock
ON Inventory (StoreID, QuantityOnHand)
WHERE QuantityOnHand < 50;
GO

-- ---------------------------------------------------------------
-- 4. Update statistics after bulk loads (keeps the optimizer accurate)
-- ---------------------------------------------------------------
UPDATE STATISTICS Sales;
UPDATE STATISTICS SalesDetails;
UPDATE STATISTICS Products;
GO

-- ---------------------------------------------------------------
-- 5. Inspect an execution plan (run with "Include Actual Execution Plan" in SSMS)
-- ---------------------------------------------------------------
SET STATISTICS IO ON;
SET STATISTICS TIME ON;

SELECT st.StoreName, SUM(sd.Quantity * sd.UnitPriceAtSale) AS Revenue
FROM Sales s
JOIN Stores st ON st.StoreID = s.StoreID
JOIN SalesDetails sd ON sd.SaleID = s.SaleID
WHERE s.SaleDate >= '2024-01-01'
GROUP BY st.StoreName;

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

-- ---------------------------------------------------------------
-- 6. Rewrite a correlated subquery as a JOIN for better performance
-- ---------------------------------------------------------------

-- BEFORE (row-by-row correlated subquery)
SELECT p.ProductName,
       (SELECT SUM(sd.Quantity) FROM SalesDetails sd WHERE sd.ProductID = p.ProductID) AS UnitsSold
FROM Products p;

-- AFTER (set-based JOIN + GROUP BY — typically far fewer logical reads)
SELECT p.ProductName, SUM(sd.Quantity) AS UnitsSold
FROM Products p
LEFT JOIN SalesDetails sd ON sd.ProductID = p.ProductID
GROUP BY p.ProductName;
GO

/* ------------------------------------------------------------
   Notes for the README / portfolio write-up:
   - Query 1 above typically shows an Index Scan before the fix
     and an Index Seek after, because YEAR(SaleDate) prevents
     the optimizer from seeking on IX_Sales_SaleDate.
   - The covering index in step 2 removes Key Lookup operators
     from the plan for the customer/product summary views.
   - The filtered index in step 3 keeps the index small and fast
     for the specific "needs reorder" workload.
   ------------------------------------------------------------ */
