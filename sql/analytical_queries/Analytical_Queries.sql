Use Sales_DWH


select sum(SalesAmount) as total_sales ,
count(distinct orderid) as total_Orders,
sum(quantity) as total_quantity_sold
from dbo.FactSales

-----------------------------------------------------------------------------------------------

USE Sales_DWH
GO

-- 1) أعلى المنتجات مبيعًا

SELECT TOP 5 ProductName, Category,
SUM(SalesAmount) AS TotalSales,
SUM(Quantity)    AS TotalQty
FROM dbo.FactSales AS f
JOIN dbo.DimProduct AS p ON f.ProductKey = p.Products_Key
GROUP BY p.ProductName, p.Category
ORDER BY TotalSales DESC

-----------------------------------------------------------------------------------------
--المبيعات حسب السنة والشهر

SELECT Year, Month, MonthName,
SUM(SalesAmount) AS MonthlySales,
COUNT(DISTINCT OrderID) AS TotalOrders
FROM dbo.FactSales AS f
INNER JOIN dbo.DimDate AS d
    ON f.Date_Key = d.Date_Key
GROUP BY d.Year, d.Month, d.MonthName
ORDER BY d.Year, d.Month

------------------------------------------------------------------------------------------------------------
---إجمالي المبيعات في كل دولة.
---عدد الطلبات في كل دوله 
---Sales by Country.

SELECT Country,
SUM(SalesAmount) AS TotalSales,
COUNT(DISTINCT OrderID) AS TotalOrders
FROM dbo.FactSales AS f
INNER JOIN dbo.DimCustomer AS c
    ON f.CustomerKey = c.CustomerKey
GROUP BY c.Country
ORDER BY TotalSales DESC

------------------------------------------------------------------------------------------------------------------------

SELECT TOP 5 CustomerName, Country,
SUM(SalesAmount) AS TotalSales,
COUNT(DISTINCT OrderID) AS TotalOrders,
SUM(Quantity) AS TotalQuantity
FROM dbo.FactSales AS f
INNER JOIN dbo.DimCustomer AS c
ON f.CustomerKey = c.CustomerKey
GROUP BY
c.CustomerName,
c.Country
ORDER BY
TotalSales DESC  