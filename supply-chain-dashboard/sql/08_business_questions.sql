/* ============================================================================
   Supply Chain Performance Dashboard
   Script 08: Business Questions (60+)
   ============================================================================
   Each query is numbered and preceded by the business question it answers
   and a one-line note on why it matters. See docs/business_questions.md for
   the same list without SQL, suitable for a resume or README summary.
   ============================================================================ */

USE SupplyChainDB;
GO

/* ============================== INVENTORY ============================== */

-- Q1. Which warehouse has the highest inventory value? Guides capital allocation.
SELECT TOP 5 w.WarehouseName, SUM(i.QuantityOnHand * p.UnitCost) AS InventoryValue
FROM inv.Inventory i
JOIN inv.Warehouses w ON w.WarehouseID = i.WarehouseID
JOIN inv.Products p ON p.ProductID = i.ProductID
GROUP BY w.WarehouseName ORDER BY InventoryValue DESC;
GO

-- Q2. Which products are overstocked (on hand well above reorder quantity)? Flags excess carrying cost.
SELECT p.ProductCode, p.ProductName, SUM(i.QuantityOnHand) AS OnHand, p.ReorderQuantity
FROM inv.Inventory i JOIN inv.Products p ON p.ProductID = i.ProductID
GROUP BY p.ProductCode, p.ProductName, p.ReorderQuantity
HAVING SUM(i.QuantityOnHand) > p.ReorderQuantity * 3
ORDER BY OnHand DESC;
GO

-- Q3. Which products are at risk of stock-out (at or below reorder point)? Prevents fulfillment failures.
SELECT p.ProductCode, p.ProductName, SUM(i.QuantityOnHand) AS OnHand, p.ReorderPoint
FROM inv.Inventory i JOIN inv.Products p ON p.ProductID = i.ProductID
WHERE p.IsDiscontinued = 0
GROUP BY p.ProductCode, p.ProductName, p.ReorderPoint
HAVING SUM(i.QuantityOnHand) <= p.ReorderPoint
ORDER BY OnHand ASC;
GO

-- Q4. Which inventory has not moved in 180+ days? Identifies dead stock for markdown/liquidation.
SELECT p.ProductCode, p.ProductName, w.WarehouseName, i.QuantityOnHand, i.LastMovementDate
FROM inv.Inventory i
JOIN inv.Products p ON p.ProductID = i.ProductID
JOIN inv.Warehouses w ON w.WarehouseID = i.WarehouseID
WHERE DATEDIFF(DAY, i.LastMovementDate, GETDATE()) >= 180
ORDER BY i.LastMovementDate ASC;
GO

-- Q5. What is the inventory value distribution by product category? Informs category-level strategy.
SELECT pc.CategoryName, SUM(i.QuantityOnHand * p.UnitCost) AS InventoryValue
FROM inv.Inventory i JOIN inv.Products p ON p.ProductID = i.ProductID
JOIN inv.ProductCategories pc ON pc.CategoryID = p.CategoryID
GROUP BY pc.CategoryName ORDER BY InventoryValue DESC;
GO

-- Q6. Which warehouses are nearing capacity (>85% utilization)? Signals need for expansion or rebalancing.
SELECT w.WarehouseName, w.CapacityUnits, SUM(i.QuantityOnHand) AS UnitsStored,
       CAST(100.0 * SUM(i.QuantityOnHand) / w.CapacityUnits AS DECIMAL(5,2)) AS UtilizationPct
FROM inv.Warehouses w JOIN inv.Inventory i ON i.WarehouseID = w.WarehouseID
GROUP BY w.WarehouseName, w.CapacityUnits
HAVING SUM(i.QuantityOnHand) > w.CapacityUnits * 0.85
ORDER BY UtilizationPct DESC;
GO

-- Q7. What is the average days-on-hand for finished goods? A core inventory efficiency metric.
;WITH DailyDemand AS (
    SELECT p.ProductID, SUM(cod.QuantityShipped) / 365.0 AS AvgDailyDemand
    FROM sales.CustomerOrderDetails cod
    JOIN inv.Products p ON p.ProductID = cod.ProductID
    JOIN inv.ProductCategories pc ON pc.CategoryID = p.CategoryID AND pc.CategoryName = 'Finished Goods'
    GROUP BY p.ProductID
)
SELECT AVG(i.QuantityOnHand / NULLIF(d.AvgDailyDemand, 0)) AS AvgDaysOnHand
FROM inv.Inventory i JOIN DailyDemand d ON d.ProductID = i.ProductID;
GO

-- Q8. Which product categories have the most SKUs with zero stock? Highlights assortment gaps.
SELECT pc.CategoryName, COUNT(*) AS ZeroStockSKUs
FROM inv.Inventory i JOIN inv.Products p ON p.ProductID = i.ProductID
JOIN inv.ProductCategories pc ON pc.CategoryID = p.CategoryID
WHERE i.QuantityOnHand = 0
GROUP BY pc.CategoryName ORDER BY ZeroStockSKUs DESC;
GO

-- Q9. What percentage of total inventory value sits in the top 10 products (concentration risk)?
;WITH ProductValue AS (
    SELECT p.ProductID, SUM(i.QuantityOnHand * p.UnitCost) AS Value
    FROM inv.Inventory i JOIN inv.Products p ON p.ProductID = i.ProductID
    GROUP BY p.ProductID
)
SELECT
    (SELECT SUM(Value) FROM (SELECT TOP 10 Value FROM ProductValue ORDER BY Value DESC) t) AS Top10Value,
    (SELECT SUM(Value) FROM ProductValue) AS TotalValue,
    CAST(100.0 * (SELECT SUM(Value) FROM (SELECT TOP 10 Value FROM ProductValue ORDER BY Value DESC) t)
         / (SELECT SUM(Value) FROM ProductValue) AS DECIMAL(5,2)) AS PctOfTotal;
GO

-- Q10. Which discontinued products still carry stock that needs disposition?
SELECT p.ProductCode, p.ProductName, SUM(i.QuantityOnHand) AS RemainingUnits
FROM inv.Products p JOIN inv.Inventory i ON i.ProductID = p.ProductID
WHERE p.IsDiscontinued = 1
GROUP BY p.ProductCode, p.ProductName
HAVING SUM(i.QuantityOnHand) > 0
ORDER BY RemainingUnits DESC;
GO

/* =============================== SUPPLIERS =============================== */

-- Q11. Which supplier delivers fastest on average? Candidate for expanded volume.
SELECT TOP 10 s.SupplierName, AVG(DATEDIFF(DAY, po.OrderDate, po.ReceivedDate)) AS AvgLeadTimeDays
FROM proc.Suppliers s JOIN proc.PurchaseOrders po ON po.SupplierID = s.SupplierID
WHERE po.ReceivedDate IS NOT NULL
GROUP BY s.SupplierName ORDER BY AvgLeadTimeDays ASC;
GO

-- Q12. Which supplier has the highest rate of late delivery? Candidate for review or replacement.
SELECT s.SupplierName,
       CAST(100.0 * SUM(CASE WHEN po.ReceivedDate > po.ExpectedDate THEN 1 ELSE 0 END)
            / COUNT(*) AS DECIMAL(5,2)) AS LateRatePct
FROM proc.Suppliers s JOIN proc.PurchaseOrders po ON po.SupplierID = s.SupplierID
WHERE po.ReceivedDate IS NOT NULL
GROUP BY s.SupplierName
HAVING COUNT(*) >= 10
ORDER BY LateRatePct DESC;
GO

-- Q13. Which suppliers frequently deliver partial orders? Signals capacity or quality issues.
SELECT s.SupplierName, COUNT(*) AS PartialOrderCount
FROM proc.Suppliers s JOIN proc.PurchaseOrders po ON po.SupplierID = s.SupplierID
WHERE po.Status = 'PARTIAL'
GROUP BY s.SupplierName ORDER BY PartialOrderCount DESC;
GO

-- Q14. Which supplier provides the best value (low cost + high rating)? Balances price against quality.
SELECT s.SupplierName, s.SupplierRating, AVG(pod.UnitCost) AS AvgUnitCost
FROM proc.Suppliers s
JOIN proc.PurchaseOrders po ON po.SupplierID = s.SupplierID
JOIN proc.PurchaseOrderDetails pod ON pod.PurchaseOrderID = po.PurchaseOrderID
GROUP BY s.SupplierName, s.SupplierRating
ORDER BY s.SupplierRating DESC, AvgUnitCost ASC;
GO

-- Q15. How concentrated is spend across the supplier base (top 10 suppliers vs total)?
;WITH SupplierSpend AS (
    SELECT po.SupplierID, SUM(pod.QuantityOrdered * pod.UnitCost) AS Spend
    FROM proc.PurchaseOrders po JOIN proc.PurchaseOrderDetails pod ON pod.PurchaseOrderID = po.PurchaseOrderID
    GROUP BY po.SupplierID
)
SELECT
    (SELECT SUM(Spend) FROM (SELECT TOP 10 Spend FROM SupplierSpend ORDER BY Spend DESC) t) AS Top10Spend,
    (SELECT SUM(Spend) FROM SupplierSpend) AS TotalSpend;
GO

-- Q16. Which suppliers have never had a late delivery? Reliability benchmark for onboarding new categories.
SELECT s.SupplierName
FROM proc.Suppliers s
WHERE NOT EXISTS (
    SELECT 1 FROM proc.PurchaseOrders po
    WHERE po.SupplierID = s.SupplierID AND po.ReceivedDate > po.ExpectedDate
) AND EXISTS (SELECT 1 FROM proc.PurchaseOrders po2 WHERE po2.SupplierID = s.SupplierID);
GO

-- Q17. What is the average rating of suppliers by country? Informs regional sourcing strategy.
SELECT c.CountryName, AVG(s.SupplierRating) AS AvgRating, COUNT(*) AS SupplierCount
FROM proc.Suppliers s JOIN ref.Countries c ON c.CountryID = s.CountryID
GROUP BY c.CountryName ORDER BY AvgRating DESC;
GO

-- Q18. Which suppliers account for products currently below reorder point? Prioritizes expediting conversations.
SELECT DISTINCT s.SupplierName, p.ProductCode
FROM proc.Suppliers s
JOIN proc.PurchaseOrderDetails pod ON pod.PurchaseOrderID IN (SELECT PurchaseOrderID FROM proc.PurchaseOrders WHERE SupplierID = s.SupplierID)
JOIN inv.Products p ON p.ProductID = pod.ProductID
JOIN (SELECT ProductID, SUM(QuantityOnHand) AS OnHand FROM inv.Inventory GROUP BY ProductID) inv2
    ON inv2.ProductID = p.ProductID
WHERE inv2.OnHand <= p.ReorderPoint;
GO

-- Q19. How has average supplier lead time trended year over year? Detects a supply base slowdown.
SELECT YEAR(OrderDate) AS OrderYear, AVG(DATEDIFF(DAY, OrderDate, ReceivedDate)) AS AvgLeadTimeDays
FROM proc.PurchaseOrders WHERE ReceivedDate IS NOT NULL
GROUP BY YEAR(OrderDate) ORDER BY OrderYear;
GO

-- Q20. Which suppliers are inactive but still hold historical open orders? Cleans up procurement records.
SELECT s.SupplierName, po.PurchaseOrderID, po.Status
FROM proc.Suppliers s JOIN proc.PurchaseOrders po ON po.SupplierID = s.SupplierID
WHERE s.IsActive = 0 AND po.Status IN ('OPEN', 'PARTIAL');
GO

/* =============================== LOGISTICS =============================== */

-- Q21. Which carrier has the best on-time delivery performance? Drives carrier scorecards.
SELECT c.CarrierName,
       CAST(100.0 * SUM(CASE WHEN s.ActualArrival <= s.ExpectedArrival THEN 1 ELSE 0 END)
            / COUNT(*) AS DECIMAL(5,2)) AS OnTimePct
FROM logi.Carriers c
JOIN logi.TransportationRoutes r ON r.CarrierID = c.CarrierID
JOIN logi.Shipments s ON s.RouteID = r.RouteID AND s.ActualArrival IS NOT NULL
GROUP BY c.CarrierName ORDER BY OnTimePct DESC;
GO

-- Q22. Which transportation route is most expensive per shipment? A target for renegotiation.
SELECT TOP 10 wh.WarehouseName AS Origin, dc.DCName AS Destination, r.StandardCost
FROM logi.TransportationRoutes r
JOIN inv.Warehouses wh ON wh.WarehouseID = r.OriginWarehouseID
JOIN inv.DistributionCenters dc ON dc.DistributionCenterID = r.DestinationDCID
ORDER BY r.StandardCost DESC;
GO

-- Q23. Which regions experience the highest shipping delays? Guides regional carrier mix changes.
SELECT reg.RegionName,
       AVG(DATEDIFF(DAY, s.ExpectedArrival, s.ActualArrival)) AS AvgDelayDays
FROM logi.Shipments s
JOIN logi.TransportationRoutes r ON r.RouteID = s.RouteID
JOIN inv.DistributionCenters dc ON dc.DistributionCenterID = r.DestinationDCID
JOIN ref.Regions reg ON reg.RegionID = dc.RegionID
WHERE s.ActualArrival IS NOT NULL AND s.ActualArrival > s.ExpectedArrival
GROUP BY reg.RegionName ORDER BY AvgDelayDays DESC;
GO

-- Q24. Which warehouse has the longest average order processing time? Flags an operations bottleneck.
SELECT w.WarehouseName, AVG(DATEDIFF(DAY, po.OrderDate, po.ReceivedDate)) AS AvgProcessingDays
FROM inv.Warehouses w JOIN proc.PurchaseOrders po ON po.WarehouseID = w.WarehouseID
WHERE po.ReceivedDate IS NOT NULL
GROUP BY w.WarehouseName ORDER BY AvgProcessingDays DESC;
GO

-- Q25. What is the freight cost per unit shipped, by carrier? Normalizes cost comparisons across volume.
SELECT c.CarrierName,
       SUM(s.FreightCost) AS TotalFreight,
       SUM(sd.Quantity) AS TotalUnits,
       CAST(SUM(s.FreightCost) / NULLIF(SUM(sd.Quantity), 0) AS DECIMAL(10,4)) AS CostPerUnit
FROM logi.Shipments s
JOIN logi.TransportationRoutes r ON r.RouteID = s.RouteID
JOIN logi.Carriers c ON c.CarrierID = r.CarrierID
JOIN logi.ShipmentDetails sd ON sd.ShipmentID = s.ShipmentID
GROUP BY c.CarrierName ORDER BY CostPerUnit DESC;
GO

-- Q26. How many shipments are currently delayed? An operational health snapshot.
SELECT COUNT(*) AS DelayedShipments
FROM logi.Shipments WHERE Status = 'DELAYED';
GO

-- Q27. What is the average transit time by service level (ground/air/ocean/rail/express)?
SELECT c.ServiceLevel, AVG(DATEDIFF(DAY, s.ShipDate, s.ActualArrival)) AS AvgTransitDays
FROM logi.Shipments s
JOIN logi.TransportationRoutes r ON r.RouteID = s.RouteID
JOIN logi.Carriers c ON c.CarrierID = r.CarrierID
WHERE s.ActualArrival IS NOT NULL
GROUP BY c.ServiceLevel ORDER BY AvgTransitDays;
GO

-- Q28. Which routes have the highest cancellation rate? Signals a routing or carrier reliability problem.
SELECT wh.WarehouseName AS Origin, dc.DCName AS Destination,
       CAST(100.0 * SUM(CASE WHEN s.Status = 'CANCELLED' THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS CancelRatePct
FROM logi.Shipments s
JOIN logi.TransportationRoutes r ON r.RouteID = s.RouteID
JOIN inv.Warehouses wh ON wh.WarehouseID = r.OriginWarehouseID
JOIN inv.DistributionCenters dc ON dc.DistributionCenterID = r.DestinationDCID
GROUP BY wh.WarehouseName, dc.DCName
HAVING COUNT(*) >= 10
ORDER BY CancelRatePct DESC;
GO

-- Q29. What is total freight spend by quarter? Feeds the logistics budget review.
SELECT DATEPART(YEAR, ShipDate) AS ShipYear, DATEPART(QUARTER, ShipDate) AS ShipQuarter,
       SUM(FreightCost) AS QuarterlyFreightCost
FROM logi.Shipments
GROUP BY DATEPART(YEAR, ShipDate), DATEPART(QUARTER, ShipDate)
ORDER BY ShipYear, ShipQuarter;
GO

-- Q30. Which distribution centers receive the most shipments? Used for staffing and dock scheduling.
SELECT dc.DCName, COUNT(s.ShipmentID) AS ShipmentsReceived
FROM logi.Shipments s
JOIN logi.TransportationRoutes r ON r.RouteID = s.RouteID
JOIN inv.DistributionCenters dc ON dc.DistributionCenterID = r.DestinationDCID
GROUP BY dc.DCName ORDER BY ShipmentsReceived DESC;
GO

/* ============================ CUSTOMER ORDERS ============================ */

-- Q31. Which customers generate the most revenue? Informs account management prioritization.
SELECT TOP 20 cu.CustomerName, SUM(cod.QuantityShipped * cod.UnitPrice) AS Revenue
FROM sales.Customers cu
JOIN sales.CustomerOrders co ON co.CustomerID = cu.CustomerID
JOIN sales.CustomerOrderDetails cod ON cod.CustomerOrderID = co.CustomerOrderID
GROUP BY cu.CustomerName ORDER BY Revenue DESC;
GO

-- Q32. Which products have the highest return rate? Candidates for quality investigation.
SELECT p.ProductCode, p.ProductName,
       CAST(100.0 * SUM(r.QuantityReturned) / NULLIF(SUM(cod.QuantityShipped), 0) AS DECIMAL(5,2)) AS ReturnRatePct
FROM sales.CustomerOrderDetails cod
JOIN inv.Products p ON p.ProductID = cod.ProductID
LEFT JOIN sales.Returns r ON r.CustomerOrderDetailID = cod.CustomerOrderDetailID
GROUP BY p.ProductCode, p.ProductName
HAVING SUM(cod.QuantityShipped) > 0
ORDER BY ReturnRatePct DESC;
GO

-- Q33. Which regions have the most order cancellations? Points to fulfillment or demand-planning gaps.
SELECT reg.RegionName, COUNT(*) AS CancelledOrders
FROM sales.CustomerOrders co
JOIN sales.Customers cu ON cu.CustomerID = co.CustomerID
JOIN ref.Regions reg ON reg.CountryID = cu.CountryID
WHERE co.Status = 'CANCELLED'
GROUP BY reg.RegionName ORDER BY CancelledOrders DESC;
GO

-- Q34. Which products show clear seasonal demand? Improves forecast accuracy.
SELECT p.ProductCode, MONTH(co.OrderDate) AS OrderMonth, SUM(cod.QuantityOrdered) AS UnitsOrdered
FROM sales.CustomerOrders co
JOIN sales.CustomerOrderDetails cod ON cod.CustomerOrderID = co.CustomerOrderID
JOIN inv.Products p ON p.ProductID = cod.ProductID
GROUP BY p.ProductCode, MONTH(co.OrderDate)
ORDER BY p.ProductCode, OrderMonth;
GO

-- Q35. What is the customer order fulfillment percentage by segment? Compares retail/wholesale/ecommerce/enterprise.
SELECT cu.CustomerSegment,
       CAST(100.0 * SUM(cod.QuantityShipped) / NULLIF(SUM(cod.QuantityOrdered), 0) AS DECIMAL(5,2)) AS FulfillmentPct
FROM sales.Customers cu
JOIN sales.CustomerOrders co ON co.CustomerID = cu.CustomerID
JOIN sales.CustomerOrderDetails cod ON cod.CustomerOrderID = co.CustomerOrderID
GROUP BY cu.CustomerSegment ORDER BY FulfillmentPct DESC;
GO

-- Q36. Which customers have the highest return rate? May indicate expectation mismatches or fit issues.
SELECT TOP 10 cu.CustomerName,
       CAST(100.0 * SUM(r.QuantityReturned) / NULLIF(SUM(cod.QuantityShipped), 0) AS DECIMAL(5,2)) AS ReturnRatePct
FROM sales.Customers cu
JOIN sales.CustomerOrders co ON co.CustomerID = cu.CustomerID
JOIN sales.CustomerOrderDetails cod ON cod.CustomerOrderID = co.CustomerOrderID
LEFT JOIN sales.Returns r ON r.CustomerOrderDetailID = cod.CustomerOrderDetailID
GROUP BY cu.CustomerName
HAVING SUM(cod.QuantityShipped) > 0
ORDER BY ReturnRatePct DESC;
GO

-- Q37. What is the average order cycle time (order to ship)? Core service-level metric.
SELECT AVG(DATEDIFF(DAY, OrderDate, ShippedDate)) AS AvgOrderCycleDays
FROM sales.CustomerOrders WHERE ShippedDate IS NOT NULL;
GO

-- Q38. How many customer orders are currently backordered, and what is their value? Working-capital risk exposure.
SELECT COUNT(DISTINCT co.CustomerOrderID) AS BackorderedOrders,
       SUM(cod.QuantityOrdered * cod.UnitPrice) AS BackorderedValue
FROM sales.CustomerOrders co JOIN sales.CustomerOrderDetails cod ON cod.CustomerOrderID = co.CustomerOrderID
WHERE co.Status = 'BACKORDERED';
GO

-- Q39. What is monthly revenue growth rate? A standard executive KPI.
;WITH MonthlyRevenue AS (
    SELECT DATEFROMPARTS(YEAR(OrderDate), MONTH(OrderDate), 1) AS OrderMonth,
           SUM(cod.QuantityOrdered * cod.UnitPrice) AS Revenue
    FROM sales.CustomerOrders co JOIN sales.CustomerOrderDetails cod ON cod.CustomerOrderID = co.CustomerOrderID
    GROUP BY DATEFROMPARTS(YEAR(OrderDate), MONTH(OrderDate), 1)
)
SELECT OrderMonth, Revenue,
       CAST(100.0 * (Revenue - LAG(Revenue) OVER (ORDER BY OrderMonth)) / NULLIF(LAG(Revenue) OVER (ORDER BY OrderMonth), 0) AS DECIMAL(6,2)) AS MoMGrowthPct
FROM MonthlyRevenue ORDER BY OrderMonth;
GO

-- Q40. Which distribution center has the highest on-time customer delivery rate? Benchmark for network design.
SELECT dc.DCName,
       CAST(100.0 * SUM(CASE WHEN co.ShippedDate <= co.RequiredDate THEN 1 ELSE 0 END)
            / COUNT(*) AS DECIMAL(5,2)) AS OnTimePct
FROM sales.CustomerOrders co JOIN inv.DistributionCenters dc ON dc.DistributionCenterID = co.DistributionCenterID
WHERE co.ShippedDate IS NOT NULL
GROUP BY dc.DCName ORDER BY OnTimePct DESC;
GO

/* ============================ PROCUREMENT ============================ */

-- Q41. What is total procurement spend by category? Directs sourcing team focus.
SELECT pc.CategoryName, SUM(pod.QuantityOrdered * pod.UnitCost) AS TotalSpend
FROM proc.PurchaseOrderDetails pod
JOIN inv.Products p ON p.ProductID = pod.ProductID
JOIN inv.ProductCategories pc ON pc.CategoryID = p.CategoryID
GROUP BY pc.CategoryName ORDER BY TotalSpend DESC;
GO

-- Q42. What percentage of purchase orders are received complete vs partial vs cancelled?
SELECT Status, COUNT(*) AS OrderCount,
       CAST(100.0 * COUNT(*) / SUM(COUNT(*)) OVER () AS DECIMAL(5,2)) AS PctOfTotal
FROM proc.PurchaseOrders GROUP BY Status;
GO

-- Q43. Which products have had the largest purchase price increase year over year? Cost inflation watchlist.
;WITH YearlyCost AS (
    SELECT pod.ProductID, YEAR(po.OrderDate) AS OrderYear, AVG(pod.UnitCost) AS AvgCost
    FROM proc.PurchaseOrderDetails pod JOIN proc.PurchaseOrders po ON po.PurchaseOrderID = pod.PurchaseOrderID
    GROUP BY pod.ProductID, YEAR(po.OrderDate)
)
SELECT p.ProductCode, yc1.OrderYear AS FromYear, yc2.OrderYear AS ToYear,
       yc1.AvgCost AS EarlierCost, yc2.AvgCost AS LaterCost,
       CAST(100.0 * (yc2.AvgCost - yc1.AvgCost) / NULLIF(yc1.AvgCost, 0) AS DECIMAL(6,2)) AS PctChange
FROM YearlyCost yc1
JOIN YearlyCost yc2 ON yc2.ProductID = yc1.ProductID AND yc2.OrderYear = yc1.OrderYear + 1
JOIN inv.Products p ON p.ProductID = yc1.ProductID
ORDER BY PctChange DESC;
GO

-- Q44. How many purchase orders were placed per employee (buyer workload)?
SELECT e.FirstName + ' ' + e.LastName AS Buyer, COUNT(*) AS OrdersPlaced
FROM proc.PurchaseOrders po JOIN ref.Employees e ON e.EmployeeID = po.CreatedBy
GROUP BY e.FirstName, e.LastName ORDER BY OrdersPlaced DESC;
GO

-- Q45. What is the average order value per purchase order, by warehouse? Detects consolidation opportunities.
SELECT w.WarehouseName, AVG(pod.QuantityOrdered * pod.UnitCost) AS AvgLineValue
FROM proc.PurchaseOrders po
JOIN inv.Warehouses w ON w.WarehouseID = po.WarehouseID
JOIN proc.PurchaseOrderDetails pod ON pod.PurchaseOrderID = po.PurchaseOrderID
GROUP BY w.WarehouseName ORDER BY AvgLineValue DESC;
GO

-- Q46. Which products are single-sourced (one supplier only)? A supply-risk exposure list.
SELECT p.ProductCode, p.ProductName, COUNT(DISTINCT po.SupplierID) AS SupplierCount
FROM inv.Products p
JOIN proc.PurchaseOrderDetails pod ON pod.ProductID = p.ProductID
JOIN proc.PurchaseOrders po ON po.PurchaseOrderID = pod.PurchaseOrderID
GROUP BY p.ProductCode, p.ProductName
HAVING COUNT(DISTINCT po.SupplierID) = 1;
GO

-- Q47. What is the open purchase order backlog value by supplier? Cash and capacity planning input.
SELECT s.SupplierName, SUM(pod.QuantityOrdered * pod.UnitCost) AS OpenBacklogValue
FROM proc.PurchaseOrders po
JOIN proc.Suppliers s ON s.SupplierID = po.SupplierID
JOIN proc.PurchaseOrderDetails pod ON pod.PurchaseOrderID = po.PurchaseOrderID
WHERE po.Status IN ('OPEN', 'PARTIAL')
GROUP BY s.SupplierName ORDER BY OpenBacklogValue DESC;
GO

-- Q48. What share of purchase order lines were received short (received < ordered)? Fill-rate risk from suppliers.
SELECT CAST(100.0 * SUM(CASE WHEN QuantityReceived < QuantityOrdered THEN 1 ELSE 0 END)
     / COUNT(*) AS DECIMAL(5,2)) AS ShortReceiptPct
FROM proc.PurchaseOrderDetails;
GO

-- Q49. How many active suppliers exist per country? Diversification snapshot for risk management.
SELECT c.CountryName, COUNT(*) AS ActiveSuppliers
FROM proc.Suppliers s JOIN ref.Countries c ON c.CountryID = s.CountryID
WHERE s.IsActive = 1
GROUP BY c.CountryName ORDER BY ActiveSuppliers DESC;
GO

-- Q50. What is the year-over-year trend in total procurement cost? Feeds the annual budget narrative.
SELECT YEAR(po.OrderDate) AS OrderYear, SUM(pod.QuantityOrdered * pod.UnitCost) AS TotalCost
FROM proc.PurchaseOrders po JOIN proc.PurchaseOrderDetails pod ON pod.PurchaseOrderID = po.PurchaseOrderID
GROUP BY YEAR(po.OrderDate) ORDER BY OrderYear;
GO

/* =========================== EXECUTIVE INSIGHTS =========================== */

-- Q51. Which warehouse should be prioritized for expansion (highest utilization + highest inventory value)?
SELECT w.WarehouseName,
       CAST(100.0 * SUM(i.QuantityOnHand) / w.CapacityUnits AS DECIMAL(5,2)) AS UtilizationPct,
       SUM(i.QuantityOnHand * p.UnitCost) AS InventoryValue
FROM inv.Warehouses w
JOIN inv.Inventory i ON i.WarehouseID = w.WarehouseID
JOIN inv.Products p ON p.ProductID = i.ProductID
GROUP BY w.WarehouseName, w.CapacityUnits
ORDER BY UtilizationPct DESC, InventoryValue DESC;
GO

-- Q52. Which supplier contracts should be renegotiated (high spend + below-average rating)?
;WITH SupplierSpend AS (
    SELECT po.SupplierID, SUM(pod.QuantityOrdered * pod.UnitCost) AS Spend
    FROM proc.PurchaseOrders po JOIN proc.PurchaseOrderDetails pod ON pod.PurchaseOrderID = po.PurchaseOrderID
    GROUP BY po.SupplierID
)
SELECT s.SupplierName, s.SupplierRating, ss.Spend
FROM proc.Suppliers s JOIN SupplierSpend ss ON ss.SupplierID = s.SupplierID
WHERE s.SupplierRating < (SELECT AVG(SupplierRating) FROM proc.Suppliers)
ORDER BY ss.Spend DESC;
GO

-- Q53. Which products should be reordered immediately (below reorder point and trending up in demand)?
;WITH RecentDemand AS (
    SELECT p.ProductID, SUM(cod.QuantityOrdered) AS Last90DayDemand
    FROM sales.CustomerOrderDetails cod
    JOIN sales.CustomerOrders co ON co.CustomerOrderID = cod.CustomerOrderID
    JOIN inv.Products p ON p.ProductID = cod.ProductID
    WHERE co.OrderDate >= DATEADD(DAY, -90, GETDATE())
    GROUP BY p.ProductID
)
SELECT p.ProductCode, p.ProductName, SUM(i.QuantityOnHand) AS OnHand, p.ReorderPoint, rd.Last90DayDemand
FROM inv.Products p
JOIN inv.Inventory i ON i.ProductID = p.ProductID
JOIN RecentDemand rd ON rd.ProductID = p.ProductID
GROUP BY p.ProductCode, p.ProductName, p.ReorderPoint, rd.Last90DayDemand
HAVING SUM(i.QuantityOnHand) <= p.ReorderPoint
ORDER BY rd.Last90DayDemand DESC;
GO

-- Q54. Which logistics costs can realistically be reduced (routes with cost outliers vs network average)?
SELECT wh.WarehouseName AS Origin, dc.DCName AS Destination, r.StandardCost,
       (SELECT AVG(StandardCost) FROM logi.TransportationRoutes) AS NetworkAvgCost
FROM logi.TransportationRoutes r
JOIN inv.Warehouses wh ON wh.WarehouseID = r.OriginWarehouseID
JOIN inv.DistributionCenters dc ON dc.DistributionCenterID = r.DestinationDCID
WHERE r.StandardCost > (SELECT AVG(StandardCost) * 1.5 FROM logi.TransportationRoutes)
ORDER BY r.StandardCost DESC;
GO

-- Q55. What is the blended cost-to-serve per order (freight + fulfillment) by customer segment?
SELECT cu.CustomerSegment,
       SUM(s.FreightCost) / NULLIF(COUNT(DISTINCT co.CustomerOrderID), 0) AS AvgFreightCostPerOrder
FROM sales.CustomerOrders co
JOIN sales.Customers cu ON cu.CustomerID = co.CustomerID
JOIN inv.DistributionCenters dc ON dc.DistributionCenterID = co.DistributionCenterID
JOIN logi.TransportationRoutes r ON r.DestinationDCID = dc.DistributionCenterID
JOIN logi.Shipments s ON s.RouteID = r.RouteID
GROUP BY cu.CustomerSegment;
GO

-- Q56. What is the overall perfect order rate (on time, complete, damage-free)? The single best composite health metric.
;WITH OrderFacts AS (
    SELECT co.CustomerOrderID,
           CASE WHEN co.ShippedDate <= co.RequiredDate THEN 1 ELSE 0 END AS OnTime,
           CASE WHEN SUM(cod.QuantityShipped) = SUM(cod.QuantityOrdered) THEN 1 ELSE 0 END AS Complete,
           CASE WHEN EXISTS (SELECT 1 FROM sales.Returns r
                              JOIN sales.CustomerOrderDetails cod2 ON cod2.CustomerOrderDetailID = r.CustomerOrderDetailID
                              WHERE cod2.CustomerOrderID = co.CustomerOrderID AND r.Reason = 'DAMAGED_IN_TRANSIT')
                THEN 0 ELSE 1 END AS DamageFree
    FROM sales.CustomerOrders co
    JOIN sales.CustomerOrderDetails cod ON cod.CustomerOrderID = co.CustomerOrderID
    WHERE co.ShippedDate IS NOT NULL
    GROUP BY co.CustomerOrderID, co.ShippedDate, co.RequiredDate
)
SELECT CAST(100.0 * SUM(CASE WHEN OnTime = 1 AND Complete = 1 AND DamageFree = 1 THEN 1 ELSE 0 END)
     / COUNT(*) AS DECIMAL(5,2)) AS PerfectOrderRatePct
FROM OrderFacts;
GO

-- Q57. Which product categories drive the most profit (revenue minus cost of goods sold)?
SELECT pc.CategoryName,
       SUM(cod.QuantityShipped * cod.UnitPrice) AS Revenue,
       SUM(cod.QuantityShipped * p.UnitCost) AS COGS,
       SUM(cod.QuantityShipped * (cod.UnitPrice - p.UnitCost)) AS GrossProfit
FROM sales.CustomerOrderDetails cod
JOIN inv.Products p ON p.ProductID = cod.ProductID
JOIN inv.ProductCategories pc ON pc.CategoryID = p.CategoryID
GROUP BY pc.CategoryName ORDER BY GrossProfit DESC;
GO

-- Q58. How resilient is the network to a single supplier failure (max share of spend on one supplier)?
;WITH SupplierSpend AS (
    SELECT po.SupplierID, SUM(pod.QuantityOrdered * pod.UnitCost) AS Spend
    FROM proc.PurchaseOrders po JOIN proc.PurchaseOrderDetails pod ON pod.PurchaseOrderID = po.PurchaseOrderID
    GROUP BY po.SupplierID
)
SELECT TOP 1 s.SupplierName, ss.Spend,
       CAST(100.0 * ss.Spend / (SELECT SUM(Spend) FROM SupplierSpend) AS DECIMAL(5,2)) AS PctOfTotalSpend
FROM SupplierSpend ss JOIN proc.Suppliers s ON s.SupplierID = ss.SupplierID
ORDER BY ss.Spend DESC;
GO

-- Q59. What is the trend in customer order cancellations over the last 12 months? An early demand-risk signal.
SELECT DATEFROMPARTS(YEAR(OrderDate), MONTH(OrderDate), 1) AS OrderMonth, COUNT(*) AS CancelledOrders
FROM sales.CustomerOrders
WHERE Status = 'CANCELLED' AND OrderDate >= DATEADD(MONTH, -12, GETDATE())
GROUP BY DATEFROMPARTS(YEAR(OrderDate), MONTH(OrderDate), 1)
ORDER BY OrderMonth;
GO

-- Q60. Which combination of warehouse and carrier delivers the best cost-to-service ratio? Guides network design decisions.
SELECT w.WarehouseName, c.CarrierName,
       AVG(s.FreightCost) AS AvgFreightCost,
       CAST(100.0 * SUM(CASE WHEN s.ActualArrival <= s.ExpectedArrival THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS OnTimePct
FROM logi.Shipments s
JOIN logi.TransportationRoutes r ON r.RouteID = s.RouteID
JOIN inv.Warehouses w ON w.WarehouseID = r.OriginWarehouseID
JOIN logi.Carriers c ON c.CarrierID = r.CarrierID
WHERE s.ActualArrival IS NOT NULL
GROUP BY w.WarehouseName, c.CarrierName
HAVING COUNT(*) >= 5
ORDER BY OnTimePct DESC, AvgFreightCost ASC;
GO

PRINT '60 business questions executed.';
GO
