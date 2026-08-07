/* ============================================================
   06_intermediate_queries.sql
   Purpose: Intermediate SQL concepts (joins, UNION, CASE, COALESCE,
            NULLIF, date/string/aggregate functions)
   ============================================================ */
USE RetailSalesAnalytics;
GO

-- INNER JOIN: sales with customer and store detail
SELECT TOP 20 s.SaleID, c.FirstName + ' ' + c.LastName AS Customer, st.StoreName, s.SaleDate
FROM Sales s
INNER JOIN Customers c ON c.CustomerID = s.CustomerID
INNER JOIN Stores st ON st.StoreID = s.StoreID
ORDER BY s.SaleDate DESC;

-- LEFT JOIN: every product with its total quantity sold (0 if never sold)
SELECT p.ProductName, ISNULL(SUM(sd.Quantity), 0) AS TotalSold
FROM Products p
LEFT JOIN SalesDetails sd ON sd.ProductID = p.ProductID
GROUP BY p.ProductName;

-- RIGHT JOIN: every region even if it currently has no stores
SELECT r.RegionName, st.StoreName
FROM Stores st
RIGHT JOIN Regions r ON r.RegionID = st.RegionID;

-- FULL JOIN: reconcile employees against sales they've processed
SELECT e.EmployeeID, e.FirstName, s.SaleID
FROM Employees e
FULL JOIN Sales s ON s.EmployeeID = e.EmployeeID
WHERE e.EmployeeID IS NULL OR s.SaleID IS NULL;

-- UNION / UNION ALL: combine online and physical store names into one list
SELECT StoreName, 'Online' AS Channel FROM Stores WHERE StoreType = 'Online'
UNION
SELECT StoreName, 'Physical' AS Channel FROM Stores WHERE StoreType = 'Physical';

SELECT PaymentMethod FROM Sales WHERE PaymentMethod = 'Cash'
UNION ALL
SELECT PaymentMethod FROM Sales WHERE PaymentMethod = 'Cash';

-- CASE: classify orders by size
SELECT s.SaleID,
       SUM(sd.Quantity * sd.UnitPriceAtSale) AS OrderValue,
       CASE
           WHEN SUM(sd.Quantity * sd.UnitPriceAtSale) >= 500 THEN 'Large'
           WHEN SUM(sd.Quantity * sd.UnitPriceAtSale) >= 150 THEN 'Medium'
           ELSE 'Small'
       END AS OrderSizeCategory
FROM Sales s
JOIN SalesDetails sd ON sd.SaleID = s.SaleID
GROUP BY s.SaleID;

-- COALESCE: default manager name when an employee has none
SELECT e.FirstName, e.LastName,
       COALESCE(m.FirstName + ' ' + m.LastName, 'No Manager Assigned') AS ManagerName
FROM Employees e
LEFT JOIN Employees m ON m.EmployeeID = e.ManagerID;

-- NULLIF: avoid divide-by-zero when computing a discount rate
SELECT SaleID, ProductID,
       UnitPriceAtSale / NULLIF(Quantity, 0) AS PricePerUnitCheck
FROM SalesDetails;

-- Date functions: customer tenure in days
SELECT CustomerID, DATEDIFF(DAY, SignupDate, GETDATE()) AS TenureDays
FROM Customers;

-- String functions: normalize product names for search
SELECT ProductID, UPPER(LTRIM(RTRIM(ProductName))) AS SearchKey
FROM Products;

-- Aggregate functions: min/max/avg price per category
SELECT c.CategoryName, MIN(p.UnitPrice) AS MinPrice, MAX(p.UnitPrice) AS MaxPrice, AVG(p.UnitPrice) AS AvgPrice
FROM Products p JOIN Categories c ON c.CategoryID = p.CategoryID
GROUP BY c.CategoryName;
GO
