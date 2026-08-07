/* ============================================================================
   Supply Chain Performance Dashboard
   Script 07: SQL Concept Demonstrations (Beginner -> Intermediate -> Advanced)
   ============================================================================ */

USE SupplyChainDB;
GO

/* =========================================================================
   BEGINNER
   ========================================================================= */

-- SELECT, WHERE, ORDER BY
SELECT ProductCode, ProductName, UnitPrice
FROM inv.Products
WHERE UnitPrice > 100
ORDER BY UnitPrice DESC;
GO

-- DISTINCT
SELECT DISTINCT Status FROM proc.PurchaseOrders;
GO

-- GROUP BY / HAVING / aggregate functions
SELECT WarehouseID, COUNT(*) AS OrderCount, SUM(pod.QuantityOrdered) AS TotalUnits
FROM proc.PurchaseOrders po
JOIN proc.PurchaseOrderDetails pod ON pod.PurchaseOrderID = po.PurchaseOrderID
GROUP BY WarehouseID
HAVING COUNT(*) > 50;
GO

-- TOP
SELECT TOP 10 ProductCode, ProductName, UnitCost
FROM inv.Products
ORDER BY UnitCost DESC;
GO

-- LIKE
SELECT SupplierName FROM proc.Suppliers WHERE SupplierName LIKE 'Global%';
GO

-- BETWEEN
SELECT PurchaseOrderID, OrderDate
FROM proc.PurchaseOrders
WHERE OrderDate BETWEEN '2024-01-01' AND '2024-12-31';
GO

-- IN
SELECT CustomerOrderID, Status
FROM sales.CustomerOrders
WHERE Status IN ('DELIVERED', 'SHIPPED');
GO

/* =========================================================================
   INTERMEDIATE
   ========================================================================= */

-- INNER / LEFT / RIGHT / FULL JOIN
SELECT p.ProductName, i.WarehouseID, i.QuantityOnHand
FROM inv.Products p
INNER JOIN inv.Inventory i ON i.ProductID = p.ProductID;
GO

SELECT p.ProductName, i.QuantityOnHand
FROM inv.Products p
LEFT JOIN inv.Inventory i ON i.ProductID = p.ProductID
WHERE i.InventoryID IS NULL;
GO

SELECT w.WarehouseName, i.QuantityOnHand
FROM inv.Inventory i
RIGHT JOIN inv.Warehouses w ON w.WarehouseID = i.WarehouseID;
GO

SELECT p.ProductName, i.QuantityOnHand
FROM inv.Products p
FULL JOIN inv.Inventory i ON i.ProductID = p.ProductID;
GO

-- UNION / UNION ALL: combine open purchase orders and open customer orders into one activity feed
SELECT 'PurchaseOrder' AS SourceType, PurchaseOrderID AS SourceID, OrderDate
FROM proc.PurchaseOrders WHERE Status = 'OPEN'
UNION ALL
SELECT 'CustomerOrder', CustomerOrderID, OrderDate
FROM sales.CustomerOrders WHERE Status = 'OPEN';
GO

-- CASE
SELECT ProductCode,
       CASE
           WHEN UnitPrice < 20 THEN 'Low'
           WHEN UnitPrice BETWEEN 20 AND 100 THEN 'Mid'
           ELSE 'High'
       END AS PriceTier
FROM inv.Products;
GO

-- COALESCE / NULLIF
SELECT PurchaseOrderID, COALESCE(ReceivedDate, ExpectedDate) AS EffectiveDate
FROM proc.PurchaseOrders;
GO

SELECT ProductID, NULLIF(ReorderPoint, 0) AS SafeReorderPoint
FROM inv.Products;
GO

-- String / date / conversion functions
SELECT UPPER(SupplierName) AS SupplierUpper,
       LEN(SupplierName) AS NameLength,
       CONVERT(VARCHAR(10), OnboardedDate, 120) AS OnboardedISO
FROM proc.Suppliers;
GO

SELECT PurchaseOrderID,
       DATEDIFF(DAY, OrderDate, ExpectedDate) AS PromisedLeadDays,
       FORMAT(OrderDate, 'yyyy-MM') AS OrderYearMonth
FROM proc.PurchaseOrders;
GO

/* =========================================================================
   ADVANCED
   ========================================================================= */

-- CTE
;WITH SupplierSpend AS (
    SELECT po.SupplierID, SUM(pod.QuantityOrdered * pod.UnitCost) AS TotalSpend
    FROM proc.PurchaseOrders po
    JOIN proc.PurchaseOrderDetails pod ON pod.PurchaseOrderID = po.PurchaseOrderID
    GROUP BY po.SupplierID
)
SELECT s.SupplierName, ss.TotalSpend
FROM SupplierSpend ss
JOIN proc.Suppliers s ON s.SupplierID = ss.SupplierID
ORDER BY ss.TotalSpend DESC;
GO

-- Recursive CTE: employee management hierarchy
;WITH OrgChart AS (
    SELECT EmployeeID, FirstName, LastName, ManagerID, 0 AS HierarchyLevel
    FROM ref.Employees
    WHERE ManagerID IS NULL
    UNION ALL
    SELECT e.EmployeeID, e.FirstName, e.LastName, e.ManagerID, oc.HierarchyLevel + 1
    FROM ref.Employees e
    JOIN OrgChart oc ON oc.EmployeeID = e.ManagerID
)
SELECT * FROM OrgChart ORDER BY HierarchyLevel, LastName
OPTION (MAXRECURSION 50);
GO

-- Window functions: ROW_NUMBER, RANK, DENSE_RANK, NTILE
SELECT s.SupplierName,
       SUM(pod.QuantityOrdered * pod.UnitCost) AS TotalSpend,
       ROW_NUMBER() OVER (ORDER BY SUM(pod.QuantityOrdered * pod.UnitCost) DESC) AS RowNum,
       RANK()       OVER (ORDER BY SUM(pod.QuantityOrdered * pod.UnitCost) DESC) AS SpendRank,
       DENSE_RANK() OVER (ORDER BY SUM(pod.QuantityOrdered * pod.UnitCost) DESC) AS SpendDenseRank,
       NTILE(4)     OVER (ORDER BY SUM(pod.QuantityOrdered * pod.UnitCost) DESC) AS SpendQuartile
FROM proc.Suppliers s
JOIN proc.PurchaseOrders po ON po.SupplierID = s.SupplierID
JOIN proc.PurchaseOrderDetails pod ON pod.PurchaseOrderID = po.PurchaseOrderID
GROUP BY s.SupplierName;
GO

-- LEAD / LAG: month-over-month revenue change
;WITH MonthlyRevenue AS (
    SELECT DATEFROMPARTS(YEAR(co.OrderDate), MONTH(co.OrderDate), 1) AS OrderMonth,
           SUM(cod.QuantityOrdered * cod.UnitPrice) AS Revenue
    FROM sales.CustomerOrders co
    JOIN sales.CustomerOrderDetails cod ON cod.CustomerOrderID = co.CustomerOrderID
    GROUP BY DATEFROMPARTS(YEAR(co.OrderDate), MONTH(co.OrderDate), 1)
)
SELECT OrderMonth, Revenue,
       LAG(Revenue)  OVER (ORDER BY OrderMonth) AS PriorMonthRevenue,
       LEAD(Revenue) OVER (ORDER BY OrderMonth) AS NextMonthRevenue,
       Revenue - LAG(Revenue) OVER (ORDER BY OrderMonth) AS MoMChange
FROM MonthlyRevenue
ORDER BY OrderMonth;
GO

-- FIRST_VALUE / LAST_VALUE: first and most recent PO per supplier
SELECT DISTINCT s.SupplierName,
       FIRST_VALUE(po.OrderDate) OVER (PARTITION BY s.SupplierID ORDER BY po.OrderDate
            ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING) AS FirstOrderDate,
       LAST_VALUE(po.OrderDate) OVER (PARTITION BY s.SupplierID ORDER BY po.OrderDate
            ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING) AS MostRecentOrderDate
FROM proc.Suppliers s
JOIN proc.PurchaseOrders po ON po.SupplierID = s.SupplierID;
GO

-- Running total and moving average of monthly freight cost
;WITH MonthlyFreight AS (
    SELECT DATEFROMPARTS(YEAR(ShipDate), MONTH(ShipDate), 1) AS ShipMonth, SUM(FreightCost) AS FreightCost
    FROM logi.Shipments
    GROUP BY DATEFROMPARTS(YEAR(ShipDate), MONTH(ShipDate), 1)
)
SELECT ShipMonth, FreightCost,
       SUM(FreightCost) OVER (ORDER BY ShipMonth ROWS UNBOUNDED PRECEDING) AS RunningTotal,
       AVG(FreightCost) OVER (ORDER BY ShipMonth ROWS BETWEEN 2 PRECEDING AND CURRENT ROW) AS MovingAvg3Month
FROM MonthlyFreight
ORDER BY ShipMonth;
GO

-- Correlated subquery: products priced above their category average
SELECT p.ProductCode, p.ProductName, p.UnitPrice
FROM inv.Products p
WHERE p.UnitPrice > (
    SELECT AVG(p2.UnitPrice) FROM inv.Products p2 WHERE p2.CategoryID = p.CategoryID
);
GO

-- EXISTS / NOT EXISTS: suppliers with at least one late delivery
SELECT s.SupplierName
FROM proc.Suppliers s
WHERE EXISTS (
    SELECT 1 FROM proc.PurchaseOrders po
    WHERE po.SupplierID = s.SupplierID AND po.ReceivedDate > po.ExpectedDate
);
GO

SELECT p.ProductCode, p.ProductName
FROM inv.Products p
WHERE NOT EXISTS (
    SELECT 1 FROM sales.CustomerOrderDetails cod WHERE cod.ProductID = p.ProductID
);
GO

-- CROSS APPLY / OUTER APPLY: latest shipment per route
SELECT r.RouteID, latest.ShipmentID, latest.ShipDate
FROM logi.TransportationRoutes r
CROSS APPLY (
    SELECT TOP 1 ShipmentID, ShipDate
    FROM logi.Shipments s
    WHERE s.RouteID = r.RouteID
    ORDER BY ShipDate DESC
) latest;
GO

SELECT w.WarehouseName, recent.PurchaseOrderID, recent.OrderDate
FROM inv.Warehouses w
OUTER APPLY (
    SELECT TOP 1 PurchaseOrderID, OrderDate
    FROM proc.PurchaseOrders po
    WHERE po.WarehouseID = w.WarehouseID
    ORDER BY OrderDate DESC
) recent;
GO

-- PIVOT: purchase order count by status per warehouse
SELECT WarehouseID, [OPEN], [PARTIAL], [RECEIVED], [CANCELLED]
FROM (
    SELECT WarehouseID, Status FROM proc.PurchaseOrders
) src
PIVOT (
    COUNT(Status) FOR Status IN ([OPEN], [PARTIAL], [RECEIVED], [CANCELLED])
) pvt;
GO

-- UNPIVOT: flatten the pivoted status counts back into rows
;WITH StatusCounts AS (
    SELECT WarehouseID, [OPEN], [PARTIAL], [RECEIVED], [CANCELLED]
    FROM (SELECT WarehouseID, Status FROM proc.PurchaseOrders) src
    PIVOT (COUNT(Status) FOR Status IN ([OPEN], [PARTIAL], [RECEIVED], [CANCELLED])) pvt
)
SELECT WarehouseID, StatusName, StatusCount
FROM StatusCounts
UNPIVOT (StatusCount FOR StatusName IN ([OPEN], [PARTIAL], [RECEIVED], [CANCELLED])) unpvt;
GO

-- MERGE: upsert inventory counts from a staging cycle-count table
IF OBJECT_ID('tempdb..#CycleCountStaging') IS NOT NULL DROP TABLE #CycleCountStaging;
SELECT TOP 25 InventoryID, QuantityOnHand + (ABS(CHECKSUM(NEWID())) % 20 - 10) AS CountedQuantity
INTO #CycleCountStaging
FROM inv.Inventory ORDER BY NEWID();

MERGE inv.Inventory AS target
USING #CycleCountStaging AS source
    ON target.InventoryID = source.InventoryID
WHEN MATCHED THEN
    UPDATE SET target.QuantityOnHand = source.CountedQuantity,
               target.LastCountDate = CAST(GETDATE() AS DATE)
OUTPUT $action, inserted.InventoryID, inserted.QuantityOnHand;
GO

-- Dynamic SQL: build a filtered report at runtime based on a parameter
DECLARE @StatusFilter VARCHAR(20) = 'RECEIVED';
DECLARE @SQL NVARCHAR(MAX) = N'
    SELECT SupplierID, COUNT(*) AS OrderCount
    FROM proc.PurchaseOrders
    WHERE Status = @Status
    GROUP BY SupplierID
    ORDER BY OrderCount DESC;';

EXEC sp_executesql @SQL, N'@Status VARCHAR(20)', @Status = @StatusFilter;
GO

PRINT 'Beginner, intermediate and advanced SQL concept demonstrations executed.';
GO
