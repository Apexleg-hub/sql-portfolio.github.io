# Entity Relationship Diagram

Rendered with Mermaid — view directly on GitHub, or paste into https://mermaid.live for an image export.

```mermaid
erDiagram
    REGIONS ||--o{ STORES : "has"
    REGIONS ||--o{ CUSTOMERS : "located in"
    STORES ||--o{ EMPLOYEES : "employs"
    STORES ||--o{ SALES : "processes"
    STORES ||--o{ INVENTORY : "stocks"
    SUPPLIERS ||--o{ PRODUCTS : "supplies"
    BRANDS ||--o{ PRODUCTS : "brands"
    CATEGORIES ||--o{ PRODUCTS : "categorizes"
    CATEGORIES ||--o{ CATEGORIES : "parent of"
    PRODUCTS ||--o{ SALESDETAILS : "sold as"
    PRODUCTS ||--o{ INVENTORY : "tracked in"
    CUSTOMERS ||--o{ SALES : "places"
    EMPLOYEES ||--o{ SALES : "processes"
    EMPLOYEES ||--o{ EMPLOYEES : "manages"
    PROMOTIONS ||--o{ SALES : "applied to"
    SALES ||--o{ SALESDETAILS : "contains"
    SALES ||--o{ PAYMENTS : "settled by"

    REGIONS {
        int RegionID PK
        string RegionName
        string Country
    }
    STORES {
        int StoreID PK
        string StoreName
        string StoreType
        int RegionID FK
    }
    SUPPLIERS {
        int SupplierID PK
        string SupplierName
    }
    BRANDS {
        int BrandID PK
        string BrandName
    }
    CATEGORIES {
        int CategoryID PK
        string CategoryName
        int ParentCategoryID FK
    }
    PRODUCTS {
        int ProductID PK
        string ProductName
        int CategoryID FK
        int BrandID FK
        int SupplierID FK
        decimal UnitCost
        decimal UnitPrice
    }
    CUSTOMERS {
        int CustomerID PK
        string FirstName
        string LastName
        int RegionID FK
    }
    EMPLOYEES {
        int EmployeeID PK
        int StoreID FK
        int ManagerID FK
    }
    PROMOTIONS {
        int PromotionID PK
        string PromotionName
        decimal DiscountPercent
    }
    INVENTORY {
        int InventoryID PK
        int ProductID FK
        int StoreID FK
        int QuantityOnHand
    }
    SALES {
        int SaleID PK
        int CustomerID FK
        int StoreID FK
        int EmployeeID FK
        int PromotionID FK
        datetime SaleDate
        string PaymentMethod
        string OrderStatus
    }
    SALESDETAILS {
        int SalesDetailID PK
        int SaleID FK
        int ProductID FK
        int Quantity
        decimal UnitPriceAtSale
    }
    PAYMENTS {
        int PaymentID PK
        int SaleID FK
        decimal AmountPaid
    }
```
