/* ============================================================================
   Supply Chain Performance Dashboard
   Script 09: Views
   ============================================================================ */

USE SupplyChainDB;
GO

CREATE OR ALTER VIEW inv.vw_InventorySummary AS
SELECT p.ProductID, p.ProductCode, p.ProductName, pc.CategoryName,
       w.WarehouseID, w.WarehouseName,
       i.QuantityOnHand, p.ReorderPoint, p.ReorderQuantity,
       i.QuantityOnHand * p.UnitCost AS InventoryValue,
       CASE WHEN i.QuantityOnHand <= p.ReorderPoint THEN 1 ELSE 0 END AS NeedsReorder
FROM inv.Inventory i
JOIN inv.Products p ON p.ProductID = i.ProductID
JOIN inv.ProductCategories pc ON pc.CategoryID = p.CategoryID
JOIN inv.Warehouses w ON w.WarehouseID = i.WarehouseID;
GO

CREATE OR ALTER VIEW proc.vw_SupplierPerformance AS
SELECT s.SupplierID, s.SupplierName, s.SupplierRating,
       COUNT(po.PurchaseOrderID) AS TotalOrders,
       AVG(DATEDIFF(DAY, po.OrderDate, po.ReceivedDate)) AS AvgLeadTimeDays,
       CAST(100.0 * SUM(CASE WHEN po.ReceivedDate <= po.ExpectedDate THEN 1 ELSE 0 END)
            / NULLIF(COUNT(CASE WHEN po.ReceivedDate IS NOT NULL THEN 1 END), 0) AS DECIMAL(5,2)) AS OnTimePct,
       SUM(pod.QuantityOrdered * pod.UnitCost) AS TotalSpend
FROM proc.Suppliers s
LEFT JOIN proc.PurchaseOrders po ON po.SupplierID = s.SupplierID
LEFT JOIN proc.PurchaseOrderDetails pod ON pod.PurchaseOrderID = po.PurchaseOrderID
GROUP BY s.SupplierID, s.SupplierName, s.SupplierRating;
GO

CREATE OR ALTER VIEW inv.vw_WarehousePerformance AS
SELECT w.WarehouseID, w.WarehouseName, w.CapacityUnits,
       SUM(i.QuantityOnHand) AS UnitsStored,
       CAST(100.0 * SUM(i.QuantityOnHand) / w.CapacityUnits AS DECIMAL(5,2)) AS UtilizationPct,
       SUM(i.QuantityOnHand * p.UnitCost) AS InventoryValue,
       w.OperatingCostMonthly
FROM inv.Warehouses w
JOIN inv.Inventory i ON i.WarehouseID = w.WarehouseID
JOIN inv.Products p ON p.ProductID = i.ProductID
GROUP BY w.WarehouseID, w.WarehouseName, w.CapacityUnits, w.OperatingCostMonthly;
GO

CREATE OR ALTER VIEW logi.vw_ShipmentDashboard AS
SELECT sh.ShipmentID, wh.WarehouseName AS Origin, dc.DCName AS Destination,
       c.CarrierName, c.ServiceLevel, sh.ShipDate, sh.ExpectedArrival, sh.ActualArrival,
       sh.Status, sh.FreightCost,
       CASE WHEN sh.ActualArrival IS NULL THEN NULL
            WHEN sh.ActualArrival <= sh.ExpectedArrival THEN 1 ELSE 0 END AS IsOnTime
FROM logi.Shipments sh
JOIN logi.TransportationRoutes r ON r.RouteID = sh.RouteID
JOIN inv.Warehouses wh ON wh.WarehouseID = r.OriginWarehouseID
JOIN inv.DistributionCenters dc ON dc.DistributionCenterID = r.DestinationDCID
JOIN logi.Carriers c ON c.CarrierID = r.CarrierID;
GO

CREATE OR ALTER VIEW proc.vw_MonthlyProcurementSummary AS
SELECT DATEFROMPARTS(YEAR(po.OrderDate), MONTH(po.OrderDate), 1) AS OrderMonth,
       COUNT(DISTINCT po.PurchaseOrderID) AS TotalOrders,
       SUM(pod.QuantityOrdered) AS TotalUnitsOrdered,
       SUM(pod.QuantityOrdered * pod.UnitCost) AS TotalSpend
FROM proc.PurchaseOrders po
JOIN proc.PurchaseOrderDetails pod ON pod.PurchaseOrderID = po.PurchaseOrderID
GROUP BY DATEFROMPARTS(YEAR(po.OrderDate), MONTH(po.OrderDate), 1);
GO

CREATE OR ALTER VIEW sales.vw_CustomerOrderSummary AS
SELECT cu.CustomerID, cu.CustomerName, cu.CustomerSegment,
       COUNT(DISTINCT co.CustomerOrderID) AS TotalOrders,
       SUM(cod.QuantityShipped * cod.UnitPrice) AS TotalRevenue,
       CAST(100.0 * SUM(cod.QuantityShipped) / NULLIF(SUM(cod.QuantityOrdered), 0) AS DECIMAL(5,2)) AS FulfillmentPct
FROM sales.Customers cu
JOIN sales.CustomerOrders co ON co.CustomerID = cu.CustomerID
JOIN sales.CustomerOrderDetails cod ON cod.CustomerOrderID = co.CustomerOrderID
GROUP BY cu.CustomerID, cu.CustomerName, cu.CustomerSegment;
GO

CREATE OR ALTER VIEW logi.vw_LogisticsCostSummary AS
SELECT c.CarrierName, c.ServiceLevel,
       COUNT(sh.ShipmentID) AS ShipmentCount,
       SUM(sh.FreightCost) AS TotalFreightCost,
       CAST(AVG(sh.FreightCost) AS DECIMAL(10,2)) AS AvgFreightCost
FROM logi.Shipments sh
JOIN logi.TransportationRoutes r ON r.RouteID = sh.RouteID
JOIN logi.Carriers c ON c.CarrierID = r.CarrierID
GROUP BY c.CarrierName, c.ServiceLevel;
GO

CREATE OR ALTER VIEW sales.vw_ProductDemandDashboard AS
SELECT p.ProductID, p.ProductCode, p.ProductName, pc.CategoryName,
       SUM(cod.QuantityOrdered) AS TotalOrdered,
       SUM(cod.QuantityShipped) AS TotalShipped,
       SUM(ISNULL(r.QuantityReturned, 0)) AS TotalReturned,
       SUM(cod.QuantityShipped * cod.UnitPrice) AS TotalRevenue
FROM inv.Products p
JOIN inv.ProductCategories pc ON pc.CategoryID = p.CategoryID
LEFT JOIN sales.CustomerOrderDetails cod ON cod.ProductID = p.ProductID
LEFT JOIN sales.Returns r ON r.CustomerOrderDetailID = cod.CustomerOrderDetailID
GROUP BY p.ProductID, p.ProductCode, p.ProductName, pc.CategoryName;
GO

PRINT '8 reporting views created.';
GO
