/* ============================================================
   09_views.sql
   Purpose: Reusable reporting views
   ============================================================ */
USE RetailSalesAnalytics;
GO

CREATE OR ALTER VIEW vw_SalesSummary AS
SELECT s.SaleID, s.SaleDate, c.CustomerID, c.FirstName + ' ' + c.LastName AS CustomerName,
       st.StoreName, s.PaymentMethod, s.OrderStatus,
       SUM(sd.Quantity * sd.UnitPriceAtSale * (1 - sd.DiscountPercent/100.0)) AS OrderRevenue
FROM Sales s
JOIN Customers c ON c.CustomerID = s.CustomerID
JOIN Stores st ON st.StoreID = s.StoreID
JOIN SalesDetails sd ON sd.SaleID = s.SaleID
GROUP BY s.SaleID, s.SaleDate, c.CustomerID, c.FirstName, c.LastName, st.StoreName, s.PaymentMethod, s.OrderStatus;
GO

CREATE OR ALTER VIEW vw_CustomerSummary AS
SELECT c.CustomerID, c.FirstName, c.LastName, r.RegionName,
       COUNT(DISTINCT s.SaleID) AS TotalOrders,
       SUM(sd.Quantity * sd.UnitPriceAtSale) AS TotalSpend,
       MAX(s.SaleDate) AS LastPurchaseDate
FROM Customers c
JOIN Regions r ON r.RegionID = c.RegionID
LEFT JOIN Sales s ON s.CustomerID = c.CustomerID
LEFT JOIN SalesDetails sd ON sd.SaleID = s.SaleID
GROUP BY c.CustomerID, c.FirstName, c.LastName, r.RegionName;
GO

CREATE OR ALTER VIEW vw_ProductPerformance AS
SELECT p.ProductID, p.ProductName, c.CategoryName, b.BrandName,
       ISNULL(SUM(sd.Quantity),0) AS UnitsSold,
       ISNULL(SUM(sd.Quantity * sd.UnitPriceAtSale),0) AS Revenue,
       ISNULL(SUM(sd.Quantity * (sd.UnitPriceAtSale - p.UnitCost)),0) AS Profit
FROM Products p
JOIN Categories c ON c.CategoryID = p.CategoryID
JOIN Brands b ON b.BrandID = p.BrandID
LEFT JOIN SalesDetails sd ON sd.ProductID = p.ProductID
GROUP BY p.ProductID, p.ProductName, c.CategoryName, b.BrandName;
GO

CREATE OR ALTER VIEW vw_InventoryStatus AS
SELECT i.InventoryID, p.ProductName, st.StoreName, i.QuantityOnHand, i.ReorderLevel,
       CASE WHEN i.QuantityOnHand < i.ReorderLevel THEN 'Reorder Needed' ELSE 'OK' END AS StockStatus
FROM Inventory i
JOIN Products p ON p.ProductID = i.ProductID
JOIN Stores st ON st.StoreID = i.StoreID;
GO

CREATE OR ALTER VIEW vw_MonthlyRevenue AS
SELECT FORMAT(s.SaleDate,'yyyy-MM') AS SaleMonth,
       SUM(sd.Quantity * sd.UnitPriceAtSale * (1 - sd.DiscountPercent/100.0)) AS Revenue,
       COUNT(DISTINCT s.SaleID) AS OrderCount
FROM Sales s JOIN SalesDetails sd ON sd.SaleID = s.SaleID
WHERE s.OrderStatus = 'Completed'
GROUP BY FORMAT(s.SaleDate,'yyyy-MM');
GO

CREATE OR ALTER VIEW vw_StorePerformance AS
SELECT st.StoreID, st.StoreName, r.RegionName,
       COUNT(DISTINCT s.SaleID) AS TotalOrders,
       SUM(sd.Quantity * sd.UnitPriceAtSale) AS Revenue,
       SUM(sd.Quantity * (sd.UnitPriceAtSale - p.UnitCost)) AS Profit
FROM Stores st
JOIN Regions r ON r.RegionID = st.RegionID
LEFT JOIN Sales s ON s.StoreID = st.StoreID
LEFT JOIN SalesDetails sd ON sd.SaleID = s.SaleID
LEFT JOIN Products p ON p.ProductID = sd.ProductID
GROUP BY st.StoreID, st.StoreName, r.RegionName;
GO
