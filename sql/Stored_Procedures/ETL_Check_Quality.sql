USE Sales_DWH;
GO

CREATE OR ALTER PROCEDURE etl.Check_Quality
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @msg NVARCHAR(2000) = N'';
    DECLARE @n INT;

    -- 1) الـ Staging مش فاضية
    SELECT @n = COUNT(*) FROM stg.OrderDetails;
    IF @n = 0
        SET @msg += N'stg.OrderDetails is empty. ';

    -- 2) NULLs في الـ Staging (خصوصًا مفاتيح الربط)
    SELECT @n = COUNT(*) FROM stg.OrderDetails
    WHERE ProductID IS NULL OR Quantity IS NULL OR UnitPrice IS NULL;
    IF @n > 0
        SET @msg += CONCAT(@n, N' stg.OrderDetails rows with NULL ProductID/Quantity/UnitPrice. ');

    SELECT @n = COUNT(*) FROM stg.Orders
    WHERE CustomerID IS NULL OR OrderDate IS NULL;
    IF @n > 0
        SET @msg += CONCAT(@n, N' stg.Orders rows with NULL CustomerID/OrderDate. ');

    -- 3) Staging -> Fact: سطور ضاعت في الـ JOIN
    SELECT @n = COUNT(*)
    FROM stg.OrderDetails AS OD
    WHERE NOT EXISTS (
        SELECT 1 FROM dbo.FactSales AS F
        WHERE F.OrderDetailID = OD.OrderDetailID
    );
    IF @n > 0
        SET @msg += CONCAT(@n, N' order lines missing from FactSales. ');

    -- 4) Fact -> Staging: سطور في الـ Fact ملهاش أصل
    SELECT @n = COUNT(*)
    FROM dbo.FactSales AS F
    WHERE NOT EXISTS (
        SELECT 1 FROM stg.OrderDetails AS OD
        WHERE OD.OrderDetailID = F.OrderDetailID
    );
    IF @n > 0
        SET @msg += CONCAT(@n, N' FactSales rows not found in staging. ');

    -- 5) NULLs في الـ Fact (صريحة)
    SELECT @n = COUNT(*) FROM dbo.FactSales
    WHERE Quantity IS NULL OR UnitPrice IS NULL OR SalesAmount IS NULL;
    IF @n > 0
        SET @msg += CONCAT(@n, N' FactSales rows with NULL Quantity/UnitPrice/SalesAmount. ');

    -- 6) SalesAmount = Quantity * UnitPrice (الصفوف اللي فيها NULL اتعدّت فوق)
    SELECT @n = COUNT(*) FROM dbo.FactSales
    WHERE SalesAmount <> Quantity * UnitPrice;
    IF @n > 0
        SET @msg += CONCAT(@n, N' rows with wrong SalesAmount. ');

    -- 7) قيم غير منطقية
    SELECT @n = COUNT(*) FROM dbo.FactSales
    WHERE Quantity <= 0 OR UnitPrice <= 0;
    IF @n > 0
        SET @msg += CONCAT(@n, N' rows with non-positive Quantity or UnitPrice. ');

    IF @msg <> N''
        THROW 50001, @msg, 1;

    PRINT 'All data quality checks passed';
END;
GO



USE Sales_DWH
GO
EXEC etl.Check_Quality