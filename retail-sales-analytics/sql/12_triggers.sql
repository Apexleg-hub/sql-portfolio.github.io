/* ============================================================
   12_triggers.sql
   Purpose: Automate inventory updates and auditing
   ============================================================ */
USE RetailSalesAnalytics;
GO

-- Audit table for sales changes
IF OBJECT_ID('SalesAudit') IS NOT NULL DROP TABLE SalesAudit;
CREATE TABLE SalesAudit (
    AuditID     INT IDENTITY(1,1) PRIMARY KEY,
    SaleID      INT NOT NULL,
    Action      NVARCHAR(10) NOT NULL,
    ChangedBy   NVARCHAR(100) NOT NULL DEFAULT SUSER_SNAME(),
    ChangedAt   DATETIME NOT NULL DEFAULT GETDATE(),
    OldStatus   NVARCHAR(20) NULL,
    NewStatus   NVARCHAR(20) NULL
);
GO

-- Log table for deleted sales line items
IF OBJECT_ID('SalesDetailsDeletedLog') IS NOT NULL DROP TABLE SalesDetailsDeletedLog;
CREATE TABLE SalesDetailsDeletedLog (
    LogID           INT IDENTITY(1,1) PRIMARY KEY,
    SalesDetailID   INT NOT NULL,
    SaleID          INT NOT NULL,
    ProductID       INT NOT NULL,
    Quantity        INT NOT NULL,
    DeletedAt       DATETIME NOT NULL DEFAULT GETDATE(),
    DeletedBy       NVARCHAR(100) NOT NULL DEFAULT SUSER_SNAME()
);
GO

-- Trigger 1: decrement inventory automatically whenever a sale line is inserted
CREATE OR ALTER TRIGGER trg_SalesDetails_UpdateInventory
ON SalesDetails
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE inv
    SET inv.QuantityOnHand = inv.QuantityOnHand - i.Quantity
    FROM Inventory inv
    JOIN inserted i ON i.ProductID = inv.ProductID
    JOIN Sales s ON s.SaleID = i.SaleID
    WHERE inv.StoreID = s.StoreID;
END
GO

-- Trigger 2: audit any change to a sale's order status
CREATE OR ALTER TRIGGER trg_Sales_AuditStatusChange
ON Sales
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF UPDATE(OrderStatus)
    BEGIN
        INSERT INTO SalesAudit (SaleID, Action, OldStatus, NewStatus)
        SELECT i.SaleID, 'UPDATE', d.OrderStatus, i.OrderStatus
        FROM inserted i
        JOIN deleted d ON d.SaleID = i.SaleID
        WHERE i.OrderStatus <> d.OrderStatus;
    END
END
GO

-- Trigger 3: log deleted sales line items instead of silently losing history
CREATE OR ALTER TRIGGER trg_SalesDetails_LogDeletes
ON SalesDetails
AFTER DELETE
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO SalesDetailsDeletedLog (SalesDetailID, SaleID, ProductID, Quantity)
    SELECT SalesDetailID, SaleID, ProductID, Quantity FROM deleted;
END
GO

-- Trigger 4: prevent inserting a sale line with an invalid (non-positive) quantity
CREATE OR ALTER TRIGGER trg_SalesDetails_PreventInvalid
ON SalesDetails
INSTEAD OF INSERT
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted WHERE Quantity <= 0)
    BEGIN
        RAISERROR('Sale quantity must be greater than zero.', 16, 1);
        RETURN;
    END
    INSERT INTO SalesDetails (SaleID, ProductID, Quantity, UnitPriceAtSale, DiscountPercent)
    SELECT SaleID, ProductID, Quantity, UnitPriceAtSale, DiscountPercent FROM inserted;
END
GO
