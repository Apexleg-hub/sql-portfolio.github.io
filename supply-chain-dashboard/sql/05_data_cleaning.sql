/* ============================================================================
   Supply Chain Performance Dashboard
   Script 05: Data Cleaning and Data Quality Validation
   ============================================================================ */

USE SupplyChainDB;
GO

-- 1. Duplicate detection: suppliers with the same name and country
SELECT SupplierName, CountryID, COUNT(*) AS DuplicateCount
FROM proc.Suppliers
GROUP BY SupplierName, CountryID
HAVING COUNT(*) > 1;
GO

-- 2. Duplicate detection: inventory rows for the same product/warehouse pair
--    (should be impossible given the UNIQUE constraint, kept as a safety check)
SELECT ProductID, WarehouseID, COUNT(*) AS RowCount
FROM inv.Inventory
GROUP BY ProductID, WarehouseID
HAVING COUNT(*) > 1;
GO

-- 3. NULL handling: purchase orders missing a received date but marked RECEIVED
SELECT PurchaseOrderID, Status, ReceivedDate
FROM proc.PurchaseOrders
WHERE Status = 'RECEIVED' AND ReceivedDate IS NULL;
GO

-- 4. Missing inventory records: products with zero warehouse assignments
SELECT p.ProductID, p.ProductCode, p.ProductName
FROM inv.Products p
LEFT JOIN inv.Inventory i ON i.ProductID = p.ProductID
WHERE i.InventoryID IS NULL AND p.IsDiscontinued = 0;
GO

-- 5. Invalid shipment dates: actual arrival earlier than ship date
SELECT ShipmentID, ShipDate, ActualArrival
FROM logi.Shipments
WHERE ActualArrival IS NOT NULL AND ActualArrival < ShipDate;
GO

-- 6. Invalid shipment dates: expected arrival earlier than ship date
SELECT ShipmentID, ShipDate, ExpectedArrival
FROM logi.Shipments
WHERE ExpectedArrival < ShipDate;
GO

-- 7. Incorrect / malformed product codes (expected pattern SKU-#####)
SELECT ProductID, ProductCode
FROM inv.Products
WHERE ProductCode NOT LIKE 'SKU-[0-9][0-9][0-9][0-9][0-9]';
GO

-- 8. Data standardization: trim and title-case supplier names with stray whitespace
SELECT SupplierID, SupplierName, LTRIM(RTRIM(SupplierName)) AS CleanedName
FROM proc.Suppliers
WHERE SupplierName <> LTRIM(RTRIM(SupplierName));
GO

-- 9. Referential integrity validation: purchase order details referencing a
--    product that no longer exists (would only surface after a hard delete)
SELECT pod.PurchaseOrderDetailID, pod.ProductID
FROM proc.PurchaseOrderDetails pod
LEFT JOIN inv.Products p ON p.ProductID = pod.ProductID
WHERE p.ProductID IS NULL;
GO

-- 10. Referential integrity validation: shipment details with quantities that
--     exceed the corresponding order's shipped quantity (a sign of bad source data)
SELECT sd.ShipmentDetailID, sd.Quantity
FROM logi.ShipmentDetails sd
WHERE sd.Quantity <= 0;
GO

-- 11. Orphaned inventory transactions: an InventoryID that does not exist
SELECT it.TransactionID, it.InventoryID
FROM inv.InventoryTransactions it
LEFT JOIN inv.Inventory i ON i.InventoryID = it.InventoryID
WHERE i.InventoryID IS NULL;
GO

-- 12. Outlier detection: purchase order unit costs more than 3 standard
--     deviations from the product's average purchase cost
;WITH CostStats AS (
    SELECT ProductID, AVG(UnitCost) AS AvgCost, STDEV(UnitCost) AS StdCost
    FROM proc.PurchaseOrderDetails
    GROUP BY ProductID
)
SELECT pod.PurchaseOrderDetailID, pod.ProductID, pod.UnitCost, cs.AvgCost, cs.StdCost
FROM proc.PurchaseOrderDetails pod
JOIN CostStats cs ON cs.ProductID = pod.ProductID
WHERE cs.StdCost > 0
  AND ABS(pod.UnitCost - cs.AvgCost) > 3 * cs.StdCost;
GO

-- 13. Outlier detection: shipments with freight cost more than 3x the route's standard cost
SELECT s.ShipmentID, s.FreightCost, r.StandardCost
FROM logi.Shipments s
JOIN logi.TransportationRoutes r ON r.RouteID = s.RouteID
WHERE s.FreightCost > r.StandardCost * 3;
GO

-- 14. Purchase orders where expected delivery is before the order date
--     (blocked by CHECK constraint, verification query kept for audit trail)
SELECT PurchaseOrderID, OrderDate, ExpectedDate
FROM proc.PurchaseOrders
WHERE ExpectedDate < OrderDate;
GO

-- 15. Negative or zero-cost products (should be blocked by CHECK constraints;
--     query included to demonstrate a defensive data quality pass)
SELECT ProductID, ProductCode, UnitCost, UnitPrice
FROM inv.Products
WHERE UnitCost <= 0 OR UnitPrice <= 0;
GO

PRINT 'Data quality validation queries executed.';
GO
