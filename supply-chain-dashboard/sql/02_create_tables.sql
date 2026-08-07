/* ============================================================================
   Supply Chain Performance Dashboard
   Script 02: Table Creation (3NF)
   ============================================================================
   Domain grouping:
     ref   -> Countries, Regions, Employees
     proc  -> Suppliers, SupplierContacts, PurchaseOrders, PurchaseOrderDetails
     inv   -> ProductCategories, Products, Warehouses, DistributionCenters,
              Inventory, InventoryTransactions
     logi  -> Carriers, TransportationRoutes, Shipments, ShipmentDetails
     sales -> Customers, CustomerOrders, CustomerOrderDetails, Returns
     audit -> PurchaseOrderAudit, ShipmentAudit, DeletedTransactionLog
   ============================================================================ */

USE SupplyChainDB;
GO

/* -------------------------------- ref -------------------------------- */

CREATE TABLE ref.Countries (
    CountryID       INT             IDENTITY(1,1) PRIMARY KEY,
    CountryName     NVARCHAR(100)   NOT NULL UNIQUE,
    CountryCode     CHAR(2)         NOT NULL UNIQUE,
    Continent       NVARCHAR(50)    NOT NULL
);
GO

CREATE TABLE ref.Regions (
    RegionID        INT             IDENTITY(1,1) PRIMARY KEY,
    RegionName      NVARCHAR(100)   NOT NULL,
    CountryID       INT             NOT NULL
        CONSTRAINT FK_Regions_Countries REFERENCES ref.Countries(CountryID),
    CONSTRAINT UQ_Regions UNIQUE (RegionName, CountryID)
);
GO

CREATE TABLE ref.Employees (
    EmployeeID      INT             IDENTITY(1,1) PRIMARY KEY,
    FirstName       NVARCHAR(50)    NOT NULL,
    LastName        NVARCHAR(50)    NOT NULL,
    JobTitle        NVARCHAR(100)   NOT NULL,
    Department      NVARCHAR(50)    NOT NULL,
    Email           NVARCHAR(150)   NOT NULL UNIQUE,
    HireDate        DATE            NOT NULL,
    ManagerID       INT             NULL
        CONSTRAINT FK_Employees_Manager REFERENCES ref.Employees(EmployeeID),
    IsActive        BIT             NOT NULL CONSTRAINT DF_Employees_Active DEFAULT (1)
);
GO

/* -------------------------------- inv -------------------------------- */

CREATE TABLE inv.ProductCategories (
    CategoryID      INT             IDENTITY(1,1) PRIMARY KEY,
    CategoryName    NVARCHAR(100)   NOT NULL UNIQUE,
    ParentCategoryID INT            NULL
        CONSTRAINT FK_Category_Parent REFERENCES inv.ProductCategories(CategoryID)
);
GO

CREATE TABLE inv.Warehouses (
    WarehouseID     INT             IDENTITY(1,1) PRIMARY KEY,
    WarehouseCode   VARCHAR(15)     NOT NULL UNIQUE,
    WarehouseName   NVARCHAR(100)   NOT NULL,
    RegionID        INT             NOT NULL
        CONSTRAINT FK_Warehouses_Regions REFERENCES ref.Regions(RegionID),
    CapacityUnits   INT             NOT NULL
        CONSTRAINT CK_Warehouses_Capacity CHECK (CapacityUnits > 0),
    OperatingCostMonthly DECIMAL(12,2) NOT NULL
        CONSTRAINT CK_Warehouses_Cost CHECK (OperatingCostMonthly >= 0),
    IsActive        BIT             NOT NULL CONSTRAINT DF_Warehouses_Active DEFAULT (1)
);
GO

CREATE TABLE inv.DistributionCenters (
    DistributionCenterID INT        IDENTITY(1,1) PRIMARY KEY,
    DCName          NVARCHAR(100)   NOT NULL,
    RegionID        INT             NOT NULL
        CONSTRAINT FK_DC_Regions REFERENCES ref.Regions(RegionID),
    WarehouseID     INT             NOT NULL
        CONSTRAINT FK_DC_Warehouses REFERENCES inv.Warehouses(WarehouseID),
    ThroughputPerDay INT            NOT NULL
        CONSTRAINT CK_DC_Throughput CHECK (ThroughputPerDay >= 0)
);
GO

CREATE TABLE inv.Products (
    ProductID       INT             IDENTITY(1,1) PRIMARY KEY,
    ProductCode     VARCHAR(20)     NOT NULL UNIQUE,
    ProductName     NVARCHAR(150)   NOT NULL,
    CategoryID      INT             NOT NULL
        CONSTRAINT FK_Products_Category REFERENCES inv.ProductCategories(CategoryID),
    UnitCost        DECIMAL(10,2)   NOT NULL CONSTRAINT CK_Products_UnitCost CHECK (UnitCost >= 0),
    UnitPrice       DECIMAL(10,2)   NOT NULL CONSTRAINT CK_Products_UnitPrice CHECK (UnitPrice >= 0),
    ReorderPoint    INT             NOT NULL CONSTRAINT DF_Products_Reorder DEFAULT (50),
    ReorderQuantity INT             NOT NULL CONSTRAINT DF_Products_ReorderQty DEFAULT (200),
    IsDiscontinued  BIT             NOT NULL CONSTRAINT DF_Products_Discontinued DEFAULT (0),
    CreatedDate     DATETIME2       NOT NULL CONSTRAINT DF_Products_Created DEFAULT (SYSUTCDATETIME())
);
GO

CREATE TABLE inv.Inventory (
    InventoryID     INT             IDENTITY(1,1) PRIMARY KEY,
    ProductID       INT             NOT NULL
        CONSTRAINT FK_Inventory_Products REFERENCES inv.Products(ProductID),
    WarehouseID     INT             NOT NULL
        CONSTRAINT FK_Inventory_Warehouses REFERENCES inv.Warehouses(WarehouseID),
    QuantityOnHand  INT             NOT NULL CONSTRAINT CK_Inventory_Qty CHECK (QuantityOnHand >= 0),
    LastCountDate   DATE            NULL,
    LastMovementDate DATE           NULL,
    CONSTRAINT UQ_Inventory_Product_Warehouse UNIQUE (ProductID, WarehouseID)
);
GO

CREATE TABLE inv.InventoryTransactions (
    TransactionID   BIGINT          IDENTITY(1,1) PRIMARY KEY,
    InventoryID     INT             NOT NULL
        CONSTRAINT FK_InvTxn_Inventory REFERENCES inv.Inventory(InventoryID),
    TransactionType VARCHAR(20)     NOT NULL
        CONSTRAINT CK_InvTxn_Type CHECK (TransactionType IN ('RECEIPT','SHIPMENT','ADJUSTMENT','RETURN','CYCLE_COUNT')),
    QuantityChange  INT             NOT NULL,
    TransactionDate DATETIME2       NOT NULL CONSTRAINT DF_InvTxn_Date DEFAULT (SYSUTCDATETIME()),
    ReferenceType   VARCHAR(20)     NULL,
    ReferenceID     BIGINT          NULL,
    EmployeeID      INT             NULL
        CONSTRAINT FK_InvTxn_Employee REFERENCES ref.Employees(EmployeeID)
);
GO

/* -------------------------------- proc -------------------------------- */

CREATE TABLE proc.Suppliers (
    SupplierID      INT             IDENTITY(1,1) PRIMARY KEY,
    SupplierName    NVARCHAR(150)   NOT NULL,
    CountryID       INT             NOT NULL
        CONSTRAINT FK_Suppliers_Countries REFERENCES ref.Countries(CountryID),
    SupplierRating  DECIMAL(3,2)    NOT NULL
        CONSTRAINT CK_Suppliers_Rating CHECK (SupplierRating BETWEEN 0 AND 5),
    OnboardedDate   DATE            NOT NULL,
    IsActive        BIT             NOT NULL CONSTRAINT DF_Suppliers_Active DEFAULT (1)
);
GO

CREATE TABLE proc.SupplierContacts (
    ContactID       INT             IDENTITY(1,1) PRIMARY KEY,
    SupplierID      INT             NOT NULL
        CONSTRAINT FK_Contacts_Suppliers REFERENCES proc.Suppliers(SupplierID),
    ContactName     NVARCHAR(100)   NOT NULL,
    ContactRole     NVARCHAR(50)    NULL,
    Email           NVARCHAR(150)   NULL,
    Phone           VARCHAR(30)     NULL,
    IsPrimary       BIT             NOT NULL CONSTRAINT DF_Contacts_Primary DEFAULT (0)
);
GO

CREATE TABLE proc.PurchaseOrders (
    PurchaseOrderID INT             IDENTITY(1,1) PRIMARY KEY,
    SupplierID      INT             NOT NULL
        CONSTRAINT FK_PO_Suppliers REFERENCES proc.Suppliers(SupplierID),
    WarehouseID     INT             NOT NULL
        CONSTRAINT FK_PO_Warehouses REFERENCES inv.Warehouses(WarehouseID),
    OrderDate       DATE            NOT NULL,
    ExpectedDate    DATE            NOT NULL,
    ReceivedDate    DATE            NULL,
    Status          VARCHAR(20)     NOT NULL
        CONSTRAINT CK_PO_Status CHECK (Status IN ('OPEN','PARTIAL','RECEIVED','CANCELLED')),
    CreatedBy       INT             NULL
        CONSTRAINT FK_PO_Employee REFERENCES ref.Employees(EmployeeID),
    CONSTRAINT CK_PO_Dates CHECK (ExpectedDate >= OrderDate)
);
GO

CREATE TABLE proc.PurchaseOrderDetails (
    PurchaseOrderDetailID INT       IDENTITY(1,1) PRIMARY KEY,
    PurchaseOrderID INT             NOT NULL
        CONSTRAINT FK_POD_PO REFERENCES proc.PurchaseOrders(PurchaseOrderID),
    ProductID       INT             NOT NULL
        CONSTRAINT FK_POD_Products REFERENCES inv.Products(ProductID),
    QuantityOrdered INT             NOT NULL CONSTRAINT CK_POD_QtyOrdered CHECK (QuantityOrdered > 0),
    QuantityReceived INT            NOT NULL CONSTRAINT DF_POD_QtyReceived DEFAULT (0),
    UnitCost        DECIMAL(10,2)   NOT NULL CONSTRAINT CK_POD_UnitCost CHECK (UnitCost >= 0)
);
GO

/* -------------------------------- logi -------------------------------- */

CREATE TABLE logi.Carriers (
    CarrierID       INT             IDENTITY(1,1) PRIMARY KEY,
    CarrierName     NVARCHAR(100)   NOT NULL UNIQUE,
    ServiceLevel    VARCHAR(20)     NOT NULL
        CONSTRAINT CK_Carrier_Service CHECK (ServiceLevel IN ('GROUND','AIR','OCEAN','RAIL','EXPRESS')),
    ContactEmail    NVARCHAR(150)   NULL
);
GO

CREATE TABLE logi.TransportationRoutes (
    RouteID         INT             IDENTITY(1,1) PRIMARY KEY,
    OriginWarehouseID INT           NOT NULL
        CONSTRAINT FK_Route_Origin REFERENCES inv.Warehouses(WarehouseID),
    DestinationDCID INT             NOT NULL
        CONSTRAINT FK_Route_Destination REFERENCES inv.DistributionCenters(DistributionCenterID),
    CarrierID       INT             NOT NULL
        CONSTRAINT FK_Route_Carrier REFERENCES logi.Carriers(CarrierID),
    DistanceMiles   DECIMAL(8,2)    NOT NULL CONSTRAINT CK_Route_Distance CHECK (DistanceMiles > 0),
    StandardCost    DECIMAL(10,2)   NOT NULL CONSTRAINT CK_Route_Cost CHECK (StandardCost >= 0),
    StandardTransitDays INT         NOT NULL CONSTRAINT CK_Route_Transit CHECK (StandardTransitDays > 0)
);
GO

CREATE TABLE logi.Shipments (
    ShipmentID      INT             IDENTITY(1,1) PRIMARY KEY,
    RouteID         INT             NOT NULL
        CONSTRAINT FK_Shipment_Route REFERENCES logi.TransportationRoutes(RouteID),
    ShipDate        DATE            NOT NULL,
    ExpectedArrival DATE            NOT NULL,
    ActualArrival   DATE            NULL,
    FreightCost     DECIMAL(10,2)   NOT NULL CONSTRAINT CK_Shipment_Freight CHECK (FreightCost >= 0),
    Status          VARCHAR(20)     NOT NULL
        CONSTRAINT CK_Shipment_Status CHECK (Status IN ('PLANNED','IN_TRANSIT','DELIVERED','DELAYED','CANCELLED')),
    CONSTRAINT CK_Shipment_Dates CHECK (ExpectedArrival >= ShipDate)
);
GO

CREATE TABLE logi.ShipmentDetails (
    ShipmentDetailID INT            IDENTITY(1,1) PRIMARY KEY,
    ShipmentID      INT             NOT NULL
        CONSTRAINT FK_ShipDetail_Shipment REFERENCES logi.Shipments(ShipmentID),
    ProductID       INT             NOT NULL
        CONSTRAINT FK_ShipDetail_Product REFERENCES inv.Products(ProductID),
    Quantity        INT             NOT NULL CONSTRAINT CK_ShipDetail_Qty CHECK (Quantity > 0)
);
GO

/* -------------------------------- sales -------------------------------- */

CREATE TABLE sales.Customers (
    CustomerID      INT             IDENTITY(1,1) PRIMARY KEY,
    CustomerName    NVARCHAR(150)   NOT NULL,
    CountryID       INT             NOT NULL
        CONSTRAINT FK_Customers_Countries REFERENCES ref.Countries(CountryID),
    CustomerSegment VARCHAR(20)     NOT NULL
        CONSTRAINT CK_Customer_Segment CHECK (CustomerSegment IN ('RETAIL','WHOLESALE','ECOMMERCE','ENTERPRISE')),
    SignupDate      DATE            NOT NULL
);
GO

CREATE TABLE sales.CustomerOrders (
    CustomerOrderID INT             IDENTITY(1,1) PRIMARY KEY,
    CustomerID      INT             NOT NULL
        CONSTRAINT FK_CO_Customers REFERENCES sales.Customers(CustomerID),
    DistributionCenterID INT        NOT NULL
        CONSTRAINT FK_CO_DC REFERENCES inv.DistributionCenters(DistributionCenterID),
    OrderDate       DATE            NOT NULL,
    RequiredDate    DATE            NOT NULL,
    ShippedDate     DATE            NULL,
    Status          VARCHAR(20)     NOT NULL
        CONSTRAINT CK_CO_Status CHECK (Status IN ('OPEN','SHIPPED','DELIVERED','CANCELLED','BACKORDERED')),
    CONSTRAINT CK_CO_Dates CHECK (RequiredDate >= OrderDate)
);
GO

CREATE TABLE sales.CustomerOrderDetails (
    CustomerOrderDetailID INT       IDENTITY(1,1) PRIMARY KEY,
    CustomerOrderID INT             NOT NULL
        CONSTRAINT FK_COD_CO REFERENCES sales.CustomerOrders(CustomerOrderID),
    ProductID       INT             NOT NULL
        CONSTRAINT FK_COD_Products REFERENCES inv.Products(ProductID),
    QuantityOrdered INT             NOT NULL CONSTRAINT CK_COD_QtyOrdered CHECK (QuantityOrdered > 0),
    QuantityShipped INT             NOT NULL CONSTRAINT DF_COD_QtyShipped DEFAULT (0),
    UnitPrice       DECIMAL(10,2)   NOT NULL CONSTRAINT CK_COD_UnitPrice CHECK (UnitPrice >= 0)
);
GO

CREATE TABLE sales.Returns (
    ReturnID        INT             IDENTITY(1,1) PRIMARY KEY,
    CustomerOrderDetailID INT        NOT NULL
        CONSTRAINT FK_Returns_COD REFERENCES sales.CustomerOrderDetails(CustomerOrderDetailID),
    ReturnDate      DATE            NOT NULL,
    QuantityReturned INT            NOT NULL CONSTRAINT CK_Returns_Qty CHECK (QuantityReturned > 0),
    Reason          VARCHAR(30)     NOT NULL
        CONSTRAINT CK_Returns_Reason CHECK (Reason IN ('DEFECTIVE','WRONG_ITEM','NOT_NEEDED','DAMAGED_IN_TRANSIT','LATE_DELIVERY','OTHER'))
);
GO

/* -------------------------------- audit -------------------------------- */

CREATE TABLE audit.PurchaseOrderAudit (
    AuditID         BIGINT          IDENTITY(1,1) PRIMARY KEY,
    PurchaseOrderID INT             NOT NULL,
    ChangedColumn   NVARCHAR(50)    NOT NULL,
    OldValue        NVARCHAR(200)   NULL,
    NewValue        NVARCHAR(200)   NULL,
    ChangedAt       DATETIME2       NOT NULL CONSTRAINT DF_POAudit_Date DEFAULT (SYSUTCDATETIME())
);
GO

CREATE TABLE audit.ShipmentAudit (
    AuditID         BIGINT          IDENTITY(1,1) PRIMARY KEY,
    ShipmentID      INT             NOT NULL,
    ChangedColumn   NVARCHAR(50)    NOT NULL,
    OldValue        NVARCHAR(200)   NULL,
    NewValue        NVARCHAR(200)   NULL,
    ChangedAt       DATETIME2       NOT NULL CONSTRAINT DF_ShipAudit_Date DEFAULT (SYSUTCDATETIME())
);
GO

CREATE TABLE audit.DeletedTransactionLog (
    LogID           BIGINT          IDENTITY(1,1) PRIMARY KEY,
    SourceTable     NVARCHAR(100)   NOT NULL,
    SourceKeyValue  NVARCHAR(100)   NOT NULL,
    DeletedRowJson  NVARCHAR(MAX)   NULL,
    DeletedAt       DATETIME2       NOT NULL CONSTRAINT DF_DeletedLog_Date DEFAULT (SYSUTCDATETIME())
);
GO

PRINT 'All tables created successfully (21 tables across 6 schemas).';
GO
