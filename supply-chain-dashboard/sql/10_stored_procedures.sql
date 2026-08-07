/* ============================================================================
   Supply Chain Performance Dashboard
   Script 10: Stored Procedures
   ============================================================================ */

USE SupplyChainDB;
GO

CREATE OR ALTER PROCEDURE inv.usp_InventoryReorderReport
    @WarehouseID INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT p.ProductCode, p.ProductName, w.WarehouseName,
           i.QuantityOnHand, p.ReorderPoint, p.ReorderQuantity
    FROM inv.Inventory i
    JOIN inv.Products p ON p.ProductID = i.ProductID
    JOIN inv.Warehouses w ON w.WarehouseID = i.WarehouseID
    WHERE i.QuantityOnHand <= p.ReorderPoint
      AND (@WarehouseID IS NULL OR i.WarehouseID = @WarehouseID)
    ORDER BY i.QuantityOnHand ASC;
END
GO

CREATE OR ALTER PROCEDURE proc.usp_SupplierPerformanceReport
    @MinOrderCount INT = 5
AS
BEGIN
    SET NOCOUNT ON;
    SELECT * FROM proc.vw_SupplierPerformance
    WHERE TotalOrders >= @MinOrderCount
    ORDER BY OnTimePct DESC, AvgLeadTimeDays ASC;
END
GO

CREATE OR ALTER PROCEDURE logi.usp_MonthlyShipmentReport
    @Year INT,
    @Month INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT * FROM logi.vw_ShipmentDashboard
    WHERE YEAR(ShipDate) = @Year AND MONTH(ShipDate) = @Month
    ORDER BY ShipDate;
END
GO

CREATE OR ALTER PROCEDURE inv.usp_WarehouseUtilizationReport
AS
BEGIN
    SET NOCOUNT ON;
    SELECT * FROM inv.vw_WarehousePerformance
    ORDER BY UtilizationPct DESC;
END
GO

CREATE OR ALTER PROCEDURE proc.usp_PurchaseOrderSummary
    @StartDate DATE,
    @EndDate DATE
AS
BEGIN
    SET NOCOUNT ON;
    SELECT po.PurchaseOrderID, s.SupplierName, w.WarehouseName,
           po.OrderDate, po.ExpectedDate, po.ReceivedDate, po.Status,
           SUM(pod.QuantityOrdered * pod.UnitCost) AS OrderValue
    FROM proc.PurchaseOrders po
    JOIN proc.Suppliers s ON s.SupplierID = po.SupplierID
    JOIN inv.Warehouses w ON w.WarehouseID = po.WarehouseID
    JOIN proc.PurchaseOrderDetails pod ON pod.PurchaseOrderID = po.PurchaseOrderID
    WHERE po.OrderDate BETWEEN @StartDate AND @EndDate
    GROUP BY po.PurchaseOrderID, s.SupplierName, w.WarehouseName,
             po.OrderDate, po.ExpectedDate, po.ReceivedDate, po.Status
    ORDER BY po.OrderDate DESC;
END
GO

CREATE OR ALTER PROCEDURE sales.usp_CustomerOrderTracking
    @CustomerID INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT co.CustomerOrderID, co.OrderDate, co.RequiredDate, co.ShippedDate, co.Status,
           p.ProductCode, cod.QuantityOrdered, cod.QuantityShipped, cod.UnitPrice
    FROM sales.CustomerOrders co
    JOIN sales.CustomerOrderDetails cod ON cod.CustomerOrderID = co.CustomerOrderID
    JOIN inv.Products p ON p.ProductID = cod.ProductID
    WHERE co.CustomerID = @CustomerID
    ORDER BY co.OrderDate DESC;
END
GO

CREATE OR ALTER PROCEDURE inv.usp_ProductAvailabilityLookup
    @ProductCode VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT w.WarehouseName, i.QuantityOnHand, p.ReorderPoint,
           CASE WHEN i.QuantityOnHand <= p.ReorderPoint THEN 'REORDER NEEDED' ELSE 'OK' END AS StockStatus
    FROM inv.Products p
    JOIN inv.Inventory i ON i.ProductID = p.ProductID
    JOIN inv.Warehouses w ON w.WarehouseID = i.WarehouseID
    WHERE p.ProductCode = @ProductCode
    ORDER BY i.QuantityOnHand DESC;
END
GO

PRINT '7 stored procedures created.';
GO

/* ---------------------------- Example usage ----------------------------
   EXEC inv.usp_InventoryReorderReport @WarehouseID = NULL;
   EXEC proc.usp_SupplierPerformanceReport @MinOrderCount = 10;
   EXEC logi.usp_MonthlyShipmentReport @Year = 2025, @Month = 6;
   EXEC inv.usp_WarehouseUtilizationReport;
   EXEC proc.usp_PurchaseOrderSummary @StartDate = '2025-01-01', @EndDate = '2025-06-30';
   EXEC sales.usp_CustomerOrderTracking @CustomerID = 1;
   EXEC inv.usp_ProductAvailabilityLookup @ProductCode = 'SKU-00001';
   -------------------------------------------------------------------------- */
GO
