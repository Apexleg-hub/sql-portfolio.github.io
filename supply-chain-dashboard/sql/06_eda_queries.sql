/* ============================================================================
   Supply Chain Performance Dashboard
   Script 06: Exploratory Data Analysis (EDA)
   ============================================================================ */

USE SupplyChainDB;
GO

-- 1. Total inventory value across the network
SELECT SUM(i.QuantityOnHand * p.UnitCost) AS TotalInventoryValue
FROM inv.Inventory i
JOIN inv.Products p ON p.ProductID = i.ProductID;
GO

-- 2. Total purchase orders and total spend by year
SELECT YEAR(OrderDate) AS OrderYear, COUNT(*) AS TotalOrders,
       SUM(pod.QuantityOrdered * pod.UnitCost) AS TotalSpend
FROM proc.PurchaseOrders po
JOIN proc.PurchaseOrderDetails pod ON pod.PurchaseOrderID = po.PurchaseOrderID
GROUP BY YEAR(OrderDate)
ORDER BY OrderYear;
GO

-- 3. Inventory turnover ratio (COGS from customer orders / average inventory value)
;WITH COGS AS (
    SELECT SUM(cod.QuantityShipped * p.UnitCost) AS TotalCOGS
    FROM sales.CustomerOrderDetails cod
    JOIN inv.Products p ON p.ProductID = cod.ProductID
),
AvgInv AS (
    SELECT AVG(i.QuantityOnHand * p.UnitCost) AS AvgInventoryValue
    FROM inv.Inventory i
    JOIN inv.Products p ON p.ProductID = i.ProductID
)
SELECT c.TotalCOGS, a.AvgInventoryValue,
       CAST(c.TotalCOGS / NULLIF(a.AvgInventoryValue, 0) AS DECIMAL(10,2)) AS InventoryTurnoverRatio
FROM COGS c CROSS JOIN AvgInv a;
GO

-- 4. Stock availability: percentage of products currently at or below reorder point
SELECT
    COUNT(DISTINCT p.ProductID) AS TotalActiveProducts,
    SUM(CASE WHEN sub.TotalOnHand <= p.ReorderPoint THEN 1 ELSE 0 END) AS ProductsAtOrBelowReorder,
    CAST(100.0 * SUM(CASE WHEN sub.TotalOnHand <= p.ReorderPoint THEN 1 ELSE 0 END)
         / COUNT(DISTINCT p.ProductID) AS DECIMAL(5,2)) AS PctAtRisk
FROM inv.Products p
JOIN (SELECT ProductID, SUM(QuantityOnHand) AS TotalOnHand FROM inv.Inventory GROUP BY ProductID) sub
    ON sub.ProductID = p.ProductID
WHERE p.IsDiscontinued = 0;
GO

-- 5. Warehouse utilization percentage
SELECT w.WarehouseID, w.WarehouseName, w.CapacityUnits,
       SUM(i.QuantityOnHand) AS UnitsStored,
       CAST(100.0 * SUM(i.QuantityOnHand) / w.CapacityUnits AS DECIMAL(5,2)) AS UtilizationPct
FROM inv.Warehouses w
JOIN inv.Inventory i ON i.WarehouseID = w.WarehouseID
GROUP BY w.WarehouseID, w.WarehouseName, w.CapacityUnits
ORDER BY UtilizationPct DESC;
GO

-- 6. Order fulfillment rate (quantity shipped vs quantity ordered)
SELECT
    CAST(100.0 * SUM(QuantityShipped) / NULLIF(SUM(QuantityOrdered), 0) AS DECIMAL(5,2)) AS FulfillmentRatePct
FROM sales.CustomerOrderDetails;
GO

-- 7. Delivery performance: percentage of shipments delivered on or before expected arrival
SELECT
    COUNT(*) AS TotalDeliveredShipments,
    SUM(CASE WHEN ActualArrival <= ExpectedArrival THEN 1 ELSE 0 END) AS OnTimeShipments,
    CAST(100.0 * SUM(CASE WHEN ActualArrival <= ExpectedArrival THEN 1 ELSE 0 END)
         / COUNT(*) AS DECIMAL(5,2)) AS OnTimeDeliveryPct
FROM logi.Shipments
WHERE ActualArrival IS NOT NULL;
GO

-- 8. Supplier performance overview: average lead time and on-time percentage
SELECT s.SupplierID, s.SupplierName,
       AVG(DATEDIFF(DAY, po.OrderDate, po.ReceivedDate)) AS AvgLeadTimeDays,
       CAST(100.0 * SUM(CASE WHEN po.ReceivedDate <= po.ExpectedDate THEN 1 ELSE 0 END)
            / COUNT(*) AS DECIMAL(5,2)) AS OnTimePct
FROM proc.Suppliers s
JOIN proc.PurchaseOrders po ON po.SupplierID = s.SupplierID AND po.ReceivedDate IS NOT NULL
GROUP BY s.SupplierID, s.SupplierName
ORDER BY OnTimePct DESC;
GO

-- 9. Transportation cost by carrier
SELECT c.CarrierName, COUNT(s.ShipmentID) AS ShipmentCount,
       SUM(s.FreightCost) AS TotalFreightCost,
       CAST(AVG(s.FreightCost) AS DECIMAL(10,2)) AS AvgFreightCost
FROM logi.Shipments s
JOIN logi.TransportationRoutes r ON r.RouteID = s.RouteID
JOIN logi.Carriers c ON c.CarrierID = r.CarrierID
GROUP BY c.CarrierName
ORDER BY TotalFreightCost DESC;
GO

-- 10. Total logistics cost trend by month
SELECT DATEFROMPARTS(YEAR(ShipDate), MONTH(ShipDate), 1) AS ShipMonth,
       SUM(FreightCost) AS MonthlyFreightCost
FROM logi.Shipments
GROUP BY DATEFROMPARTS(YEAR(ShipDate), MONTH(ShipDate), 1)
ORDER BY ShipMonth;
GO

-- 11. Average supplier lead time overall
SELECT AVG(DATEDIFF(DAY, OrderDate, ReceivedDate)) AS AvgLeadTimeDays
FROM proc.PurchaseOrders
WHERE ReceivedDate IS NOT NULL;
GO

-- 12. Customer demand trend by month
SELECT DATEFROMPARTS(YEAR(OrderDate), MONTH(OrderDate), 1) AS OrderMonth,
       COUNT(*) AS OrderCount,
       SUM(cod.QuantityOrdered * cod.UnitPrice) AS Revenue
FROM sales.CustomerOrders co
JOIN sales.CustomerOrderDetails cod ON cod.CustomerOrderID = co.CustomerOrderID
GROUP BY DATEFROMPARTS(YEAR(OrderDate), MONTH(OrderDate), 1)
ORDER BY OrderMonth;
GO

-- 13. Product movement: top 20 fastest-moving products by shipped quantity
SELECT TOP 20 p.ProductCode, p.ProductName, SUM(cod.QuantityShipped) AS TotalUnitsShipped
FROM sales.CustomerOrderDetails cod
JOIN inv.Products p ON p.ProductID = cod.ProductID
GROUP BY p.ProductCode, p.ProductName
ORDER BY TotalUnitsShipped DESC;
GO

-- 14. Inventory aging: days since last movement, bucketed
SELECT
    CASE
        WHEN DATEDIFF(DAY, LastMovementDate, GETDATE()) <= 30 THEN '0-30 days'
        WHEN DATEDIFF(DAY, LastMovementDate, GETDATE()) <= 90 THEN '31-90 days'
        WHEN DATEDIFF(DAY, LastMovementDate, GETDATE()) <= 180 THEN '91-180 days'
        ELSE '180+ days'
    END AS AgingBucket,
    COUNT(*) AS SKUCount,
    SUM(QuantityOnHand) AS TotalUnits
FROM inv.Inventory
WHERE LastMovementDate IS NOT NULL
GROUP BY
    CASE
        WHEN DATEDIFF(DAY, LastMovementDate, GETDATE()) <= 30 THEN '0-30 days'
        WHEN DATEDIFF(DAY, LastMovementDate, GETDATE()) <= 90 THEN '31-90 days'
        WHEN DATEDIFF(DAY, LastMovementDate, GETDATE()) <= 180 THEN '91-180 days'
        ELSE '180+ days'
    END;
GO

-- 15. Return rate by product category
SELECT pc.CategoryName,
       SUM(r.QuantityReturned) AS TotalReturned,
       SUM(cod.QuantityShipped) AS TotalShipped,
       CAST(100.0 * SUM(r.QuantityReturned) / NULLIF(SUM(cod.QuantityShipped), 0) AS DECIMAL(5,2)) AS ReturnRatePct
FROM sales.CustomerOrderDetails cod
JOIN inv.Products p ON p.ProductID = cod.ProductID
JOIN inv.ProductCategories pc ON pc.CategoryID = p.CategoryID
LEFT JOIN sales.Returns r ON r.CustomerOrderDetailID = cod.CustomerOrderDetailID
GROUP BY pc.CategoryName
ORDER BY ReturnRatePct DESC;
GO

PRINT 'EDA queries executed.';
GO
