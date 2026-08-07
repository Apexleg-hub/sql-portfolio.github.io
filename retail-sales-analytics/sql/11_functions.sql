/* ============================================================
   11_functions.sql
   Purpose: Scalar and table-valued functions
   ============================================================ */
USE RetailSalesAnalytics;
GO

-- Scalar: profit for a given quantity/price/cost
CREATE OR ALTER FUNCTION fn_CalculateProfit
(
    @Quantity INT,
    @UnitPrice DECIMAL(10,2),
    @UnitCost DECIMAL(10,2)
)
RETURNS DECIMAL(12,2)
AS
BEGIN
    RETURN @Quantity * (@UnitPrice - @UnitCost);
END
GO

-- Scalar: apply a discount to a price
CREATE OR ALTER FUNCTION fn_ApplyDiscount
(
    @Price DECIMAL(10,2),
    @DiscountPercent DECIMAL(5,2)
)
RETURNS DECIMAL(10,2)
AS
BEGIN
    RETURN ROUND(@Price * (1 - @DiscountPercent / 100.0), 2);
END
GO

-- Scalar: compute a customer's current age
CREATE OR ALTER FUNCTION fn_CustomerAge
(
    @DateOfBirth DATE
)
RETURNS INT
AS
BEGIN
    RETURN DATEDIFF(YEAR, @DateOfBirth, GETDATE())
        - CASE WHEN (MONTH(@DateOfBirth) > MONTH(GETDATE()))
                 OR (MONTH(@DateOfBirth) = MONTH(GETDATE()) AND DAY(@DateOfBirth) > DAY(GETDATE()))
               THEN 1 ELSE 0 END;
END
GO

-- Table-valued: total revenue for a given product across all sales
CREATE OR ALTER FUNCTION fn_RevenueByProduct
(
    @ProductID INT
)
RETURNS TABLE
AS
RETURN
(
    SELECT sd.ProductID,
           SUM(sd.Quantity) AS TotalUnitsSold,
           SUM(sd.Quantity * sd.UnitPriceAtSale * (1 - sd.DiscountPercent/100.0)) AS TotalRevenue
    FROM SalesDetails sd
    WHERE sd.ProductID = @ProductID
    GROUP BY sd.ProductID
);
GO

-- Table-valued: current inventory status for a given store
CREATE OR ALTER FUNCTION fn_InventoryStatusByStore
(
    @StoreID INT
)
RETURNS TABLE
AS
RETURN
(
    SELECT p.ProductName, i.QuantityOnHand, i.ReorderLevel,
           CASE WHEN i.QuantityOnHand < i.ReorderLevel THEN 'Reorder Needed' ELSE 'OK' END AS Status
    FROM Inventory i
    JOIN Products p ON p.ProductID = i.ProductID
    WHERE i.StoreID = @StoreID
);
GO
