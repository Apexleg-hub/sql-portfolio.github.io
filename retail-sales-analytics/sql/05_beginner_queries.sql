/* ============================================================
   05_beginner_queries.sql
   Purpose: Beginner SQL concepts (SELECT, WHERE, ORDER BY, GROUP BY,
            HAVING, DISTINCT, TOP, BETWEEN, IN, LIKE, aliases)
   ============================================================ */
USE RetailSalesAnalytics;
GO

-- SELECT + WHERE + ORDER BY: active customers in the West region
SELECT CustomerID, FirstName, LastName
FROM Customers
WHERE RegionID = (SELECT RegionID FROM Regions WHERE RegionName = 'West')
  AND IsActive = 1
ORDER BY LastName;

-- GROUP BY + HAVING: categories with more than 30 products
SELECT CategoryID, COUNT(*) AS ProductCount
FROM Products
GROUP BY CategoryID
HAVING COUNT(*) > 30;

-- DISTINCT: list of unique payment methods used
SELECT DISTINCT PaymentMethod FROM Sales;

-- TOP: 10 most expensive products
SELECT TOP 10 ProductName, UnitPrice
FROM Products
ORDER BY UnitPrice DESC;

-- BETWEEN: products priced between $50 and $150
SELECT ProductName, UnitPrice
FROM Products
WHERE UnitPrice BETWEEN 50 AND 150;

-- IN: sales made via specific payment methods
SELECT SaleID, PaymentMethod, SaleDate
FROM Sales
WHERE PaymentMethod IN ('Cash','Gift Card');

-- LIKE: customers whose email starts with "customer1"
SELECT FirstName, LastName, Email
FROM Customers
WHERE Email LIKE 'customer1%';

-- Aliases: readable output for a store revenue snapshot
SELECT st.StoreName AS Store, COUNT(s.SaleID) AS OrdersPlaced
FROM Stores st
JOIN Sales s ON s.StoreID = st.StoreID
GROUP BY st.StoreName;
GO
