USE Sales_DWH
GO

IF NOT EXISTS (SELECT * FROM sys.schemas WHERE name = 'etl')
    EXEC('CREATE SCHEMA etl')
GO

CREATE OR ALTER PROCEDURE etl.load_staging
AS
BEGIN
    SET NOCOUNT ON ---بيخفي رسالة "( rows affected)"
    SET XACT_ABORT ON

    BEGIN TRY
        BEGIN TRANSACTION

        -- 1) نفضّي الـ Staging عشان مفيش تكرار لو اتشغّل أكتر من مرة
        TRUNCATE TABLE stg.Customers
        TRUNCATE TABLE stg.Products
        TRUNCATE TABLE stg.Orders
        TRUNCATE TABLE stg.OrderDetails

        -- 2) نسحب من الـ Source
        INSERT INTO stg.Customers (CustomerID, CustomerName, City, Country)
        SELECT CustomerID, CustomerName, City, Country
        FROM Sales_Source.dbo.Customers

        INSERT INTO stg.Products (ProductID, ProductName, Category, Price)
        SELECT ProductID, ProductName, Category, Price
        FROM Sales_Source.dbo.Products

        INSERT INTO stg.Orders (OrderID, CustomerID, OrderDate)
        SELECT OrderID, CustomerID, OrderDate
        FROM Sales_Source.dbo.Orders

        INSERT INTO stg.OrderDetails (OrderDetailID, OrderID, ProductID, Quantity, UnitPrice)
        SELECT OrderDetailID, OrderID, ProductID, Quantity, UnitPrice
        FROM Sales_Source.dbo.OrderDetails

        COMMIT TRANSACTION
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;  -- يرجّع الخطأ لـ Airflow عشان الـ Task تبقى Failed
    END CATCH
END
GO



SELECT name FROM sys.procedures WHERE SCHEMA_NAME(schema_id) = 'etl'

EXEC etl.load_staging;

-------------------------------------------------------------------------------------------------------




USE Sales_DWH;
GO

CREATE OR ALTER PROCEDURE etl.Load_Dimensions
AS
BEGIN
    SET NOCOUNT ON;


---مفتوحه وحدث خطا تشغيل  transaction لما يكون عندنا 
---ويرجع التغيرات الي حصلت transactionr بينهي sql server 
SET XACT_ABORT ON;      

BEGIN TRY
BEGIN TRANSACTION;

-- Load DimCustomer
INSERT INTO dbo.DimCustomer
(CustomerID, CustomerName, City, Country)
SELECT
            stg.Customers.CustomerID,
            stg.Customers.CustomerName,
            stg.Customers.City,
            stg.Customers.Country
FROM stg.Customers
WHERE NOT EXISTS (
SELECT 1
FROM dbo.DimCustomer
WHERE dbo.DimCustomer.CustomerID = stg.Customers.CustomerID );

-- Load DimProduct
INSERT INTO dbo.DimProduct (ProductId, ProductName, Category, price)
SELECT
            stg.Products.ProductID,
            stg.Products.ProductName,
            stg.Products.Category,
            stg.Products.Price
FROM stg.Products
WHERE NOT EXISTS (
SELECT dbo.DimProduct.ProductId
FROM dbo.DimProduct
WHERE dbo.DimProduct.ProductId = stg.Products.ProductID );


---وده الجزء المسؤول عن التعامل مع الخطأ.
        COMMIT TRANSACTION;
    END TRY

    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH
END;
GO

--------------------------------------------------------------------------------------------------------------------



USE Sales_DWH;
GO

CREATE OR ALTER PROCEDURE etl.Load_FactSales
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO dbo.FactSales
        (
            OrderDetailID,
            OrderID,
            ProductKey,
            CustomerKey,
            Date_Key,
            Quantity,
            UnitPrice,
            SalesAmount
        )
        SELECT
            stg.OrderDetails.OrderDetailID,
            stg.Orders.OrderID,
            dbo.DimProduct.Products_Key,
            dbo.DimCustomer.CustomerKey,
            dbo.DimDate.Date_Key,
            stg.OrderDetails.Quantity,
            stg.OrderDetails.UnitPrice,
            stg.OrderDetails.Quantity * stg.OrderDetails.UnitPrice

        FROM stg.OrderDetails

        INNER JOIN stg.Orders
            ON stg.OrderDetails.OrderID = stg.Orders.OrderID

        INNER JOIN dbo.DimProduct
            ON stg.OrderDetails.ProductID = dbo.DimProduct.ProductId

        INNER JOIN dbo.DimCustomer
            ON stg.Orders.CustomerID = dbo.DimCustomer.CustomerID

        INNER JOIN dbo.DimDate
            ON CAST(stg.Orders.OrderDate AS DATE) = dbo.DimDate.FullDate

        WHERE NOT EXISTS
        (
            SELECT dbo.FactSales.OrderDetailID
            FROM dbo.FactSales
            WHERE dbo.FactSales.OrderDetailID =
                  stg.OrderDetails.OrderDetailID
        );

        COMMIT TRANSACTION;
    END TRY

    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH
END;
GO



--------------------------------------------------------------------------------------



