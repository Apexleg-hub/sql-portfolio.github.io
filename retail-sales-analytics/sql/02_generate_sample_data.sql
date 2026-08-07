/* ============================================================
   RETAIL SALES ANALYTICS
   02_generate_sample_data.sql
   Purpose : Populate the schema with realistic, set-based
             synthetic data (no external files required).
             ~1,000 customers | ~500 products | 10,000+ sales
             spanning 3 years, multiple stores/regions/payments.
   ============================================================ */
USE RetailSalesAnalytics;
GO

/* ---------- Helper: a numbers table for set-based generation ---------- */
IF OBJECT_ID('tempdb..#Numbers') IS NOT NULL DROP TABLE #Numbers;
SELECT TOP (20000) IDENTITY(INT,1,1) AS N
INTO #Numbers
FROM sys.all_objects a CROSS JOIN sys.all_objects b;

/* ---------- Regions ---------- */
INSERT INTO Regions (RegionName, Country) VALUES
('Northeast','USA'), ('Southeast','USA'), ('Midwest','USA'),
('Southwest','USA'), ('West','USA'), ('Pacific Northwest','USA');

/* ---------- Stores ---------- */
INSERT INTO Stores (StoreName, StoreType, RegionID, OpenDate, IsActive)
SELECT
    'Store #' + CAST(N AS NVARCHAR(5)),
    CASE WHEN N % 5 = 0 THEN 'Online' ELSE 'Physical' END,
    ((N - 1) % 6) + 1,
    DATEADD(DAY, -(N * 37), '2024-01-01'),
    1
FROM #Numbers WHERE N <= 25;

/* ---------- Suppliers ---------- */
INSERT INTO Suppliers (SupplierName, ContactEmail, Country)
SELECT 'Supplier ' + CAST(N AS NVARCHAR(5)),
       'contact' + CAST(N AS NVARCHAR(5)) + '@supplier.com',
       CASE N % 4 WHEN 0 THEN 'USA' WHEN 1 THEN 'China' WHEN 2 THEN 'Vietnam' ELSE 'Mexico' END
FROM #Numbers WHERE N <= 40;

/* ---------- Brands ---------- */
INSERT INTO Brands (BrandName)
SELECT 'Brand ' + CAST(N AS NVARCHAR(5)) FROM #Numbers WHERE N <= 30;

/* ---------- Categories (with a few parent/child pairs) ---------- */
INSERT INTO Categories (CategoryName, ParentCategoryID) VALUES
('Electronics', NULL), ('Apparel', NULL), ('Home & Kitchen', NULL),
('Sports & Outdoors', NULL), ('Beauty & Personal Care', NULL),
('Toys & Games', NULL), ('Groceries', NULL), ('Office Supplies', NULL);

INSERT INTO Categories (CategoryName, ParentCategoryID) VALUES
('Mobile Phones', 1), ('Laptops', 1), ('Men''s Clothing', 2), ('Women''s Clothing', 2);

/* ---------- Products (~500) ---------- */
INSERT INTO Products (ProductName, CategoryID, BrandID, SupplierID, UnitCost, UnitPrice, IsDiscontinued, CreatedDate)
SELECT
    'Product ' + CAST(N AS NVARCHAR(6)),
    ((N - 1) % 12) + 1,
    ((N - 1) % 30) + 1,
    ((N - 1) % 40) + 1,
    CAST(5 + (N % 180) AS DECIMAL(10,2)),
    CAST((5 + (N % 180)) * (1.3 + (N % 5) * 0.1) AS DECIMAL(10,2)),
    CASE WHEN N % 47 = 0 THEN 1 ELSE 0 END,
    DATEADD(DAY, -(N * 5), '2024-06-01')
FROM #Numbers WHERE N <= 500;

/* ---------- Customers (~1,000) ---------- */
INSERT INTO Customers (FirstName, LastName, Email, Phone, DateOfBirth, Gender, RegionID, SignupDate, IsActive)
SELECT
    'FirstName' + CAST(N AS NVARCHAR(6)),
    'LastName' + CAST(N AS NVARCHAR(6)),
    'customer' + CAST(N AS NVARCHAR(6)) + '@email.com',
    '555-' + RIGHT('0000' + CAST(N AS NVARCHAR(4)), 4),
    DATEADD(YEAR, -(18 + (N % 50)), DATEADD(DAY, -(N % 365), '2024-01-01')),
    CASE WHEN N % 2 = 0 THEN 'M' ELSE 'F' END,
    ((N - 1) % 6) + 1,
    DATEADD(DAY, -(N % 1000), '2024-01-01'),
    CASE WHEN N % 25 = 0 THEN 0 ELSE 1 END
FROM #Numbers WHERE N <= 1000;

/* ---------- Employees (~120, with managers) ---------- */
INSERT INTO Employees (FirstName, LastName, StoreID, JobTitle, HireDate, ManagerID, IsActive)
SELECT
    'EmpFirst' + CAST(N AS NVARCHAR(5)),
    'EmpLast' + CAST(N AS NVARCHAR(5)),
    ((N - 1) % 25) + 1,
    CASE WHEN N % 10 = 0 THEN 'Store Manager' ELSE 'Sales Associate' END,
    DATEADD(DAY, -(N * 20), '2023-01-01'),
    NULL,
    1
FROM #Numbers WHERE N <= 120;

-- Assign non-managers to a manager within the same store
UPDATE e
SET ManagerID = m.EmployeeID
FROM Employees e
JOIN Employees m ON m.StoreID = e.StoreID AND m.JobTitle = 'Store Manager' AND m.EmployeeID <> e.EmployeeID
WHERE e.JobTitle = 'Sales Associate';

/* ---------- Promotions ---------- */
INSERT INTO Promotions (PromotionName, DiscountPercent, StartDate, EndDate) VALUES
('New Year Sale', 15, '2023-01-01', '2023-01-15'),
('Spring Clearance', 10, '2023-04-01', '2023-04-20'),
('Summer Blowout', 20, '2023-07-01', '2023-07-31'),
('Back to School', 12, '2023-08-15', '2023-09-05'),
('Black Friday', 30, '2023-11-24', '2023-11-27'),
('Holiday Season', 18, '2023-12-10', '2023-12-31'),
('Spring Clearance 2024', 10, '2024-04-01', '2024-04-20'),
('Summer Blowout 2024', 22, '2024-07-01', '2024-07-31'),
('Black Friday 2024', 30, '2024-11-29', '2024-12-02');

/* ---------- Inventory (one row per product/store) ---------- */
INSERT INTO Inventory (ProductID, StoreID, QuantityOnHand, ReorderLevel, LastRestockDate)
SELECT p.ProductID, s.StoreID,
       ABS(CHECKSUM(NEWID())) % 500,
       20 + (p.ProductID % 15),
       DATEADD(DAY, -(ABS(CHECKSUM(NEWID())) % 60), '2024-06-01')
FROM Products p
CROSS JOIN Stores s
WHERE s.StoreID <= 10;   -- limit combinations to keep the set manageable

/* ---------- Sales header (~12,000 orders across 3 years) ---------- */
INSERT INTO Sales (CustomerID, StoreID, EmployeeID, PromotionID, SaleDate, PaymentMethod, OrderStatus)
SELECT
    ((N - 1) % 1000) + 1,
    ((N - 1) % 25) + 1,
    ((N - 1) % 120) + 1,
    CASE WHEN N % 8 = 0 THEN ((N - 1) % 9) + 1 ELSE NULL END,
    DATEADD(MINUTE, (N * 17) % 1440,
        DATEADD(DAY, -(N % 1095), '2024-12-31')),   -- spread over ~3 years
    CASE N % 5
        WHEN 0 THEN 'Credit Card' WHEN 1 THEN 'Debit Card'
        WHEN 2 THEN 'Cash' WHEN 3 THEN 'Gift Card' ELSE 'Online Wallet' END,
    CASE WHEN N % 30 = 0 THEN 'Returned' WHEN N % 55 = 0 THEN 'Cancelled' ELSE 'Completed' END
FROM #Numbers WHERE N <= 12000;

/* ---------- Sales line items (1-4 items per order) ---------- */
INSERT INTO SalesDetails (SaleID, ProductID, Quantity, UnitPriceAtSale, DiscountPercent)
SELECT
    s.SaleID,
    ((s.SaleID + x.LineNo * 37) % 500) + 1,
    1 + ((s.SaleID + x.LineNo) % 4),
    p.UnitPrice,
    CASE WHEN s.PromotionID IS NOT NULL THEN pr.DiscountPercent ELSE 0 END
FROM Sales s
CROSS APPLY (SELECT TOP (1 + (s.SaleID % 4)) N AS LineNo FROM #Numbers ORDER BY N) x
JOIN Products p ON p.ProductID = ((s.SaleID + x.LineNo * 37) % 500) + 1
LEFT JOIN Promotions pr ON pr.PromotionID = s.PromotionID;

/* ---------- Payments (one per completed/returned sale) ---------- */
INSERT INTO Payments (SaleID, AmountPaid, PaymentDate, TransactionRef)
SELECT
    s.SaleID,
    ROUND(t.LineTotal, 2),
    s.SaleDate,
    'TXN-' + CAST(s.SaleID AS NVARCHAR(10))
FROM Sales s
CROSS APPLY (
    SELECT SUM(sd.Quantity * sd.UnitPriceAtSale * (1 - sd.DiscountPercent / 100.0)) AS LineTotal
    FROM SalesDetails sd WHERE sd.SaleID = s.SaleID
) t
WHERE s.OrderStatus <> 'Cancelled';

DROP TABLE #Numbers;
GO

PRINT 'Sample data generation complete.';
