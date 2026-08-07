/* ============================================================================
   Supply Chain Performance Dashboard
   Script 11: User-Defined Functions
   ============================================================================ */

USE SupplyChainDB;
GO

CREATE OR ALTER FUNCTION inv.fn_InventoryValue (@WarehouseID INT)
RETURNS DECIMAL(18,2)
AS
BEGIN
    DECLARE @Value DECIMAL(18,2);
    SELECT @Value = SUM(i.QuantityOnHand * p.UnitCost)
    FROM inv.Inventory i
    JOIN inv.Products p ON p.ProductID = i.ProductID
    WHERE i.WarehouseID = @WarehouseID;
    RETURN ISNULL(@Value, 0);
END
GO

CREATE OR ALTER FUNCTION logi.fn_FreightCost (@RouteID INT, @ProposedShipDate DATE)
RETURNS DECIMAL(10,2)
AS
BEGIN
    DECLARE @Cost DECIMAL(10,2);
    SELECT @Cost = StandardCost FROM logi.TransportationRoutes WHERE RouteID = @RouteID;
    RETURN ISNULL(@Cost, 0);
END
GO

CREATE OR ALTER FUNCTION proc.fn_SupplierLeadTime (@SupplierID INT)
RETURNS DECIMAL(6,2)
AS
BEGIN
    DECLARE @AvgLeadTime DECIMAL(6,2);
    SELECT @AvgLeadTime = AVG(CAST(DATEDIFF(DAY, OrderDate, ReceivedDate) AS DECIMAL(6,2)))
    FROM proc.PurchaseOrders
    WHERE SupplierID = @SupplierID AND ReceivedDate IS NOT NULL;
    RETURN ISNULL(@AvgLeadTime, 0);
END
GO

CREATE OR ALTER FUNCTION inv.fn_ProductMargin (@ProductID INT)
RETURNS DECIMAL(6,2)
AS
BEGIN
    DECLARE @Margin DECIMAL(6,2);
    SELECT @Margin = CASE WHEN UnitPrice = 0 THEN 0
                          ELSE CAST(100.0 * (UnitPrice - UnitCost) / UnitPrice AS DECIMAL(6,2)) END
    FROM inv.Products WHERE ProductID = @ProductID;
    RETURN ISNULL(@Margin, 0);
END
GO

CREATE OR ALTER FUNCTION sales.fn_OrderFulfillmentRate (@CustomerOrderID INT)
RETURNS DECIMAL(5,2)
AS
BEGIN
    DECLARE @Rate DECIMAL(5,2);
    SELECT @Rate = CAST(100.0 * SUM(QuantityShipped) / NULLIF(SUM(QuantityOrdered), 0) AS DECIMAL(5,2))
    FROM sales.CustomerOrderDetails
    WHERE CustomerOrderID = @CustomerOrderID;
    RETURN ISNULL(@Rate, 0);
END
GO

CREATE OR ALTER FUNCTION inv.fn_WarehouseCapacityUtilization (@WarehouseID INT)
RETURNS DECIMAL(5,2)
AS
BEGIN
    DECLARE @UtilizationPct DECIMAL(5,2);
    SELECT @UtilizationPct = CAST(100.0 * SUM(i.QuantityOnHand) / w.CapacityUnits AS DECIMAL(5,2))
    FROM inv.Warehouses w
    JOIN inv.Inventory i ON i.WarehouseID = w.WarehouseID
    WHERE w.WarehouseID = @WarehouseID
    GROUP BY w.CapacityUnits;
    RETURN ISNULL(@UtilizationPct, 0);
END
GO

PRINT '6 user-defined functions created.';
GO

/* ---------------------------- Example usage ----------------------------
   SELECT inv.fn_InventoryValue(1) AS InventoryValueForWarehouse1;
   SELECT proc.fn_SupplierLeadTime(1) AS AvgLeadTimeDaysForSupplier1;
   SELECT inv.fn_ProductMargin(1) AS MarginPctForProduct1;
   -------------------------------------------------------------------------- */
GO
