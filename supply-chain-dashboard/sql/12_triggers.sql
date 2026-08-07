/* ============================================================================
   Supply Chain Performance Dashboard
   Script 12: Triggers
   ============================================================================ */

USE SupplyChainDB;
GO

-- 1. Reduce inventory after a shipment line is recorded (ships from the route's origin warehouse)
CREATE OR ALTER TRIGGER logi.trg_ShipmentDetails_ReduceInventory
ON logi.ShipmentDetails
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE i
    SET i.QuantityOnHand = i.QuantityOnHand - ins.Quantity,
        i.LastMovementDate = CAST(GETDATE() AS DATE)
    FROM inv.Inventory i
    JOIN inserted ins ON ins.ProductID = i.ProductID
    JOIN logi.Shipments sh ON sh.ShipmentID = ins.ShipmentID
    JOIN logi.TransportationRoutes r ON r.RouteID = sh.RouteID AND r.OriginWarehouseID = i.WarehouseID;
END
GO

-- 2. Increase inventory when a purchase order line's received quantity goes up
CREATE OR ALTER TRIGGER proc.trg_POD_IncreaseInventory
ON proc.PurchaseOrderDetails
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(QuantityReceived) RETURN;

    UPDATE i
    SET i.QuantityOnHand = i.QuantityOnHand + (chg.QuantityReceived - chg.OldQuantityReceived),
        i.LastMovementDate = CAST(GETDATE() AS DATE)
    FROM inv.Inventory i
    JOIN (
        SELECT ins.ProductID, ins.QuantityReceived, del.QuantityReceived AS OldQuantityReceived, ins.PurchaseOrderID
        FROM inserted ins
        JOIN deleted del ON del.PurchaseOrderDetailID = ins.PurchaseOrderDetailID
        WHERE ins.QuantityReceived <> del.QuantityReceived
    ) chg ON chg.ProductID = i.ProductID
    JOIN proc.PurchaseOrders po ON po.PurchaseOrderID = chg.PurchaseOrderID AND po.WarehouseID = i.WarehouseID;
END
GO

-- 3. Log purchase order header changes (status, dates) to the audit trail
CREATE OR ALTER TRIGGER proc.trg_PurchaseOrders_Audit
ON proc.PurchaseOrders
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO audit.PurchaseOrderAudit (PurchaseOrderID, ChangedColumn, OldValue, NewValue)
    SELECT i.PurchaseOrderID, 'Status', d.Status, i.Status
    FROM inserted i JOIN deleted d ON d.PurchaseOrderID = i.PurchaseOrderID
    WHERE ISNULL(i.Status,'') <> ISNULL(d.Status,'');

    INSERT INTO audit.PurchaseOrderAudit (PurchaseOrderID, ChangedColumn, OldValue, NewValue)
    SELECT i.PurchaseOrderID, 'ReceivedDate', CONVERT(VARCHAR(10), d.ReceivedDate, 120), CONVERT(VARCHAR(10), i.ReceivedDate, 120)
    FROM inserted i JOIN deleted d ON d.PurchaseOrderID = i.PurchaseOrderID
    WHERE ISNULL(i.ReceivedDate, '1900-01-01') <> ISNULL(d.ReceivedDate, '1900-01-01');
END
GO

-- 4. Audit shipment modifications (status and freight cost changes)
CREATE OR ALTER TRIGGER logi.trg_Shipments_Audit
ON logi.Shipments
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO audit.ShipmentAudit (ShipmentID, ChangedColumn, OldValue, NewValue)
    SELECT i.ShipmentID, 'Status', d.Status, i.Status
    FROM inserted i JOIN deleted d ON d.ShipmentID = i.ShipmentID
    WHERE ISNULL(i.Status,'') <> ISNULL(d.Status,'');

    INSERT INTO audit.ShipmentAudit (ShipmentID, ChangedColumn, OldValue, NewValue)
    SELECT i.ShipmentID, 'FreightCost', CAST(d.FreightCost AS VARCHAR(20)), CAST(i.FreightCost AS VARCHAR(20))
    FROM inserted i JOIN deleted d ON d.ShipmentID = i.ShipmentID
    WHERE i.FreightCost <> d.FreightCost;
END
GO

-- 5. Prevent negative on-hand inventory from any update path
CREATE OR ALTER TRIGGER inv.trg_Inventory_PreventNegative
ON inv.Inventory
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted WHERE QuantityOnHand < 0)
    BEGIN
        RAISERROR ('Inventory update rejected: QuantityOnHand cannot go negative.', 16, 1);
        ROLLBACK TRANSACTION;
    END
END
GO

-- 6. Record deleted inventory transactions for audit/recovery purposes
CREATE OR ALTER TRIGGER inv.trg_InventoryTransactions_LogDeletes
ON inv.InventoryTransactions
AFTER DELETE
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO audit.DeletedTransactionLog (SourceTable, SourceKeyValue, DeletedRowJson)
    SELECT 'inv.InventoryTransactions', CAST(TransactionID AS NVARCHAR(20)),
           (SELECT d.* FROM deleted d WHERE d.TransactionID = deleted.TransactionID FOR JSON AUTO)
    FROM deleted;
END
GO

PRINT '6 triggers created.';
GO
