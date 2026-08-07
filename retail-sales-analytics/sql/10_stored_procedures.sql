/* ============================================================
   10_stored_procedures.sql
   Purpose: Reusable stored procedures for common operations
   ============================================================ */
USE RetailSalesAnalytics;
GO

CREATE OR ALTER PROCEDURE usp_MonthlySalesReport
    @Year INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT FORMAT(s.SaleDate,'yyyy-MM') AS SaleMonth,
           COUNT(DISTINCT s.SaleID) AS Orders,
           SUM(sd.Quantity * sd.UnitPriceAtSale * (1 - sd.DiscountPercent/100.0)) AS Revenue
    FROM Sales s JOIN SalesDetails sd ON sd.SaleID = s.SaleID
    WHERE YEAR(s.SaleDate) = @Year AND s.OrderStatus = 'Completed'
    GROUP BY FORMAT(s.SaleDate,'yyyy-MM')
    ORDER BY SaleMonth;
END
GO

CREATE OR ALTER PROCEDURE usp_CustomerLookup
    @SearchTerm NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT CustomerID, FirstName, LastName, Email, Phone
    FROM Customers
    WHERE FirstName LIKE '%' + @SearchTerm + '%'
       OR LastName  LIKE '%' + @SearchTerm + '%'
       OR Email     LIKE '%' + @SearchTerm + '%';
END
GO

CREATE OR ALTER PROCEDURE usp_ProductSearch
    @Keyword NVARCHAR(100) = NULL,
    @CategoryID INT = NULL,
    @MaxPrice DECIMAL(10,2) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ProductID, ProductName, CategoryID, UnitPrice
    FROM Products
    WHERE (@Keyword IS NULL OR ProductName LIKE '%' + @Keyword + '%')
      AND (@CategoryID IS NULL OR CategoryID = @CategoryID)
      AND (@MaxPrice IS NULL OR UnitPrice <= @MaxPrice)
      AND IsDiscontinued = 0;
END
GO

CREATE OR ALTER PROCEDURE usp_UpdateInventory
    @ProductID INT,
    @StoreID INT,
    @QuantityChange INT     -- positive = restock, negative = deduction
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;

        UPDATE Inventory
        SET QuantityOnHand = QuantityOnHand + @QuantityChange,
            LastRestockDate = CASE WHEN @QuantityChange > 0 THEN GETDATE() ELSE LastRestockDate END
        WHERE ProductID = @ProductID AND StoreID = @StoreID;

        IF @@ROWCOUNT = 0
            THROW 51000, 'No matching inventory record found for that product/store.', 1;

        IF EXISTS (SELECT 1 FROM Inventory WHERE ProductID = @ProductID AND StoreID = @StoreID AND QuantityOnHand < 0)
            THROW 51001, 'Inventory update would result in a negative quantity.', 1;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE usp_SalesByDateRange
    @StartDate DATE,
    @EndDate DATE
AS
BEGIN
    SET NOCOUNT ON;
    SELECT s.SaleID, s.SaleDate, st.StoreName, c.FirstName + ' ' + c.LastName AS Customer,
           SUM(sd.Quantity * sd.UnitPriceAtSale * (1 - sd.DiscountPercent/100.0)) AS OrderRevenue
    FROM Sales s
    JOIN Stores st ON st.StoreID = s.StoreID
    JOIN Customers c ON c.CustomerID = s.CustomerID
    JOIN SalesDetails sd ON sd.SaleID = s.SaleID
    WHERE s.SaleDate BETWEEN @StartDate AND @EndDate
    GROUP BY s.SaleID, s.SaleDate, st.StoreName, c.FirstName, c.LastName
    ORDER BY s.SaleDate;
END
GO

CREATE OR ALTER PROCEDURE usp_TopSellingProducts
    @TopN INT = 10,
    @StartDate DATE = NULL,
    @EndDate DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP (@TopN) p.ProductName,
           SUM(sd.Quantity) AS UnitsSold,
           SUM(sd.Quantity * sd.UnitPriceAtSale) AS Revenue
    FROM SalesDetails sd
    JOIN Sales s ON s.SaleID = sd.SaleID
    JOIN Products p ON p.ProductID = sd.ProductID
    WHERE (@StartDate IS NULL OR s.SaleDate >= @StartDate)
      AND (@EndDate IS NULL OR s.SaleDate <= @EndDate)
    GROUP BY p.ProductName
    ORDER BY Revenue DESC;
END
GO
