/* ============================================================================
   Supply Chain Performance Dashboard
   Script 03: Indexes
   ============================================================================
   Notes:
     Clustered indexes already exist on every PRIMARY KEY (default behavior).
     The indexes below are non-clustered / composite indexes that support the
     most common filter, join and sort patterns used throughout the reporting
     queries in this project.
   ============================================================================ */

USE SupplyChainDB;
GO

-- Inventory lookups by product and warehouse (used constantly for stock checks)
CREATE NONCLUSTERED INDEX IX_Inventory_Product
    ON inv.Inventory (ProductID) INCLUDE (QuantityOnHand, WarehouseID);
GO

CREATE NONCLUSTERED INDEX IX_Inventory_Warehouse
    ON inv.Inventory (WarehouseID) INCLUDE (QuantityOnHand, ProductID);
GO

-- InventoryTransactions is the largest table; support date range scans and type filters
CREATE NONCLUSTERED INDEX IX_InvTxn_Date_Type
    ON inv.InventoryTransactions (TransactionDate, TransactionType) INCLUDE (InventoryID, QuantityChange);
GO

CREATE NONCLUSTERED INDEX IX_InvTxn_Inventory
    ON inv.InventoryTransactions (InventoryID, TransactionDate);
GO

-- Purchase order performance: supplier lead-time and on-time delivery analysis
CREATE NONCLUSTERED INDEX IX_PO_Supplier_Dates
    ON proc.PurchaseOrders (SupplierID, OrderDate, ExpectedDate, ReceivedDate) INCLUDE (Status, WarehouseID);
GO

CREATE NONCLUSTERED INDEX IX_POD_PurchaseOrder
    ON proc.PurchaseOrderDetails (PurchaseOrderID) INCLUDE (ProductID, QuantityOrdered, QuantityReceived, UnitCost);
GO

-- Shipment performance and delay analysis
CREATE NONCLUSTERED INDEX IX_Shipments_Route_Dates
    ON logi.Shipments (RouteID, ShipDate, ExpectedArrival, ActualArrival) INCLUDE (Status, FreightCost);
GO

CREATE NONCLUSTERED INDEX IX_ShipDetail_Shipment
    ON logi.ShipmentDetails (ShipmentID) INCLUDE (ProductID, Quantity);
GO

-- Customer order fulfillment and revenue queries
CREATE NONCLUSTERED INDEX IX_CO_Customer_Dates
    ON sales.CustomerOrders (CustomerID, OrderDate, RequiredDate, ShippedDate) INCLUDE (Status, DistributionCenterID);
GO

CREATE NONCLUSTERED INDEX IX_COD_Order
    ON sales.CustomerOrderDetails (CustomerOrderID) INCLUDE (ProductID, QuantityOrdered, QuantityShipped, UnitPrice);
GO

CREATE NONCLUSTERED INDEX IX_COD_Product
    ON sales.CustomerOrderDetails (ProductID) INCLUDE (UnitPrice, QuantityOrdered);
GO

-- Returns analysis by product and reason
CREATE NONCLUSTERED INDEX IX_Returns_COD
    ON sales.Returns (CustomerOrderDetailID) INCLUDE (ReturnDate, QuantityReturned, Reason);
GO

-- Product lookups by category, used by EDA and category-level rollups
CREATE NONCLUSTERED INDEX IX_Products_Category
    ON inv.Products (CategoryID) INCLUDE (ProductName, UnitCost, UnitPrice, IsDiscontinued);
GO

-- Routes by carrier, used for carrier performance comparison
CREATE NONCLUSTERED INDEX IX_Routes_Carrier
    ON logi.TransportationRoutes (CarrierID) INCLUDE (OriginWarehouseID, DestinationDCID, StandardCost);
GO

PRINT 'Non-clustered indexes created.';
GO
