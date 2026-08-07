/* ============================================================================
   Supply Chain Performance Dashboard
   Script 04: Sample Data Generation
   ============================================================================
   Approach:
     All data is generated with set-based T-SQL (tally tables + CROSS APPLY +
     NEWID()-based randomization) rather than literal row-by-row INSERT
     statements, so the volumes below are realistic to run end to end.

   Target volumes (adjust @Scale to grow or shrink every table proportionally):
     Suppliers: 100            Warehouses: 20             DistributionCenters: 15
     Products: 1,000           InventoryTransactions: 50,000
     PurchaseOrders: 25,000    CustomerOrders: 100,000
     Multiple countries, regions, carriers, and 3+ years of history.

   Tip for local runs: leave @Scale = 1.0 for the full target volumes.
   Set @Scale = 0.1 for a fast 10% sample while developing/testing queries.
   ============================================================================ */

USE SupplyChainDB;
GO

DECLARE @Scale DECIMAL(4,2) = 1.0;

/* ---------------------------------------------------------------------
   Reusable tally table (drives every "generate N rows" operation below)
   --------------------------------------------------------------------- */
IF OBJECT_ID('tempdb..#Tally') IS NOT NULL DROP TABLE #Tally;
SELECT TOP (300000) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS N
INTO #Tally
FROM sys.all_objects a CROSS JOIN sys.all_objects b;
CREATE UNIQUE CLUSTERED INDEX IX_Tally_N ON #Tally(N);

/* =========================== ref.Countries =========================== */
INSERT INTO ref.Countries (CountryName, CountryCode, Continent) VALUES
 (N'United States', 'US', 'North America'), (N'Canada', 'CA', 'North America'),
 (N'Mexico', 'MX', 'North America'), (N'United Kingdom', 'GB', 'Europe'),
 (N'Germany', 'DE', 'Europe'), (N'France', 'FR', 'Europe'),
 (N'Netherlands', 'NL', 'Europe'), (N'Poland', 'PL', 'Europe'),
 (N'China', 'CN', 'Asia'), (N'Japan', 'JP', 'Asia'),
 (N'Vietnam', 'VN', 'Asia'), (N'India', 'IN', 'Asia'),
 (N'Brazil', 'BR', 'South America'), (N'Nigeria', 'NG', 'Africa'),
 (N'Australia', 'AU', 'Oceania');

/* =========================== ref.Regions =========================== */
;WITH RegionNames AS (
    SELECT * FROM (VALUES ('North'),('South'),('East'),('West'),('Central')) v(RegionSuffix)
)
INSERT INTO ref.Regions (RegionName, CountryID)
SELECT c.CountryName + ' ' + r.RegionSuffix, c.CountryID
FROM ref.Countries c
CROSS APPLY (SELECT TOP (2 + ABS(CHECKSUM(NEWID())) % 3) RegionSuffix FROM RegionNames ORDER BY NEWID()) r;

/* =========================== ref.Employees =========================== */
IF OBJECT_ID('tempdb..#FirstNames') IS NOT NULL DROP TABLE #FirstNames;
SELECT * INTO #FirstNames FROM (VALUES
 ('James'),('Mary'),('Robert'),('Patricia'),('John'),('Jennifer'),('Michael'),('Linda'),
 ('David'),('Elizabeth'),('Chidi'),('Amara'),('Wei'),('Yuki'),('Sofia'),('Lucas'),
 ('Fatima'),('Omar'),('Priya'),('Arjun'),('Hannah'),('Noah'),('Ava'),('Ethan')) v(FirstName);

IF OBJECT_ID('tempdb..#LastNames') IS NOT NULL DROP TABLE #LastNames;
SELECT * INTO #LastNames FROM (VALUES
 ('Smith'),('Johnson'),('Williams'),('Brown'),('Okafor'),('Chen'),('Kowalski'),('Silva'),
 ('Mueller'),('Nakamura'),('Garcia'),('Nguyen'),('Khan'),('Patel'),('Novak'),('Rossi')) v(LastName);

IF OBJECT_ID('tempdb..#Titles') IS NOT NULL DROP TABLE #Titles;
SELECT * INTO #Titles FROM (VALUES
 ('Warehouse Manager','Operations'), ('Procurement Analyst','Procurement'),
 ('Logistics Coordinator','Logistics'), ('Inventory Planner','Operations'),
 ('Supply Chain Director','Executive'), ('Buyer','Procurement'),
 ('Warehouse Associate','Operations'), ('Data Analyst','Analytics')) v(JobTitle, Department);

INSERT INTO ref.Employees (FirstName, LastName, JobTitle, Department, Email, HireDate, ManagerID, IsActive)
SELECT TOP (CAST(60 * @Scale AS INT))
    fn.FirstName, ln.LastName, t.JobTitle, t.Department,
    LOWER(fn.FirstName + '.' + ln.LastName + CAST(tly.N AS VARCHAR(10)) + '@supplychaincorp.com'),
    DATEADD(DAY, -ABS(CHECKSUM(NEWID())) % 2500, CAST(GETDATE() AS DATE)),
    NULL, 1
FROM #Tally tly
CROSS APPLY (SELECT TOP 1 FirstName FROM #FirstNames ORDER BY NEWID()) fn
CROSS APPLY (SELECT TOP 1 LastName FROM #LastNames ORDER BY NEWID()) ln
CROSS APPLY (SELECT TOP 1 JobTitle, Department FROM #Titles ORDER BY NEWID()) t
WHERE tly.N <= 500;

-- Assign ~10% of employees as managers of others (simple self-referencing hierarchy)
UPDATE e
SET ManagerID = m.EmployeeID
FROM ref.Employees e
CROSS APPLY (SELECT TOP 1 EmployeeID FROM ref.Employees WHERE Department = e.Department AND JobTitle LIKE '%Director%' ORDER BY NEWID()) m
WHERE e.JobTitle NOT LIKE '%Director%';

/* ======================= inv.ProductCategories ======================= */
INSERT INTO inv.ProductCategories (CategoryName, ParentCategoryID) VALUES
 (N'Raw Materials', NULL), (N'Components', NULL), (N'Finished Goods', NULL),
 (N'Packaging', NULL), (N'MRO Supplies', NULL);
INSERT INTO inv.ProductCategories (CategoryName, ParentCategoryID)
SELECT N'Electronics', CategoryID FROM inv.ProductCategories WHERE CategoryName = 'Components'
UNION ALL SELECT N'Mechanical', CategoryID FROM inv.ProductCategories WHERE CategoryName = 'Components'
UNION ALL SELECT N'Apparel', CategoryID FROM inv.ProductCategories WHERE CategoryName = 'Finished Goods'
UNION ALL SELECT N'Home Goods', CategoryID FROM inv.ProductCategories WHERE CategoryName = 'Finished Goods'
UNION ALL SELECT N'Metals', CategoryID FROM inv.ProductCategories WHERE CategoryName = 'Raw Materials'
UNION ALL SELECT N'Plastics', CategoryID FROM inv.ProductCategories WHERE CategoryName = 'Raw Materials';

/* =========================== inv.Warehouses =========================== */
INSERT INTO inv.Warehouses (WarehouseCode, WarehouseName, RegionID, CapacityUnits, OperatingCostMonthly, IsActive)
SELECT TOP (CAST(20 * @Scale AS INT))
    'WH-' + RIGHT('000' + CAST(tly.N AS VARCHAR(3)), 3),
    r.RegionName + ' Distribution Warehouse',
    r.RegionID,
    20000 + ABS(CHECKSUM(NEWID())) % 80000,
    CAST(50000 + (ABS(CHECKSUM(NEWID())) % 150000) AS DECIMAL(12,2)),
    1
FROM #Tally tly
CROSS APPLY (SELECT TOP 1 RegionID, RegionName FROM ref.Regions ORDER BY NEWID()) r
WHERE tly.N <= 40;

/* ===================== inv.DistributionCenters ===================== */
INSERT INTO inv.DistributionCenters (DCName, RegionID, WarehouseID, ThroughputPerDay)
SELECT TOP (CAST(15 * @Scale AS INT))
    w.WarehouseName + ' - DC',
    w.RegionID,
    w.WarehouseID,
    500 + ABS(CHECKSUM(NEWID())) % 4500
FROM inv.Warehouses w
ORDER BY NEWID();

/* =========================== inv.Products =========================== */
IF OBJECT_ID('tempdb..#ProductAdjectives') IS NOT NULL DROP TABLE #ProductAdjectives;
SELECT * INTO #ProductAdjectives FROM (VALUES ('Standard'),('Heavy-Duty'),('Compact'),('Industrial'),('Premium'),('Economy'),('Reinforced'),('Lightweight')) v(Adj);
IF OBJECT_ID('tempdb..#ProductNouns') IS NOT NULL DROP TABLE #ProductNouns;
SELECT * INTO #ProductNouns FROM (VALUES ('Bracket'),('Panel'),('Connector'),('Housing'),('Sensor'),('Fastener'),('Cable'),('Container'),('Valve'),('Motor'),('Frame'),('Coil')) v(Noun);

INSERT INTO inv.Products (ProductCode, ProductName, CategoryID, UnitCost, UnitPrice, ReorderPoint, ReorderQuantity, IsDiscontinued, CreatedDate)
SELECT TOP (CAST(1000 * @Scale AS INT))
    'SKU-' + RIGHT('00000' + CAST(tly.N AS VARCHAR(6)), 5),
    a.Adj + ' ' + n.Noun,
    c.CategoryID,
    cost = CAST(2 + (ABS(CHECKSUM(NEWID())) % 50000) / 100.0 AS DECIMAL(10,2)),
    0, -- placeholder, updated below
    20 + ABS(CHECKSUM(NEWID())) % 80,
    100 + ABS(CHECKSUM(NEWID())) % 400,
    CASE WHEN ABS(CHECKSUM(NEWID())) % 20 = 0 THEN 1 ELSE 0 END,
    DATEADD(DAY, -ABS(CHECKSUM(NEWID())) % 1500, CAST(GETDATE() AS DATE))
FROM #Tally tly
CROSS APPLY (SELECT TOP 1 Adj FROM #ProductAdjectives ORDER BY NEWID()) a
CROSS APPLY (SELECT TOP 1 Noun FROM #ProductNouns ORDER BY NEWID()) n
CROSS APPLY (SELECT TOP 1 CategoryID FROM inv.ProductCategories ORDER BY NEWID()) c
WHERE tly.N <= 1200;

-- Unit price = cost with a 25%-70% markup, computed after cost is populated
UPDATE inv.Products
SET UnitPrice = CAST(UnitCost * (1.25 + (ABS(CHECKSUM(NEWID())) % 45) / 100.0) AS DECIMAL(10,2));

/* =========================== inv.Inventory =========================== */
-- Each product is stocked in 2-6 random warehouses
INSERT INTO inv.Inventory (ProductID, WarehouseID, QuantityOnHand, LastCountDate, LastMovementDate)
SELECT p.ProductID, w.WarehouseID,
       ABS(CHECKSUM(NEWID())) % 5000,
       DATEADD(DAY, -ABS(CHECKSUM(NEWID())) % 60, CAST(GETDATE() AS DATE)),
       DATEADD(DAY, -ABS(CHECKSUM(NEWID())) % 200, CAST(GETDATE() AS DATE))
FROM inv.Products p
CROSS APPLY (SELECT TOP (2 + ABS(CHECKSUM(NEWID())) % 5) WarehouseID FROM inv.Warehouses ORDER BY NEWID()) w;

/* =========================== proc.Suppliers =========================== */
IF OBJECT_ID('tempdb..#SupplierNames') IS NOT NULL DROP TABLE #SupplierNames;
SELECT * INTO #SupplierNames FROM (VALUES
 ('Global'),('Apex'),('Summit'),('Pinnacle'),('Atlas'),('Vertex'),('Meridian'),('Horizon'),
 ('Nova'),('Quantum'),('Sterling'),('Anchor'),('Cascade'),('Fusion'),('Titan')) v(Prefix);

INSERT INTO proc.Suppliers (SupplierName, CountryID, SupplierRating, OnboardedDate, IsActive)
SELECT TOP (CAST(100 * @Scale AS INT))
    s.Prefix + ' ' + CASE ABS(CHECKSUM(NEWID())) % 4
        WHEN 0 THEN 'Manufacturing' WHEN 1 THEN 'Industries' WHEN 2 THEN 'Supply Co.' ELSE 'Materials Group' END,
    c.CountryID,
    CAST(2.5 + (ABS(CHECKSUM(NEWID())) % 250) / 100.0 AS DECIMAL(3,2)),
    DATEADD(DAY, -ABS(CHECKSUM(NEWID())) % 2000, CAST(GETDATE() AS DATE)),
    CASE WHEN ABS(CHECKSUM(NEWID())) % 15 = 0 THEN 0 ELSE 1 END
FROM #Tally tly
CROSS APPLY (SELECT TOP 1 Prefix FROM #SupplierNames ORDER BY NEWID()) s
CROSS APPLY (SELECT TOP 1 CountryID FROM ref.Countries ORDER BY NEWID()) c
WHERE tly.N <= 150;

/* ======================= proc.SupplierContacts ======================= */
INSERT INTO proc.SupplierContacts (SupplierID, ContactName, ContactRole, Email, Phone, IsPrimary)
SELECT s.SupplierID,
       fn.FirstName + ' ' + ln.LastName,
       CASE ABS(CHECKSUM(NEWID())) % 3 WHEN 0 THEN 'Account Manager' WHEN 1 THEN 'Sales Rep' ELSE 'Operations Lead' END,
       LOWER(fn.FirstName + '.' + ln.LastName + '@supplier.com'),
       '+1-555-' + RIGHT('0000' + CAST(ABS(CHECKSUM(NEWID())) % 10000 AS VARCHAR(4)), 4),
       1
FROM proc.Suppliers s
CROSS APPLY (SELECT TOP 1 FirstName FROM #FirstNames ORDER BY NEWID()) fn
CROSS APPLY (SELECT TOP 1 LastName FROM #LastNames ORDER BY NEWID()) ln;

/* =========================== logi.Carriers =========================== */
INSERT INTO logi.Carriers (CarrierName, ServiceLevel, ContactEmail) VALUES
 (N'FreightLine Global', 'GROUND', 'ops@freightline.com'),
 (N'SkyCargo Express', 'AIR', 'support@skycargo.com'),
 (N'OceanBridge Logistics', 'OCEAN', 'bookings@oceanbridge.com'),
 (N'RailForward', 'RAIL', 'info@railforward.com'),
 (N'RapidShip', 'EXPRESS', 'help@rapidship.com'),
 (N'ContiTrans', 'GROUND', 'contact@contitrans.com'),
 (N'BlueSky Air Freight', 'AIR', 'cs@blueskyfreight.com'),
 (N'PortLink Ocean', 'OCEAN', 'docs@portlink.com');

/* ===================== logi.TransportationRoutes ===================== */
INSERT INTO logi.TransportationRoutes (OriginWarehouseID, DestinationDCID, CarrierID, DistanceMiles, StandardCost, StandardTransitDays)
SELECT w.WarehouseID, d.DistributionCenterID, c.CarrierID,
       CAST(50 + ABS(CHECKSUM(NEWID())) % 4500 AS DECIMAL(8,2)),
       CAST(75 + (ABS(CHECKSUM(NEWID())) % 250000) / 100.0 AS DECIMAL(10,2)),
       1 + ABS(CHECKSUM(NEWID())) % 12
FROM inv.Warehouses w
CROSS JOIN inv.DistributionCenters d
CROSS APPLY (SELECT TOP 1 CarrierID FROM logi.Carriers ORDER BY NEWID()) c
WHERE ABS(CHECKSUM(NEWID())) % 3 = 0; -- keep the route matrix realistic, not every WH-DC pair

/* ========================= sales.Customers ========================= */
INSERT INTO sales.Customers (CustomerName, CountryID, CustomerSegment, SignupDate)
SELECT TOP (CAST(2000 * @Scale AS INT))
    'Customer ' + CAST(tly.N AS VARCHAR(10)) + ' ' +
        CASE ABS(CHECKSUM(NEWID())) % 3 WHEN 0 THEN 'LLC' WHEN 1 THEN 'Inc.' ELSE 'Group' END,
    c.CountryID,
    CASE ABS(CHECKSUM(NEWID())) % 4 WHEN 0 THEN 'RETAIL' WHEN 1 THEN 'WHOLESALE' WHEN 2 THEN 'ECOMMERCE' ELSE 'ENTERPRISE' END,
    DATEADD(DAY, -ABS(CHECKSUM(NEWID())) % 1800, CAST(GETDATE() AS DATE))
FROM #Tally tly
CROSS APPLY (SELECT TOP 1 CountryID FROM ref.Countries ORDER BY NEWID()) c
WHERE tly.N <= 2500;

/* ========================= proc.PurchaseOrders ========================= */
INSERT INTO proc.PurchaseOrders (SupplierID, WarehouseID, OrderDate, ExpectedDate, ReceivedDate, Status, CreatedBy)
SELECT
    s.SupplierID, w.WarehouseID,
    od.OrderDate,
    DATEADD(DAY, 3 + ABS(CHECKSUM(NEWID())) % 25, od.OrderDate) AS ExpectedDate,
    CASE WHEN ABS(CHECKSUM(NEWID())) % 10 < 8
         THEN DATEADD(DAY, (3 + ABS(CHECKSUM(NEWID())) % 25) + (ABS(CHECKSUM(NEWID())) % 7 - 3), od.OrderDate)
         ELSE NULL END AS ReceivedDate,
    CASE
        WHEN ABS(CHECKSUM(NEWID())) % 10 < 8 THEN 'RECEIVED'
        WHEN ABS(CHECKSUM(NEWID())) % 10 = 8 THEN 'PARTIAL'
        ELSE 'OPEN' END AS Status,
    e.EmployeeID
FROM #Tally tly
CROSS APPLY (SELECT TOP 1 SupplierID FROM proc.Suppliers ORDER BY NEWID()) s
CROSS APPLY (SELECT TOP 1 WarehouseID FROM inv.Warehouses ORDER BY NEWID()) w
CROSS APPLY (SELECT TOP 1 EmployeeID FROM ref.Employees ORDER BY NEWID()) e
CROSS APPLY (SELECT DATEADD(DAY, -ABS(CHECKSUM(NEWID())) % 1095, CAST(GETDATE() AS DATE)) AS OrderDate) od
WHERE tly.N <= CAST(25000 * @Scale AS INT);

INSERT INTO proc.PurchaseOrderDetails (PurchaseOrderID, ProductID, QuantityOrdered, QuantityReceived, UnitCost)
SELECT po.PurchaseOrderID, p.ProductID,
       qty.QuantityOrdered,
       CASE WHEN po.Status = 'RECEIVED' THEN qty.QuantityOrdered
            WHEN po.Status = 'PARTIAL' THEN CAST(qty.QuantityOrdered * 0.5 AS INT)
            ELSE 0 END,
       p.UnitCost
FROM proc.PurchaseOrders po
CROSS APPLY (SELECT TOP (1 + ABS(CHECKSUM(NEWID())) % 4) ProductID, UnitCost FROM inv.Products ORDER BY NEWID()) p
CROSS APPLY (SELECT 10 + ABS(CHECKSUM(NEWID())) % 490 AS QuantityOrdered) qty;

/* ===================== inv.InventoryTransactions ===================== */
INSERT INTO inv.InventoryTransactions (InventoryID, TransactionType, QuantityChange, TransactionDate, ReferenceType, ReferenceID, EmployeeID)
SELECT TOP (CAST(50000 * @Scale AS INT))
    i.InventoryID,
    t.TransactionType,
    CASE WHEN t.TransactionType IN ('RECEIPT','RETURN') THEN 10 + ABS(CHECKSUM(NEWID())) % 500
         ELSE -(10 + ABS(CHECKSUM(NEWID())) % 500) END,
    DATEADD(MINUTE, -ABS(CHECKSUM(NEWID())) % 1500000, SYSUTCDATETIME()),
    t.TransactionType,
    tly.N,
    e.EmployeeID
FROM #Tally tly
CROSS APPLY (SELECT TOP 1 InventoryID FROM inv.Inventory ORDER BY NEWID()) i
CROSS APPLY (SELECT TOP 1 EmployeeID FROM ref.Employees ORDER BY NEWID()) e
CROSS APPLY (SELECT TOP 1 TransactionType FROM (VALUES ('RECEIPT'),('SHIPMENT'),('ADJUSTMENT'),('RETURN'),('CYCLE_COUNT')) v(TransactionType) ORDER BY NEWID()) t
WHERE tly.N <= 70000;

/* ========================= sales.CustomerOrders ========================= */
INSERT INTO sales.CustomerOrders (CustomerID, DistributionCenterID, OrderDate, RequiredDate, ShippedDate, Status)
SELECT
    cu.CustomerID, dc.DistributionCenterID,
    od.OrderDate,
    DATEADD(DAY, 2 + ABS(CHECKSUM(NEWID())) % 10, od.OrderDate),
    CASE WHEN ABS(CHECKSUM(NEWID())) % 10 < 9
         THEN DATEADD(DAY, ABS(CHECKSUM(NEWID())) % 12, od.OrderDate) ELSE NULL END,
    CASE
        WHEN ABS(CHECKSUM(NEWID())) % 20 = 0 THEN 'CANCELLED'
        WHEN ABS(CHECKSUM(NEWID())) % 15 = 0 THEN 'BACKORDERED'
        WHEN ABS(CHECKSUM(NEWID())) % 10 < 8 THEN 'DELIVERED'
        ELSE 'SHIPPED' END
FROM #Tally tly
CROSS APPLY (SELECT TOP 1 CustomerID FROM sales.Customers ORDER BY NEWID()) cu
CROSS APPLY (SELECT TOP 1 DistributionCenterID FROM inv.DistributionCenters ORDER BY NEWID()) dc
CROSS APPLY (SELECT DATEADD(DAY, -ABS(CHECKSUM(NEWID())) % 1095, CAST(GETDATE() AS DATE)) AS OrderDate) od
WHERE tly.N <= CAST(100000 * @Scale AS INT);

INSERT INTO sales.CustomerOrderDetails (CustomerOrderID, ProductID, QuantityOrdered, QuantityShipped, UnitPrice)
SELECT co.CustomerOrderID, p.ProductID,
       qty.QuantityOrdered,
       CASE WHEN co.Status IN ('DELIVERED','SHIPPED') THEN qty.QuantityOrdered
            WHEN co.Status = 'BACKORDERED' THEN CAST(qty.QuantityOrdered * 0.3 AS INT)
            ELSE 0 END,
       p.UnitPrice
FROM sales.CustomerOrders co
CROSS APPLY (SELECT TOP (1 + ABS(CHECKSUM(NEWID())) % 3) ProductID, UnitPrice FROM inv.Products ORDER BY NEWID()) p
CROSS APPLY (SELECT 1 + ABS(CHECKSUM(NEWID())) % 25 AS QuantityOrdered) qty;

/* =========================== logi.Shipments =========================== */
INSERT INTO logi.Shipments (RouteID, ShipDate, ExpectedArrival, ActualArrival, FreightCost, Status)
SELECT TOP (CAST(40000 * @Scale AS INT))
    r.RouteID,
    sd.ShipDate,
    DATEADD(DAY, r.StandardTransitDays, sd.ShipDate),
    CASE WHEN ABS(CHECKSUM(NEWID())) % 10 < 8
         THEN DATEADD(DAY, r.StandardTransitDays + (ABS(CHECKSUM(NEWID())) % 5 - 2), sd.ShipDate)
         ELSE NULL END,
    CAST(r.StandardCost * (0.9 + (ABS(CHECKSUM(NEWID())) % 30) / 100.0) AS DECIMAL(10,2)),
    CASE
        WHEN ABS(CHECKSUM(NEWID())) % 20 = 0 THEN 'CANCELLED'
        WHEN ABS(CHECKSUM(NEWID())) % 12 = 0 THEN 'DELAYED'
        WHEN ABS(CHECKSUM(NEWID())) % 10 < 7 THEN 'DELIVERED'
        ELSE 'IN_TRANSIT' END
FROM #Tally tly
CROSS APPLY (SELECT TOP 1 RouteID, StandardTransitDays, StandardCost FROM logi.TransportationRoutes ORDER BY NEWID()) r
CROSS APPLY (SELECT DATEADD(DAY, -ABS(CHECKSUM(NEWID())) % 1095, CAST(GETDATE() AS DATE)) AS ShipDate) sd
WHERE tly.N <= 55000;

INSERT INTO logi.ShipmentDetails (ShipmentID, ProductID, Quantity)
SELECT sh.ShipmentID, p.ProductID, 5 + ABS(CHECKSUM(NEWID())) % 200
FROM logi.Shipments sh
CROSS APPLY (SELECT TOP (1 + ABS(CHECKSUM(NEWID())) % 3) ProductID FROM inv.Products ORDER BY NEWID()) p;

/* =========================== sales.Returns =========================== */
INSERT INTO sales.Returns (CustomerOrderDetailID, ReturnDate, QuantityReturned, Reason)
SELECT cod.CustomerOrderDetailID,
       DATEADD(DAY, 3 + ABS(CHECKSUM(NEWID())) % 30, co.OrderDate),
       1 + ABS(CHECKSUM(NEWID())) % cod.QuantityShipped,
       (SELECT TOP 1 Reason FROM (VALUES ('DEFECTIVE'),('WRONG_ITEM'),('NOT_NEEDED'),('DAMAGED_IN_TRANSIT'),('LATE_DELIVERY'),('OTHER')) v(Reason) ORDER BY NEWID())
FROM sales.CustomerOrderDetails cod
JOIN sales.CustomerOrders co ON co.CustomerOrderID = cod.CustomerOrderID
WHERE cod.QuantityShipped > 0
  AND ABS(CHECKSUM(NEWID())) % 20 = 0; -- roughly a 5% return rate

PRINT 'Sample data generation complete.';
GO
