/* ============================================================
   07_advanced_queries.sql
   Purpose: Advanced SQL (CTEs, recursive CTEs, window functions,
            correlated subqueries, APPLY, PIVOT/UNPIVOT, MERGE,
            dynamic SQL)
   ============================================================ */
USE RetailSalesAnalytics;
GO

-- CTE: monthly revenue, reused twice
;WITH MonthlyRevenue AS (
    SELECT FORMAT(s.SaleDate,'yyyy-MM') AS SaleMonth,
           SUM(sd.Quantity * sd.UnitPriceAtSale * (1 - sd.DiscountPercent/100.0)) AS Revenue
    FROM Sales s JOIN SalesDetails sd ON sd.SaleID = s.SaleID
    WHERE s.OrderStatus = 'Completed'
    GROUP BY FORMAT(s.SaleDate,'yyyy-MM')
)
SELECT SaleMonth, Revenue,
       Revenue - LAG(Revenue) OVER (ORDER BY SaleMonth) AS MoMChange
FROM MonthlyRevenue
ORDER BY SaleMonth;

-- Recursive CTE: employee management hierarchy
;WITH OrgChart AS (
    SELECT EmployeeID, FirstName, LastName, ManagerID, 0 AS Level
    FROM Employees WHERE ManagerID IS NULL
    UNION ALL
    SELECT e.EmployeeID, e.FirstName, e.LastName, e.ManagerID, oc.Level + 1
    FROM Employees e
    JOIN OrgChart oc ON e.ManagerID = oc.EmployeeID
)
SELECT * FROM OrgChart ORDER BY Level, LastName;

-- Window functions: ROW_NUMBER, RANK, DENSE_RANK, NTILE for product revenue
;WITH ProductRevenue AS (
    SELECT p.ProductID, p.ProductName,
           SUM(sd.Quantity * sd.UnitPriceAtSale * (1 - sd.DiscountPercent/100.0)) AS Revenue
    FROM Products p JOIN SalesDetails sd ON sd.ProductID = p.ProductID
    JOIN Sales s ON s.SaleID = sd.SaleID WHERE s.OrderStatus = 'Completed'
    GROUP BY p.ProductID, p.ProductName
)
SELECT ProductName, Revenue,
       ROW_NUMBER() OVER (ORDER BY Revenue DESC) AS RowNum,
       RANK()       OVER (ORDER BY Revenue DESC) AS Rank_,
       DENSE_RANK() OVER (ORDER BY Revenue DESC) AS DenseRank_,
       NTILE(4)     OVER (ORDER BY Revenue DESC) AS RevenueQuartile
FROM ProductRevenue;

-- LAG/LEAD: month-over-month comparison per store
;WITH StoreMonth AS (
    SELECT st.StoreName, FORMAT(s.SaleDate,'yyyy-MM') AS SaleMonth,
           SUM(sd.Quantity * sd.UnitPriceAtSale) AS Revenue
    FROM Sales s JOIN Stores st ON st.StoreID = s.StoreID
    JOIN SalesDetails sd ON sd.SaleID = s.SaleID
    GROUP BY st.StoreName, FORMAT(s.SaleDate,'yyyy-MM')
)
SELECT StoreName, SaleMonth, Revenue,
       LAG(Revenue)  OVER (PARTITION BY StoreName ORDER BY SaleMonth) AS PrevMonthRevenue,
       LEAD(Revenue) OVER (PARTITION BY StoreName ORDER BY SaleMonth) AS NextMonthRevenue
FROM StoreMonth;

-- FIRST_VALUE / LAST_VALUE: each customer's first and most recent order value
;WITH CustomerOrders AS (
    SELECT s.CustomerID, s.SaleID, s.SaleDate,
           SUM(sd.Quantity * sd.UnitPriceAtSale) OVER (PARTITION BY s.SaleID) AS OrderValue
    FROM Sales s JOIN SalesDetails sd ON sd.SaleID = s.SaleID
)
SELECT DISTINCT CustomerID,
       FIRST_VALUE(OrderValue) OVER (PARTITION BY CustomerID ORDER BY SaleDate
            ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING) AS FirstOrderValue,
       LAST_VALUE(OrderValue)  OVER (PARTITION BY CustomerID ORDER BY SaleDate
            ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING) AS LastOrderValue
FROM CustomerOrders;

-- Running total and moving average of daily revenue
;WITH DailyRevenue AS (
    SELECT CAST(s.SaleDate AS DATE) AS SaleDay,
           SUM(sd.Quantity * sd.UnitPriceAtSale) AS Revenue
    FROM Sales s JOIN SalesDetails sd ON sd.SaleID = s.SaleID
    GROUP BY CAST(s.SaleDate AS DATE)
)
SELECT SaleDay, Revenue,
       SUM(Revenue) OVER (ORDER BY SaleDay ROWS UNBOUNDED PRECEDING) AS RunningTotal,
       AVG(Revenue) OVER (ORDER BY SaleDay ROWS BETWEEN 6 PRECEDING AND CURRENT ROW) AS MovingAvg7Day
FROM DailyRevenue
ORDER BY SaleDay;

-- Percent of total: each category's share of total revenue
;WITH CategoryRevenue AS (
    SELECT c.CategoryName,
           SUM(sd.Quantity * sd.UnitPriceAtSale) AS Revenue
    FROM SalesDetails sd
    JOIN Products p ON p.ProductID = sd.ProductID
    JOIN Categories c ON c.CategoryID = p.CategoryID
    GROUP BY c.CategoryName
)
SELECT CategoryName, Revenue,
       Revenue * 100.0 / SUM(Revenue) OVER () AS PercentOfTotal
FROM CategoryRevenue
ORDER BY Revenue DESC;

-- Correlated subquery: customers whose latest order exceeds their own average
SELECT c.CustomerID, c.FirstName, c.LastName
FROM Customers c
WHERE (
    SELECT TOP 1 SUM(sd.Quantity * sd.UnitPriceAtSale)
    FROM Sales s JOIN SalesDetails sd ON sd.SaleID = s.SaleID
    WHERE s.CustomerID = c.CustomerID
    GROUP BY s.SaleID
    ORDER BY s.SaleDate DESC
) > (
    SELECT AVG(OrderTotal) FROM (
        SELECT SUM(sd2.Quantity * sd2.UnitPriceAtSale) AS OrderTotal
        FROM Sales s2 JOIN SalesDetails sd2 ON sd2.SaleID = s2.SaleID
        WHERE s2.CustomerID = c.CustomerID
        GROUP BY s2.SaleID
    ) t
);

-- EXISTS / NOT EXISTS: products never sold
SELECT p.ProductID, p.ProductName
FROM Products p
WHERE NOT EXISTS (SELECT 1 FROM SalesDetails sd WHERE sd.ProductID = p.ProductID);

-- CROSS APPLY: top 3 products per category
SELECT c.CategoryName, ranked.ProductName, ranked.Revenue
FROM Categories c
CROSS APPLY (
    SELECT TOP 3 p.ProductName,
           SUM(sd.Quantity * sd.UnitPriceAtSale) AS Revenue
    FROM Products p JOIN SalesDetails sd ON sd.ProductID = p.ProductID
    WHERE p.CategoryID = c.CategoryID
    GROUP BY p.ProductName
    ORDER BY Revenue DESC
) ranked;

-- OUTER APPLY: latest order per customer (NULL row preserved if none)
SELECT c.CustomerID, c.FirstName, latest.SaleID, latest.SaleDate
FROM Customers c
OUTER APPLY (
    SELECT TOP 1 SaleID, SaleDate
    FROM Sales s WHERE s.CustomerID = c.CustomerID
    ORDER BY SaleDate DESC
) latest;

-- PIVOT: revenue by region across payment methods
SELECT * FROM (
    SELECT st.RegionID, s.PaymentMethod,
           sd.Quantity * sd.UnitPriceAtSale AS LineRevenue
    FROM Sales s
    JOIN Stores st ON st.StoreID = s.StoreID
    JOIN SalesDetails sd ON sd.SaleID = s.SaleID
) src
PIVOT (
    SUM(LineRevenue) FOR PaymentMethod IN
        ([Credit Card],[Debit Card],[Cash],[Gift Card],[Online Wallet])
) pvt;

-- UNPIVOT: reshape a pre-aggregated quarterly summary table back into rows
-- (illustrative pattern on a temp table)
IF OBJECT_ID('tempdb..#QuarterlySummary') IS NOT NULL DROP TABLE #QuarterlySummary;
CREATE TABLE #QuarterlySummary (StoreID INT, Q1 DECIMAL(12,2), Q2 DECIMAL(12,2), Q3 DECIMAL(12,2), Q4 DECIMAL(12,2));
INSERT INTO #QuarterlySummary VALUES (1, 1000, 1500, 1200, 1800), (2, 900, 1100, 950, 1400);

SELECT StoreID, Quarter, Revenue
FROM #QuarterlySummary
UNPIVOT (Revenue FOR Quarter IN (Q1, Q2, Q3, Q4)) up;

-- MERGE: upsert inventory counts from a staging table
IF OBJECT_ID('tempdb..#InventoryStaging') IS NOT NULL DROP TABLE #InventoryStaging;
CREATE TABLE #InventoryStaging (ProductID INT, StoreID INT, QuantityOnHand INT);
INSERT INTO #InventoryStaging VALUES (1, 1, 250), (2, 1, 40);

MERGE Inventory AS target
USING #InventoryStaging AS src
   ON target.ProductID = src.ProductID AND target.StoreID = src.StoreID
WHEN MATCHED THEN
    UPDATE SET QuantityOnHand = src.QuantityOnHand, LastRestockDate = GETDATE()
WHEN NOT MATCHED THEN
    INSERT (ProductID, StoreID, QuantityOnHand, ReorderLevel, LastRestockDate)
    VALUES (src.ProductID, src.StoreID, src.QuantityOnHand, 20, GETDATE());

-- Dynamic SQL: build a revenue-by-column report for a chosen dimension
DECLARE @GroupByColumn NVARCHAR(50) = 'CategoryName';
DECLARE @SQL NVARCHAR(MAX) = N'
SELECT c.' + QUOTENAME(@GroupByColumn) + N' AS Dimension,
       SUM(sd.Quantity * sd.UnitPriceAtSale) AS Revenue
FROM SalesDetails sd
JOIN Products p ON p.ProductID = sd.ProductID
JOIN Categories c ON c.CategoryID = p.CategoryID
GROUP BY c.' + QUOTENAME(@GroupByColumn) + N'
ORDER BY Revenue DESC;';
EXEC sp_executesql @SQL;
GO
