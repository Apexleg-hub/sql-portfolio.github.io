/* ============================================================================
   Supply Chain Performance Dashboard
   Script 01: Database and Schema Creation
   Platform: Microsoft SQL Server (T-SQL)
   ============================================================================
   Purpose:
     Creates the SupplyChainDB database and the schemas used to logically
     group objects by business domain (Procurement, Inventory, Logistics,
     Sales, and Reference data).
   ============================================================================ */

USE master;
GO

IF DB_ID(N'SupplyChainDB') IS NOT NULL
BEGIN
    ALTER DATABASE SupplyChainDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE SupplyChainDB;
END
GO

CREATE DATABASE SupplyChainDB;
GO

ALTER DATABASE SupplyChainDB SET RECOVERY SIMPLE;
GO

USE SupplyChainDB;
GO

-- Reference / shared dimension objects (countries, regions, employees)
CREATE SCHEMA ref AUTHORIZATION dbo;
GO
-- Procurement domain (suppliers, purchase orders)
CREATE SCHEMA proc AUTHORIZATION dbo;
GO
-- Inventory domain (products, warehouses, stock)
CREATE SCHEMA inv AUTHORIZATION dbo;
GO
-- Logistics domain (carriers, routes, shipments)
CREATE SCHEMA logi AUTHORIZATION dbo;
GO
-- Sales / customer domain (orders, returns)
CREATE SCHEMA sales AUTHORIZATION dbo;
GO
-- Audit / logging objects used by triggers
CREATE SCHEMA audit AUTHORIZATION dbo;
GO

PRINT 'SupplyChainDB created with schemas: ref, proc, inv, logi, sales, audit';
GO
