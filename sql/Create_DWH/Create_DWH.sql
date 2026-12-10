USE Sales_DWH

-- Create Staging Schema
CREATE SCHEMA stg

-- Extract Data From other Database

INSERT INTO stg.Customers (
    CustomerID, CustomerName, City, Country
)
SELECT
    CustomerID, CustomerName, City, Country
FROM Sales_Source.dbo.Customers;

SELECT * FROM stg.Customers
--------------------------------------------

INSERT INTO stg.Products (
    ProductID, ProductName, Category, Price
)
SELECT
    ProductID, ProductName, Category, Price
FROM Sales_Source.dbo.Products

SELECT * FROM stg.Products
--------------------------------------------

INSERT INTO stg.Orders (
    OrderID, CustomerID, OrderDate
)
SELECT
    OrderID, CustomerID, OrderDate
FROM Sales_Source.dbo.Orders

SELECT * FROM stg.Orders
--------------------------------------------

INSERT INTO stg.OrderDetails (
    OrderDetailID, OrderID, ProductID, Quantity, UnitPrice
)
SELECT
    OrderDetailID, OrderID, ProductID, Quantity, UnitPrice
FROM Sales_Source.dbo.OrderDetails

SELECT * FROM stg.OrderDetails
--------------------------------------------

-- CREATE Dimention Tables

Create table dbo.DimCustomer(
CustomerKey INT Primary key Identity (1,1),
CustomerID INT ,
CustomerName nvarchar(100) , 
City nvarchar(50),
Country nvarchar(50) )

-- Extract Data From other Database

Insert into dbo.DimCustomer (
CustomerID , CustomerName , City , Country  )
select CustomerID , CustomerName , City , Country  
from stg.Customers

--------------------------------------------

Create Table dbo.DimProduct (
Product_Key INT primary key Identity (1,1) , 
ProductId int ,
ProductName Nvarchar(100),
Category Nvarchar(50),
price decimal(10,2)    )
 
Insert into dbo.DimProduct (
ProductID,ProductName, Category , price  )
select ProductID,ProductName, Category , price  
from stg.Products
-------------------------------------------

Create Table dbo.DimDate  (
Date_Key int primary key, 
FullDate Date ,
Day int ,
Month int ,
monthName nvarchar(50) ,
Quarter int  ,
Year int  ) 

-------------------------------------------    
WITH DateRange AS
(
    SELECT CAST('2025-01-01' AS DATE) AS FullDate

    UNION ALL

    SELECT DATEADD(DAY, 1, FullDate)
    FROM DateRange
    WHERE FullDate < '2030-12-31'
)

Insert into dbo.DimDate (
Date_Key  , FullDate , Day , Month  , monthName  , Quarter  , Year )
select convert(INT ,convert(char(8) , FullDate , 112 )) ,
FullDate ,
Day(fullDate),
Month(fullDate),
DATENAME(MONTH, FullDate),
DATEPART(QUARTER, FullDate),
YEAR(FullDate)
FROM DateRange
OPTION (MAXRECURSION 0)


SELECT COUNT(*) AS TotalDates
FROM dbo.DimDate

SELECT TOP 5 *
FROM dbo.DimDate
ORDER BY FullDate;

SELECT TOP 5 *
FROM dbo.DimDate
ORDER BY FullDate DESC 

----------------------------------
-- Grain: Each row in the sales fact table represents one sales line.

CREATE TABLE dbo.FactSales(
SalesKey INT PRIMARY KEY IDENTITY(1,1),
OrderDetailID INT NOT NULL,
OrderID INT NOT NULL,
ProductKey INT NOT NULL,
CustomerKey INT NOT NULL,
Date_Key INT NOT NULL,
Quantity INT NOT NULL,
UnitPrice DECIMAL(10,2) NOT NULL,
SalesAmount DECIMAL(10,2) NOT NULL,

-- Customer Foreign Key
-- Ensures that every CustomerKey exists in the customer dimension table.

CONSTRAINT FK_FactSales_Customer
FOREIGN KEY (CustomerKey)
REFERENCES dbo.DimCustomer(CustomerKey),

-- Product Foreign Key
-- Ensures that every ProductKey exists in the product dimension table.

CONSTRAINT FK_FactSales_Product
FOREIGN KEY (ProductKey)
REFERENCES dbo.DimProduct(Products_Key),

-- Date Foreign Key
-- Ensures that every Date_Key exists in the date dimension table.

CONSTRAINT FK_FactSales_Date
FOREIGN KEY (Date_Key)
REFERENCES dbo.DimDate(Date_Key),

-- Unique Constraint
-- Prevents duplicate OrderDetailID values in the sales fact table.
-- Because each sales line must appear only once.
CONSTRAINT UQ_FactSales_OrderDetail
UNIQUE (OrderDetailID)  )

--------------------------------------------------------------------------

-- JOINS 
SELECT stg.OrderDetails.OrderID
FROM stg.OrderDetails
INNER JOIN stg.Orders
ON stg.OrderDetails.OrderID = stg.Orders.OrderID

--------------------------------------------------------------------------
select dbo.DimProduct.Products_Key
from stg.OrderDetails 
inner join dbo.DimProduct
on  stg.OrderDetails.ProductID = dbo.DimProduct.ProductID

--------------------------------------------------------------------------
المنتج اللي اتباع.
العميل اللي اشترى.
الكمية والسعر.

select dbo.DimDate.Date_Key
from dbo.DimDate
inner join stg.Orders on dbo.DimDate.FullDate =stg.Orders.orderdate

--------------------------------------------------------------------------

select dbo.DimCustomer.CustomerKey
from dbo.DimCustomer
inner join stg.Orders
on dbo.DimCustomer.CustomerID = stg.Orders.CustomerID

--------------------------------------------------------------------------

-- Data Validation

SELECT
stg.OrderDetails.OrderDetailID,
stg.OrderDetails.OrderID,
stg.OrderDetails.ProductID,
stg.OrderDetails.Quantity,
stg.OrderDetails.UnitPrice,
stg.OrderDetails.Quantity * stg.OrderDetails.Unitprice as Sales_Amount
FROM stg.OrderDetails 

INNER JOIN stg.Orders 
ON stg.OrderDetails.OrderID = stg.Orders.OrderID

INNER JOIN dbo.DimProduct 
ON stg.OrderDetails.ProductID = dbo.DimProduct.ProductID

INNER JOIN dbo.DimCustomer 
ON stg.Orders.CustomerID = dbo.DimCustomer.CustomerID

INNER JOIN dbo.DimDate 
ON stg.Orders.OrderDate = dbo.DimDate.FullDate

-----------------------------------------------------------------


Insert into dbo.FactSales(
OrderDetailID , OrderID , ProductKey , CustomerKey , Date_Key , Quantity , UnitPrice , SalesAmount )

SELECT stg.OrderDetails.OrderDetailID,
stg.OrderDetails.OrderID,

dbo.DimProduct.Products_Key,
dbo.DimCustomer.CustomerKey,
dbo.DimDate.Date_Key,

stg.OrderDetails.Quantity,
stg.OrderDetails.UnitPrice,
stg.OrderDetails.Quantity * stg.OrderDetails.UnitPrice AS Sales_Amount

FROM stg.OrderDetails

INNER JOIN stg.Orders
ON stg.OrderDetails.OrderID = stg.Orders.OrderID

INNER JOIN dbo.DimProduct
ON stg.OrderDetails.ProductID = dbo.DimProduct.ProductID

INNER JOIN dbo.DimCustomer
ON stg.Orders.CustomerID = dbo.DimCustomer.CustomerID

INNER JOIN dbo.DimDate
ON stg.Orders.OrderDate = dbo.DimDate.FullDate

select * from dbo.FactSales



