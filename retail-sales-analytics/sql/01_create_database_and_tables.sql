/* ============================================================
   RETAIL SALES ANALYTICS
   01_create_database_and_tables.sql
   Purpose : Create the database and a normalized (3NF) schema
   Engine  : Microsoft SQL Server (T-SQL)
   ============================================================ */

IF DB_ID('RetailSalesAnalytics') IS NOT NULL
BEGIN
    ALTER DATABASE RetailSalesAnalytics SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE RetailSalesAnalytics;
END
GO

CREATE DATABASE RetailSalesAnalytics;
GO

USE RetailSalesAnalytics;
GO

/* ------------------------------------------------------------
   REFERENCE / LOOKUP TABLES
   ------------------------------------------------------------ */

CREATE TABLE Regions (
    RegionID        INT IDENTITY(1,1) PRIMARY KEY,
    RegionName      NVARCHAR(50)  NOT NULL UNIQUE,
    Country         NVARCHAR(50)  NOT NULL DEFAULT 'USA'
);

CREATE TABLE Stores (
    StoreID         INT IDENTITY(1,1) PRIMARY KEY,
    StoreName       NVARCHAR(100) NOT NULL,
    StoreType       NVARCHAR(20)  NOT NULL DEFAULT 'Physical'
                        CHECK (StoreType IN ('Physical','Online')),
    RegionID        INT NOT NULL FOREIGN KEY REFERENCES Regions(RegionID),
    OpenDate        DATE NOT NULL DEFAULT '2015-01-01',
    IsActive        BIT  NOT NULL DEFAULT 1
);

CREATE TABLE Suppliers (
    SupplierID      INT IDENTITY(1,1) PRIMARY KEY,
    SupplierName    NVARCHAR(100) NOT NULL,
    ContactEmail    NVARCHAR(100) NULL,
    Country         NVARCHAR(50)  NOT NULL DEFAULT 'USA'
);

CREATE TABLE Brands (
    BrandID         INT IDENTITY(1,1) PRIMARY KEY,
    BrandName       NVARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE Categories (
    CategoryID      INT IDENTITY(1,1) PRIMARY KEY,
    CategoryName    NVARCHAR(100) NOT NULL UNIQUE,
    ParentCategoryID INT NULL FOREIGN KEY REFERENCES Categories(CategoryID)
);

/* ------------------------------------------------------------
   CORE ENTITY TABLES
   ------------------------------------------------------------ */

CREATE TABLE Products (
    ProductID       INT IDENTITY(1,1) PRIMARY KEY,
    ProductName     NVARCHAR(150) NOT NULL,
    CategoryID      INT NOT NULL FOREIGN KEY REFERENCES Categories(CategoryID),
    BrandID         INT NOT NULL FOREIGN KEY REFERENCES Brands(BrandID),
    SupplierID      INT NOT NULL FOREIGN KEY REFERENCES Suppliers(SupplierID),
    UnitCost        DECIMAL(10,2) NOT NULL CHECK (UnitCost >= 0),
    UnitPrice       DECIMAL(10,2) NOT NULL CHECK (UnitPrice >= 0),
    IsDiscontinued  BIT NOT NULL DEFAULT 0,
    CreatedDate     DATE NOT NULL DEFAULT GETDATE()
);

CREATE TABLE Customers (
    CustomerID      INT IDENTITY(1,1) PRIMARY KEY,
    FirstName       NVARCHAR(50) NOT NULL,
    LastName        NVARCHAR(50) NOT NULL,
    Email           NVARCHAR(100) NULL UNIQUE,
    Phone           NVARCHAR(20) NULL,
    DateOfBirth     DATE NULL,
    Gender          CHAR(1) NULL CHECK (Gender IN ('M','F')),
    RegionID        INT NOT NULL FOREIGN KEY REFERENCES Regions(RegionID),
    SignupDate      DATE NOT NULL DEFAULT GETDATE(),
    IsActive        BIT NOT NULL DEFAULT 1
);

CREATE TABLE Employees (
    EmployeeID      INT IDENTITY(1,1) PRIMARY KEY,
    FirstName       NVARCHAR(50) NOT NULL,
    LastName        NVARCHAR(50) NOT NULL,
    StoreID         INT NOT NULL FOREIGN KEY REFERENCES Stores(StoreID),
    JobTitle        NVARCHAR(50) NOT NULL DEFAULT 'Sales Associate',
    HireDate        DATE NOT NULL,
    ManagerID       INT NULL FOREIGN KEY REFERENCES Employees(EmployeeID),
    IsActive        BIT NOT NULL DEFAULT 1
);

CREATE TABLE Promotions (
    PromotionID     INT IDENTITY(1,1) PRIMARY KEY,
    PromotionName   NVARCHAR(100) NOT NULL,
    DiscountPercent DECIMAL(5,2) NOT NULL CHECK (DiscountPercent BETWEEN 0 AND 100),
    StartDate       DATE NOT NULL,
    EndDate         DATE NOT NULL,
    CHECK (EndDate >= StartDate)
);

CREATE TABLE Inventory (
    InventoryID     INT IDENTITY(1,1) PRIMARY KEY,
    ProductID       INT NOT NULL FOREIGN KEY REFERENCES Products(ProductID),
    StoreID         INT NOT NULL FOREIGN KEY REFERENCES Stores(StoreID),
    QuantityOnHand  INT NOT NULL DEFAULT 0 CHECK (QuantityOnHand >= 0),
    ReorderLevel    INT NOT NULL DEFAULT 20,
    LastRestockDate DATE NULL,
    CONSTRAINT UQ_Inventory_Product_Store UNIQUE (ProductID, StoreID)
);

/* ------------------------------------------------------------
   TRANSACTIONAL TABLES
   ------------------------------------------------------------ */

CREATE TABLE Sales (
    SaleID          INT IDENTITY(1,1) PRIMARY KEY,
    CustomerID      INT NOT NULL FOREIGN KEY REFERENCES Customers(CustomerID),
    StoreID         INT NOT NULL FOREIGN KEY REFERENCES Stores(StoreID),
    EmployeeID      INT NULL FOREIGN KEY REFERENCES Employees(EmployeeID),
    PromotionID     INT NULL FOREIGN KEY REFERENCES Promotions(PromotionID),
    SaleDate        DATETIME NOT NULL DEFAULT GETDATE(),
    PaymentMethod   NVARCHAR(20) NOT NULL DEFAULT 'Credit Card'
                        CHECK (PaymentMethod IN ('Credit Card','Debit Card','Cash','Gift Card','Online Wallet')),
    OrderStatus     NVARCHAR(20) NOT NULL DEFAULT 'Completed'
                        CHECK (OrderStatus IN ('Completed','Returned','Cancelled'))
);

CREATE TABLE SalesDetails (
    SalesDetailID   INT IDENTITY(1,1) PRIMARY KEY,
    SaleID          INT NOT NULL FOREIGN KEY REFERENCES Sales(SaleID),
    ProductID       INT NOT NULL FOREIGN KEY REFERENCES Products(ProductID),
    Quantity        INT NOT NULL CHECK (Quantity > 0),
    UnitPriceAtSale DECIMAL(10,2) NOT NULL CHECK (UnitPriceAtSale >= 0),
    DiscountPercent DECIMAL(5,2) NOT NULL DEFAULT 0 CHECK (DiscountPercent BETWEEN 0 AND 100)
);

CREATE TABLE Payments (
    PaymentID       INT IDENTITY(1,1) PRIMARY KEY,
    SaleID          INT NOT NULL FOREIGN KEY REFERENCES Sales(SaleID),
    AmountPaid      DECIMAL(12,2) NOT NULL CHECK (AmountPaid >= 0),
    PaymentDate     DATETIME NOT NULL DEFAULT GETDATE(),
    TransactionRef  NVARCHAR(50) NULL
);

GO

/* ------------------------------------------------------------
   INDEXES for query performance
   ------------------------------------------------------------ */
CREATE INDEX IX_Sales_CustomerID   ON Sales(CustomerID);
CREATE INDEX IX_Sales_StoreID      ON Sales(StoreID);
CREATE INDEX IX_Sales_SaleDate     ON Sales(SaleDate);
CREATE INDEX IX_SalesDetails_SaleID    ON SalesDetails(SaleID);
CREATE INDEX IX_SalesDetails_ProductID ON SalesDetails(ProductID);
CREATE INDEX IX_Products_CategoryID    ON Products(CategoryID);
CREATE INDEX IX_Products_BrandID       ON Products(BrandID);
CREATE INDEX IX_Customers_RegionID     ON Customers(RegionID);
GO
