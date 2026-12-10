
-- =============================================
-- SALES SOURCE DATABASE
-- =============================================

-- 1. Create Database
CREATE DATABASE Sales_Source
USE Sales_Source


-- =============================================
-- 2. Create Customers Table
-- =============================================

CREATE TABLE dbo.Customers
(
    CustomerID INT IDENTITY(1,1) PRIMARY KEY,
    CustomerName NVARCHAR(100) NOT NULL,
    City NVARCHAR(50),
    Country NVARCHAR(50) 
    )


-- =============================================
-- 3. Create Products Table
-- =============================================

CREATE TABLE dbo.Products
(
    ProductID INT IDENTITY(1,1) PRIMARY KEY,
    ProductName NVARCHAR(100) NOT NULL,
    Category NVARCHAR(50),
    Price DECIMAL(10,2)
)


-- =============================================
-- 4. Create Orders Table
-- =============================================

CREATE TABLE dbo.Orders
(
    OrderID INT IDENTITY(1,1) PRIMARY KEY,
    CustomerID INT NOT NULL,
    OrderDate DATE NOT NULL,

    FOREIGN KEY (CustomerID)
    REFERENCES dbo.Customers(CustomerID)
)


-- =============================================
-- 5. Create OrderDetails Table
-- =============================================

CREATE TABLE dbo.OrderDetails
(
    OrderDetailID INT IDENTITY(1,1) PRIMARY KEY,
    OrderID INT NOT NULL,
    ProductID INT NOT NULL,
    Quantity INT NOT NULL,
    UnitPrice DECIMAL(10,2) NOT NULL,

    FOREIGN KEY (OrderID)
    REFERENCES dbo.Orders(OrderID),

    FOREIGN KEY (ProductID)
    REFERENCES dbo.Products(ProductID)
)


-- =============================================
-- 6. Insert Customers
-- =============================================

INSERT INTO dbo.Customers
(CustomerName, City, Country)
VALUES
(N'Ahmed Mohamed', N'Cairo', N'Egypt'),
(N'Mohamed Ali', N'Alexandria', N'Egypt'),
(N'Sara Hassan', N'Giza', N'Egypt'),
(N'Omar Khaled', N'Cairo', N'Egypt'),
(N'Mona Adel', N'Mansoura', N'Egypt');


-- =============================================
-- 7. Insert Products
-- =============================================

INSERT INTO dbo.Products
(ProductName, Category, Price)
VALUES
(N'Laptop', N'Electronics', 25000),
(N'Mouse', N'Accessories', 350),
(N'Keyboard', N'Accessories', 750),
(N'Monitor', N'Electronics', 6000),
(N'Headphones', N'Accessories', 1200),
(N'Phone', N'Electronics', 15000);


-- =============================================
-- 8. Insert Orders
-- =============================================

INSERT INTO dbo.Orders
(CustomerID, OrderDate)
VALUES
(1, '2026-01-05'),
(2, '2026-01-06'),
(3, '2026-01-07'),
(1, '2026-01-08'),
(4, '2026-01-09'),
(5, '2026-01-10'),
(2, '2026-01-11')


-- =============================================
-- 9. Insert OrderDetails
-- =============================================

INSERT INTO dbo.OrderDetails
(OrderID, ProductID, Quantity, UnitPrice)
VALUES
(1, 1, 1, 25000),
(1, 2, 2, 350),
(2, 3, 1, 750),
(2, 5, 1, 1200),
(3, 4, 2, 6000),
(3, 2, 1, 350),
(4, 6, 1, 15000),
(5, 1, 1, 25000),
(5, 5, 2, 1200),
(6, 3, 2, 750),
(7, 6, 1, 15000)

