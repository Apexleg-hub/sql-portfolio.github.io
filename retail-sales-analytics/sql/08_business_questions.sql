/* ============================================================
   08_business_questions.sql
   Purpose: 50 real-world business questions answered in SQL,
            each with a one-line business value note.
   ============================================================ */
USE RetailSalesAnalytics;
GO

-- Q1. Which products generate the highest revenue?
-- Value: focuses marketing/inventory investment on top earners.
SELECT TOP 10 p.ProductName, SUM(sd.Quantity * sd.UnitPriceAtSale) AS Revenue
FROM SalesDetails sd JOIN Products p ON p.ProductID = sd.ProductID
GROUP BY p.ProductName ORDER BY Revenue DESC;

-- Q2. Which products have the lowest sales?
-- Value: flags candidates for discounting or discontinuation.
SELECT TOP 10 p.ProductName, ISNULL(SUM(sd.Quantity),0) AS UnitsSold
FROM Products p LEFT JOIN SalesDetails sd ON sd.ProductID = p.ProductID
GROUP BY p.ProductName ORDER BY UnitsSold ASC;

-- Q3. Which customers spend the most?
-- Value: identifies VIPs for loyalty/retention programs.
SELECT TOP 10 c.CustomerID, c.FirstName, c.LastName, SUM(sd.Quantity * sd.UnitPriceAtSale) AS Spend
FROM Customers c JOIN Sales s ON s.CustomerID = c.CustomerID
JOIN SalesDetails sd ON sd.SaleID = s.SaleID
GROUP BY c.CustomerID, c.FirstName, c.LastName ORDER BY Spend DESC;

-- Q4. Which store performs best?
-- Value: benchmarks store managers and staffing decisions.
SELECT TOP 5 st.StoreName, SUM(sd.Quantity * sd.UnitPriceAtSale) AS Revenue
FROM Stores st JOIN Sales s ON s.StoreID = st.StoreID
JOIN SalesDetails sd ON sd.SaleID = s.SaleID
GROUP BY st.StoreName ORDER BY Revenue DESC;

-- Q5. Which region is most profitable?
-- Value: guides regional expansion or budget reallocation.
SELECT r.RegionName, SUM(sd.Quantity * (sd.UnitPriceAtSale - p.UnitCost)) AS Profit
FROM Regions r JOIN Stores st ON st.RegionID = r.RegionID
JOIN Sales s ON s.StoreID = st.StoreID
JOIN SalesDetails sd ON sd.SaleID = s.SaleID
JOIN Products p ON p.ProductID = sd.ProductID
GROUP BY r.RegionName ORDER BY Profit DESC;

-- Q6. What are the monthly sales trends?
-- Value: reveals seasonality for staffing and campaign timing.
SELECT FORMAT(s.SaleDate,'yyyy-MM') AS Month_, SUM(sd.Quantity * sd.UnitPriceAtSale) AS Revenue
FROM Sales s JOIN SalesDetails sd ON sd.SaleID = s.SaleID
GROUP BY FORMAT(s.SaleDate,'yyyy-MM') ORDER BY Month_;

-- Q7. Which categories are growing year over year?
-- Value: signals where to expand assortment.
;WITH Yearly AS (
    SELECT c.CategoryName, YEAR(s.SaleDate) AS Yr, SUM(sd.Quantity * sd.UnitPriceAtSale) AS Revenue
    FROM SalesDetails sd JOIN Products p ON p.ProductID = sd.ProductID
    JOIN Categories c ON c.CategoryID = p.CategoryID
    JOIN Sales s ON s.SaleID = sd.SaleID
    GROUP BY c.CategoryName, YEAR(s.SaleDate)
)
SELECT CategoryName, Yr, Revenue,
       Revenue - LAG(Revenue) OVER (PARTITION BY CategoryName ORDER BY Yr) AS YoYChange
FROM Yearly ORDER BY CategoryName, Yr;

-- Q8. Which employees sell the most?
-- Value: informs commission and performance review decisions.
SELECT TOP 10 e.FirstName, e.LastName, SUM(sd.Quantity * sd.UnitPriceAtSale) AS Revenue
FROM Employees e JOIN Sales s ON s.EmployeeID = e.EmployeeID
JOIN SalesDetails sd ON sd.SaleID = s.SaleID
GROUP BY e.FirstName, e.LastName ORDER BY Revenue DESC;

-- Q9. Which promotions increase revenue the most?
-- Value: helps prioritize which promo types to repeat.
SELECT pr.PromotionName, SUM(sd.Quantity * sd.UnitPriceAtSale * (1 - sd.DiscountPercent/100.0)) AS Revenue
FROM Promotions pr JOIN Sales s ON s.PromotionID = pr.PromotionID
JOIN SalesDetails sd ON sd.SaleID = s.SaleID
GROUP BY pr.PromotionName ORDER BY Revenue DESC;

-- Q10. Which suppliers provide the most profitable products?
-- Value: strengthens supplier negotiation leverage.
SELECT sup.SupplierName, SUM(sd.Quantity * (sd.UnitPriceAtSale - p.UnitCost)) AS Profit
FROM Suppliers sup JOIN Products p ON p.SupplierID = sup.SupplierID
JOIN SalesDetails sd ON sd.ProductID = p.ProductID
GROUP BY sup.SupplierName ORDER BY Profit DESC;

-- Q11. What is the average basket size (items per order)?
SELECT AVG(ItemCount * 1.0) AS AvgBasketSize
FROM (SELECT SaleID, SUM(Quantity) AS ItemCount FROM SalesDetails GROUP BY SaleID) t;

-- Q12. What percentage of orders are returned or cancelled?
SELECT OrderStatus, COUNT(*) * 100.0 / SUM(COUNT(*)) OVER () AS Pct
FROM Sales GROUP BY OrderStatus;

-- Q13. Which payment method is most popular?
SELECT PaymentMethod, COUNT(*) AS OrderCount
FROM Sales GROUP BY PaymentMethod ORDER BY OrderCount DESC;

-- Q14. What is the gender split of the customer base?
SELECT Gender, COUNT(*) AS CustomerCount FROM Customers GROUP BY Gender;

-- Q15. Which age group spends the most?
SELECT
    CASE
        WHEN DATEDIFF(YEAR, DateOfBirth, GETDATE()) < 25 THEN 'Under 25'
        WHEN DATEDIFF(YEAR, DateOfBirth, GETDATE()) < 40 THEN '25-39'
        WHEN DATEDIFF(YEAR, DateOfBirth, GETDATE()) < 55 THEN '40-54'
        ELSE '55+'
    END AS AgeGroup,
    SUM(sd.Quantity * sd.UnitPriceAtSale) AS Revenue
FROM Customers c JOIN Sales s ON s.CustomerID = c.CustomerID
JOIN SalesDetails sd ON sd.SaleID = s.SaleID
GROUP BY CASE
        WHEN DATEDIFF(YEAR, DateOfBirth, GETDATE()) < 25 THEN 'Under 25'
        WHEN DATEDIFF(YEAR, DateOfBirth, GETDATE()) < 40 THEN '25-39'
        WHEN DATEDIFF(YEAR, DateOfBirth, GETDATE()) < 55 THEN '40-54'
        ELSE '55+' END
ORDER BY Revenue DESC;

-- Q16. Which products are frequently low on stock?
SELECT p.ProductName, i.StoreID, i.QuantityOnHand, i.ReorderLevel
FROM Inventory i JOIN Products p ON p.ProductID = i.ProductID
WHERE i.QuantityOnHand < i.ReorderLevel;

-- Q17. What is the reorder-risk count by store?
SELECT StoreID, COUNT(*) AS LowStockItems
FROM Inventory WHERE QuantityOnHand < ReorderLevel
GROUP BY StoreID ORDER BY LowStockItems DESC;

-- Q18. What is the average discount given per promotion?
SELECT pr.PromotionName, AVG(sd.DiscountPercent) AS AvgDiscount
FROM Promotions pr JOIN Sales s ON s.PromotionID = pr.PromotionID
JOIN SalesDetails sd ON sd.SaleID = s.SaleID
GROUP BY pr.PromotionName;

-- Q19. Which customers haven't purchased in the last 6 months (churn risk)?
SELECT c.CustomerID, c.FirstName, c.LastName, MAX(s.SaleDate) AS LastPurchase
FROM Customers c JOIN Sales s ON s.CustomerID = c.CustomerID
GROUP BY c.CustomerID, c.FirstName, c.LastName
HAVING MAX(s.SaleDate) < DATEADD(MONTH, -6, GETDATE());

-- Q20. What is the customer retention rate month over month?
;WITH MonthlyCustomers AS (
    SELECT DISTINCT CustomerID, FORMAT(SaleDate,'yyyy-MM') AS Mo FROM Sales
)
SELECT curr.Mo,
       COUNT(DISTINCT curr.CustomerID) AS ActiveCustomers,
       COUNT(DISTINCT prev.CustomerID) AS RetainedFromPriorMonth
FROM MonthlyCustomers curr
LEFT JOIN MonthlyCustomers prev
  ON prev.CustomerID = curr.CustomerID
 AND prev.Mo = FORMAT(DATEADD(MONTH,-1, CAST(curr.Mo + '-01' AS DATE)),'yyyy-MM')
GROUP BY curr.Mo ORDER BY curr.Mo;

-- Q21. Which store has the highest average order value?
SELECT st.StoreName, AVG(OrderTotal) AS AvgOrderValue
FROM (
    SELECT s.StoreID, s.SaleID, SUM(sd.Quantity * sd.UnitPriceAtSale) AS OrderTotal
    FROM Sales s JOIN SalesDetails sd ON sd.SaleID = s.SaleID GROUP BY s.StoreID, s.SaleID
) t JOIN Stores st ON st.StoreID = t.StoreID
GROUP BY st.StoreName ORDER BY AvgOrderValue DESC;

-- Q22. What is the profit margin by category?
SELECT c.CategoryName,
       SUM(sd.Quantity * (sd.UnitPriceAtSale - p.UnitCost)) * 100.0
         / NULLIF(SUM(sd.Quantity * sd.UnitPriceAtSale),0) AS MarginPct
FROM SalesDetails sd JOIN Products p ON p.ProductID = sd.ProductID
JOIN Categories c ON c.CategoryID = p.CategoryID
GROUP BY c.CategoryName ORDER BY MarginPct DESC;

-- Q23. Which brand has the highest average unit price?
SELECT b.BrandName, AVG(p.UnitPrice) AS AvgPrice
FROM Brands b JOIN Products p ON p.BrandID = b.BrandID
GROUP BY b.BrandName ORDER BY AvgPrice DESC;

-- Q24. What share of revenue comes from online vs. physical stores?
SELECT st.StoreType, SUM(sd.Quantity * sd.UnitPriceAtSale) AS Revenue
FROM Stores st JOIN Sales s ON s.StoreID = st.StoreID
JOIN SalesDetails sd ON sd.SaleID = s.SaleID
GROUP BY st.StoreType;

-- Q25. Which employees have the highest average sale value?
SELECT e.FirstName, e.LastName, AVG(OrderTotal) AS AvgSaleValue
FROM (
    SELECT s.EmployeeID, s.SaleID, SUM(sd.Quantity * sd.UnitPriceAtSale) AS OrderTotal
    FROM Sales s JOIN SalesDetails sd ON sd.SaleID = s.SaleID
    WHERE s.EmployeeID IS NOT NULL GROUP BY s.EmployeeID, s.SaleID
) t JOIN Employees e ON e.EmployeeID = t.EmployeeID
GROUP BY e.FirstName, e.LastName ORDER BY AvgSaleValue DESC;

-- Q26. How many new customers were acquired each month?
SELECT FORMAT(SignupDate,'yyyy-MM') AS SignupMonth, COUNT(*) AS NewCustomers
FROM Customers GROUP BY FORMAT(SignupDate,'yyyy-MM') ORDER BY SignupMonth;

-- Q27. What is the return rate by product category?
SELECT c.CategoryName,
       SUM(CASE WHEN s.OrderStatus = 'Returned' THEN 1 ELSE 0 END) * 100.0 / COUNT(*) AS ReturnRatePct
FROM Sales s JOIN SalesDetails sd ON sd.SaleID = s.SaleID
JOIN Products p ON p.ProductID = sd.ProductID
JOIN Categories c ON c.CategoryID = p.CategoryID
GROUP BY c.CategoryName ORDER BY ReturnRatePct DESC;

-- Q28. Which two products are most frequently bought together? (market basket)
SELECT p1.ProductName AS ProductA, p2.ProductName AS ProductB, COUNT(*) AS PairCount
FROM SalesDetails sd1
JOIN SalesDetails sd2 ON sd1.SaleID = sd2.SaleID AND sd1.ProductID < sd2.ProductID
JOIN Products p1 ON p1.ProductID = sd1.ProductID
JOIN Products p2 ON p2.ProductID = sd2.ProductID
GROUP BY p1.ProductName, p2.ProductName
ORDER BY PairCount DESC;

-- Q29. What is the average customer tenure at churn?
SELECT AVG(DATEDIFF(DAY, SignupDate, LastPurchase)) AS AvgDaysToChurn
FROM (
    SELECT c.CustomerID, c.SignupDate, MAX(s.SaleDate) AS LastPurchase
    FROM Customers c JOIN Sales s ON s.CustomerID = c.CustomerID
    GROUP BY c.CustomerID, c.SignupDate
    HAVING MAX(s.SaleDate) < DATEADD(MONTH,-6,GETDATE())
) t;

-- Q30. Which region has the highest customer count?
SELECT r.RegionName, COUNT(c.CustomerID) AS CustomerCount
FROM Regions r JOIN Customers c ON c.RegionID = r.RegionID
GROUP BY r.RegionName ORDER BY CustomerCount DESC;

-- Q31. How does revenue vary by store type across quarters?
SELECT st.StoreType, DATEPART(QUARTER, s.SaleDate) AS Qtr, SUM(sd.Quantity*sd.UnitPriceAtSale) AS Revenue
FROM Stores st JOIN Sales s ON s.StoreID = st.StoreID
JOIN SalesDetails sd ON sd.SaleID = s.SaleID
GROUP BY st.StoreType, DATEPART(QUARTER, s.SaleDate)
ORDER BY st.StoreType, Qtr;

-- Q32. Which products have never had a promotion applied?
SELECT DISTINCT p.ProductName
FROM Products p
WHERE NOT EXISTS (
    SELECT 1 FROM SalesDetails sd JOIN Sales s ON s.SaleID = sd.SaleID
    WHERE sd.ProductID = p.ProductID AND s.PromotionID IS NOT NULL
);

-- Q33. What is the average time between a customer's orders?
SELECT c.CustomerID, AVG(DaysBetween) AS AvgDaysBetweenOrders
FROM (
    SELECT s.CustomerID, DATEDIFF(DAY, LAG(s.SaleDate) OVER (PARTITION BY s.CustomerID ORDER BY s.SaleDate), s.SaleDate) AS DaysBetween
    FROM Sales s
) x JOIN Customers c ON c.CustomerID = x.CustomerID
WHERE DaysBetween IS NOT NULL
GROUP BY c.CustomerID;

-- Q34. Which stores are understaffed relative to sales volume?
SELECT st.StoreName, COUNT(DISTINCT e.EmployeeID) AS StaffCount, COUNT(DISTINCT s.SaleID) AS OrderCount
FROM Stores st
LEFT JOIN Employees e ON e.StoreID = st.StoreID
LEFT JOIN Sales s ON s.StoreID = st.StoreID
GROUP BY st.StoreName
ORDER BY OrderCount * 1.0 / NULLIF(COUNT(DISTINCT e.EmployeeID),0) DESC;

-- Q35. What is the year-over-year total revenue growth rate?
;WITH YearRev AS (
    SELECT YEAR(s.SaleDate) AS Yr, SUM(sd.Quantity*sd.UnitPriceAtSale) AS Revenue
    FROM Sales s JOIN SalesDetails sd ON sd.SaleID = s.SaleID GROUP BY YEAR(s.SaleDate)
)
SELECT Yr, Revenue,
       (Revenue - LAG(Revenue) OVER (ORDER BY Yr)) * 100.0 / LAG(Revenue) OVER (ORDER BY Yr) AS GrowthPct
FROM YearRev ORDER BY Yr;

-- Q36. Which suppliers have the highest product defect/discontinuation rate?
SELECT sup.SupplierName,
       SUM(CASE WHEN p.IsDiscontinued = 1 THEN 1 ELSE 0 END) * 100.0 / COUNT(*) AS DiscontinuedPct
FROM Suppliers sup JOIN Products p ON p.SupplierID = sup.SupplierID
GROUP BY sup.SupplierName ORDER BY DiscontinuedPct DESC;

-- Q37. What is the median order value? (approx. via PERCENTILE_CONT)
SELECT DISTINCT PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY OrderTotal) OVER () AS MedianOrderValue
FROM (SELECT SaleID, SUM(Quantity*UnitPriceAtSale) AS OrderTotal FROM SalesDetails GROUP BY SaleID) t;

-- Q38. Which customers are in the top 10% by spend (VIP tier)?
;WITH Spend AS (
    SELECT CustomerID, SUM(Quantity*UnitPriceAtSale) AS TotalSpend
    FROM Sales s JOIN SalesDetails sd ON sd.SaleID = s.SaleID GROUP BY CustomerID
)
SELECT CustomerID, TotalSpend
FROM (SELECT *, NTILE(10) OVER (ORDER BY TotalSpend DESC) AS Decile FROM Spend) t
WHERE Decile = 1;

-- Q39. How much revenue is attributable to promotional sales vs. full price?
SELECT CASE WHEN s.PromotionID IS NULL THEN 'Full Price' ELSE 'Promotional' END AS SaleType,
       SUM(sd.Quantity * sd.UnitPriceAtSale * (1 - sd.DiscountPercent/100.0)) AS Revenue
FROM Sales s JOIN SalesDetails sd ON sd.SaleID = s.SaleID
GROUP BY CASE WHEN s.PromotionID IS NULL THEN 'Full Price' ELSE 'Promotional' END;

-- Q40. Which products are overstocked (well above reorder level)?
SELECT p.ProductName, i.StoreID, i.QuantityOnHand, i.ReorderLevel
FROM Inventory i JOIN Products p ON p.ProductID = i.ProductID
WHERE i.QuantityOnHand > i.ReorderLevel * 5;

-- Q41. What is the average employee tenure by store?
SELECT st.StoreName, AVG(DATEDIFF(DAY, e.HireDate, GETDATE())) / 365.0 AS AvgTenureYears
FROM Employees e JOIN Stores st ON st.StoreID = e.StoreID
GROUP BY st.StoreName;

-- Q42. Which day of the year historically has the highest sales (e.g. Black Friday effect)?
SELECT FORMAT(s.SaleDate,'MM-dd') AS MonthDay, SUM(sd.Quantity*sd.UnitPriceAtSale) AS Revenue
FROM Sales s JOIN SalesDetails sd ON sd.SaleID = s.SaleID
GROUP BY FORMAT(s.SaleDate,'MM-dd') ORDER BY Revenue DESC;

-- Q43. What is the customer acquisition trend by region?
SELECT r.RegionName, FORMAT(c.SignupDate,'yyyy') AS SignupYear, COUNT(*) AS NewCustomers
FROM Customers c JOIN Regions r ON r.RegionID = c.RegionID
GROUP BY r.RegionName, FORMAT(c.SignupDate,'yyyy')
ORDER BY r.RegionName, SignupYear;

-- Q44. Which products have the highest profit margin percentage?
SELECT TOP 10 p.ProductName, (p.UnitPrice - p.UnitCost) * 100.0 / p.UnitPrice AS MarginPct
FROM Products p ORDER BY MarginPct DESC;

-- Q45. What is the average discount depth during peak promotional periods (Nov-Dec)?
SELECT AVG(sd.DiscountPercent) AS AvgDiscount
FROM Sales s JOIN SalesDetails sd ON sd.SaleID = s.SaleID
WHERE MONTH(s.SaleDate) IN (11,12) AND sd.DiscountPercent > 0;

-- Q46. Which customers made their first purchase and never returned (one-and-done)?
SELECT CustomerID FROM Sales GROUP BY CustomerID HAVING COUNT(DISTINCT SaleID) = 1;

-- Q47. What is the inventory turnover ratio by category?
SELECT c.CategoryName,
       SUM(sd.Quantity) * 1.0 / NULLIF(AVG(i.QuantityOnHand),0) AS TurnoverRatio
FROM SalesDetails sd
JOIN Products p ON p.ProductID = sd.ProductID
JOIN Categories c ON c.CategoryID = p.CategoryID
JOIN Inventory i ON i.ProductID = p.ProductID
GROUP BY c.CategoryName ORDER BY TurnoverRatio DESC;

-- Q48. Which stores rely most heavily on promotional sales (discount dependency)?
SELECT st.StoreName,
       SUM(CASE WHEN s.PromotionID IS NOT NULL THEN 1 ELSE 0 END) * 100.0 / COUNT(*) AS PctPromoOrders
FROM Sales s JOIN Stores st ON st.StoreID = s.StoreID
GROUP BY st.StoreName ORDER BY PctPromoOrders DESC;

-- Q49. What is the average number of distinct products purchased per customer?
SELECT AVG(DistinctProducts * 1.0) AS AvgDistinctProductsPerCustomer
FROM (
    SELECT s.CustomerID, COUNT(DISTINCT sd.ProductID) AS DistinctProducts
    FROM Sales s JOIN SalesDetails sd ON sd.SaleID = s.SaleID
    GROUP BY s.CustomerID
) t;

-- Q50. What is total revenue trend indexed to the first year (growth index)?
;WITH YearRev AS (
    SELECT YEAR(s.SaleDate) AS Yr, SUM(sd.Quantity*sd.UnitPriceAtSale) AS Revenue
    FROM Sales s JOIN SalesDetails sd ON sd.SaleID = s.SaleID GROUP BY YEAR(s.SaleDate)
)
SELECT Yr, Revenue,
       Revenue * 100.0 / FIRST_VALUE(Revenue) OVER (ORDER BY Yr) AS IndexVsBaseYear
FROM YearRev ORDER BY Yr;
GO
