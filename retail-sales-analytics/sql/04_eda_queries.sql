/* ============================================================
   04_eda_queries.sql
   Purpose: Exploratory Data Analysis (EDA) over the sales dataset
   Note: "Revenue" = Quantity * UnitPriceAtSale * (1 - Discount%)
         on Sales with OrderStatus = 'Completed' unless noted.
   ============================================================ */
USE RetailSalesAnalytics;
GO

-- Total sales, orders, and profit
SELECT
    COUNT(DISTINCT s.SaleID)                                              AS TotalOrders,
    SUM(sd.Quantity * sd.UnitPriceAtSale * (1 - sd.DiscountPercent/100.0)) AS TotalRevenue,
    SUM(sd.Quantity * (sd.UnitPriceAtSale * (1 - sd.DiscountPercent/100.0) - p.UnitCost)) AS TotalProfit
FROM Sales s
JOIN SalesDetails sd ON sd.SaleID = s.SaleID
JOIN Products p ON p.ProductID = sd.ProductID
WHERE s.OrderStatus = 'Completed';

-- Revenue by year
SELECT YEAR(s.SaleDate) AS SaleYear,
       SUM(sd.Quantity * sd.UnitPriceAtSale * (1 - sd.DiscountPercent/100.0)) AS Revenue
FROM Sales s JOIN SalesDetails sd ON sd.SaleID = s.SaleID
WHERE s.OrderStatus = 'Completed'
GROUP BY YEAR(s.SaleDate)
ORDER BY SaleYear;

-- Revenue by month (year-month)
SELECT FORMAT(s.SaleDate,'yyyy-MM') AS SaleMonth,
       SUM(sd.Quantity * sd.UnitPriceAtSale * (1 - sd.DiscountPercent/100.0)) AS Revenue
FROM Sales s JOIN SalesDetails sd ON sd.SaleID = s.SaleID
WHERE s.OrderStatus = 'Completed'
GROUP BY FORMAT(s.SaleDate,'yyyy-MM')
ORDER BY SaleMonth;

-- Revenue by day of week
SELECT DATENAME(WEEKDAY, s.SaleDate) AS DayOfWeek,
       SUM(sd.Quantity * sd.UnitPriceAtSale * (1 - sd.DiscountPercent/100.0)) AS Revenue
FROM Sales s JOIN SalesDetails sd ON sd.SaleID = s.SaleID
WHERE s.OrderStatus = 'Completed'
GROUP BY DATENAME(WEEKDAY, s.SaleDate), DATEPART(WEEKDAY, s.SaleDate)
ORDER BY DATEPART(WEEKDAY, s.SaleDate);

-- Revenue by region
SELECT r.RegionName,
       SUM(sd.Quantity * sd.UnitPriceAtSale * (1 - sd.DiscountPercent/100.0)) AS Revenue
FROM Sales s
JOIN Stores st ON st.StoreID = s.StoreID
JOIN Regions r ON r.RegionID = st.RegionID
JOIN SalesDetails sd ON sd.SaleID = s.SaleID
WHERE s.OrderStatus = 'Completed'
GROUP BY r.RegionName
ORDER BY Revenue DESC;

-- Revenue by store
SELECT st.StoreName,
       SUM(sd.Quantity * sd.UnitPriceAtSale * (1 - sd.DiscountPercent/100.0)) AS Revenue
FROM Sales s JOIN Stores st ON st.StoreID = s.StoreID
JOIN SalesDetails sd ON sd.SaleID = s.SaleID
WHERE s.OrderStatus = 'Completed'
GROUP BY st.StoreName
ORDER BY Revenue DESC;

-- Revenue by category
SELECT c.CategoryName,
       SUM(sd.Quantity * sd.UnitPriceAtSale * (1 - sd.DiscountPercent/100.0)) AS Revenue
FROM SalesDetails sd
JOIN Sales s ON s.SaleID = sd.SaleID
JOIN Products p ON p.ProductID = sd.ProductID
JOIN Categories c ON c.CategoryID = p.CategoryID
WHERE s.OrderStatus = 'Completed'
GROUP BY c.CategoryName
ORDER BY Revenue DESC;

-- Revenue by brand
SELECT b.BrandName,
       SUM(sd.Quantity * sd.UnitPriceAtSale * (1 - sd.DiscountPercent/100.0)) AS Revenue
FROM SalesDetails sd
JOIN Sales s ON s.SaleID = sd.SaleID
JOIN Products p ON p.ProductID = sd.ProductID
JOIN Brands b ON b.BrandID = p.BrandID
WHERE s.OrderStatus = 'Completed'
GROUP BY b.BrandName
ORDER BY Revenue DESC;

-- Average order value
SELECT AVG(OrderTotal) AS AvgOrderValue
FROM (
    SELECT s.SaleID, SUM(sd.Quantity * sd.UnitPriceAtSale * (1 - sd.DiscountPercent/100.0)) AS OrderTotal
    FROM Sales s JOIN SalesDetails sd ON sd.SaleID = s.SaleID
    WHERE s.OrderStatus = 'Completed'
    GROUP BY s.SaleID
) t;

-- Customer lifetime value (top 20)
SELECT TOP 20 c.CustomerID, c.FirstName, c.LastName,
       SUM(sd.Quantity * sd.UnitPriceAtSale * (1 - sd.DiscountPercent/100.0)) AS LifetimeValue
FROM Customers c
JOIN Sales s ON s.CustomerID = c.CustomerID
JOIN SalesDetails sd ON sd.SaleID = s.SaleID
WHERE s.OrderStatus = 'Completed'
GROUP BY c.CustomerID, c.FirstName, c.LastName
ORDER BY LifetimeValue DESC;

-- Repeat vs. new customers (by order count)
SELECT
    CASE WHEN OrderCount > 1 THEN 'Repeat Customer' ELSE 'One-Time Customer' END AS CustomerType,
    COUNT(*) AS NumCustomers
FROM (
    SELECT CustomerID, COUNT(DISTINCT SaleID) AS OrderCount
    FROM Sales WHERE OrderStatus = 'Completed'
    GROUP BY CustomerID
) t
GROUP BY CASE WHEN OrderCount > 1 THEN 'Repeat Customer' ELSE 'One-Time Customer' END;
GO
