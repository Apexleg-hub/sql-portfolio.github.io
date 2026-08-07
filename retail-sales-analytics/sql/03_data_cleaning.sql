/* ============================================================
   03_data_cleaning.sql
   Purpose: Standard data-quality checks and cleaning routines
   ============================================================ */
USE RetailSalesAnalytics;
GO

-- 1. Find duplicate customers by email
SELECT Email, COUNT(*) AS DupeCount
FROM Customers
GROUP BY Email
HAVING COUNT(*) > 1;

-- 2. Remove duplicate SalesDetails rows (same Sale/Product/Qty/Price), keep lowest ID
;WITH Dupes AS (
    SELECT SalesDetailID,
           ROW_NUMBER() OVER (
               PARTITION BY SaleID, ProductID, Quantity, UnitPriceAtSale
               ORDER BY SalesDetailID
           ) AS rn
    FROM SalesDetails
)
DELETE FROM Dupes WHERE rn > 1;

-- 3. Handle NULL phone numbers (default placeholder)
UPDATE Customers
SET Phone = 'N/A'
WHERE Phone IS NULL;

-- 4. Standardize text casing (e.g., store names, category names)
UPDATE Categories
SET CategoryName = UPPER(LEFT(CategoryName,1)) + LOWER(SUBSTRING(CategoryName,2,LEN(CategoryName)));

-- 5. Validate dates: sales dated in the future or before the company existed
SELECT * FROM Sales
WHERE SaleDate > GETDATE() OR SaleDate < '2022-01-01';

-- 6. Identify invalid prices (cost greater than price = a loss-making product)
SELECT ProductID, ProductName, UnitCost, UnitPrice
FROM Products
WHERE UnitCost > UnitPrice;

-- 7. Identify negative or zero quantities (data entry errors)
SELECT * FROM SalesDetails WHERE Quantity <= 0;

-- 8. Trim stray whitespace across text columns
UPDATE Customers
SET FirstName = LTRIM(RTRIM(FirstName)),
    LastName  = LTRIM(RTRIM(LastName));

-- 9. Flag orphaned SalesDetails (should be prevented by FK, useful as a health check)
SELECT sd.*
FROM SalesDetails sd
LEFT JOIN Sales s ON s.SaleID = sd.SaleID
WHERE s.SaleID IS NULL;

-- 10. Correct inconsistent payment method casing/spelling
UPDATE Sales
SET PaymentMethod = 'Credit Card'
WHERE PaymentMethod IN ('credit card','CREDITCARD','Credit-Card');

-- 11. Identify customers with an impossible date of birth (younger than 13, older than 100)
SELECT CustomerID, DateOfBirth
FROM Customers
WHERE DATEDIFF(YEAR, DateOfBirth, GETDATE()) < 13
   OR DATEDIFF(YEAR, DateOfBirth, GETDATE()) > 100;

-- 12. Deduplicate inventory rows for the same product/store pair, keep the most recent restock
;WITH InvDupes AS (
    SELECT InventoryID,
           ROW_NUMBER() OVER (
               PARTITION BY ProductID, StoreID
               ORDER BY LastRestockDate DESC
           ) AS rn
    FROM Inventory
)
DELETE FROM InvDupes WHERE rn > 1;
GO
