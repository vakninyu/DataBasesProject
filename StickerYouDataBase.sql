USE [PART 3]
--הרצת lookup table
CREATE TABLE COLORS (
    Color VARCHAR(10) NOT NULL PRIMARY KEY
);
INSERT INTO COLORS VALUES ('black'), ('red'), ('yellow'), ('green'), ('pink'), ('blue'), ('purple');

CREATE TABLE CITIES (
    City VARCHAR(30) NOT NULL PRIMARY KEY
);
INSERT INTO CITIES VALUES ('ness ziona'), ('tel aviv'), ('beer sheva'), ('eilat'), ('miami'), ('minchen'), ('new york'), ('santiago');

CREATE TABLE CATEGORIES (
    Category VARCHAR(20) NOT NULL PRIMARY KEY
);
INSERT INTO CATEGORIES VALUES ('stickers'), ('labels'), ('decals'), ('magnets'), ('patches');

CREATE TABLE SHIPPING_METHODS (
    Methods VARCHAR(20) NOT NULL PRIMARY KEY
);
INSERT INTO SHIPPING_METHODS VALUES ('Standard'), ('Express'), ('Overnight');

CREATE TABLE ORDER_STATUSES (
    OrderStatus VARCHAR(20) NOT NULL PRIMARY KEY
);
INSERT INTO ORDER_STATUSES VALUES ('Pending'), ('Shipped'), ('Delivered'), ('Cancelled');

CREATE TABLE SHIPPING_STATUSES (
    Status VARCHAR(20) NOT NULL PRIMARY KEY
);
INSERT INTO SHIPPING_STATUSES VALUES ('In Transit'), ('Out for Delivery'), ('Delivered'), ('Awaiting Pickup'), ('Delayed'), ('Processing'), ('Ready to Ship');



-- טבלאות בסיסיות
CREATE TABLE PRODUCTS(
    Product_ID INT NOT NULL PRIMARY KEY,
    Product_Name VARCHAR(30) NULL,
    Category VARCHAR(20) NULL,
    Available INT NOT NULL,
    Price DECIMAL(10, 2) NOT NULL
);

CREATE TABLE CUSTOMERS (
    Email VARCHAR(50) NOT NULL PRIMARY KEY,
    FirstName VARCHAR(20) NULL,
    LastName VARCHAR(20) NULL,
    Password VARCHAR(20) NULL, 
    Signed_To_Newsletter INT NULL
);

CREATE TABLE PAYMENTS (
    Credit_Number VARCHAR(16) NOT NULL PRIMARY KEY,
    Full_Name VARCHAR(40) NOT NULL,
    CVV VARCHAR(3) NOT NULL,
    Expiration_Date DATE NOT NULL,
    ID INT NOT NULL
);

CREATE TABLE SHIPPINGS (
    Track_ID INT NOT NULL PRIMARY KEY,
    Street VARCHAR(50) NULL,
    Number INT NULL,
    City VARCHAR(30) NULL,
    Zip VARCHAR(10) NULL,
    Shipping_Method VARCHAR(20) NULL,
    Shipping_Cost DECIMAL(10,2) NULL,
    Estimated_Date DATE NULL,
    Status VARCHAR(20) NULL
);

-- טבלאות מורכבות
CREATE TABLE ORDERS (
    Order_ID INT NOT NULL PRIMARY KEY,
    Order_Date DATE NULL,
    Order_Status VARCHAR(15) NULL,
    Credit_Number VARCHAR(16) NOT NULL,
    Track_ID INT NULL, 
    Email VARCHAR(50) NOT NULL,
    CONSTRAINT fk_shipping FOREIGN KEY (Track_ID) REFERENCES SHIPPINGS (Track_ID),
    CONSTRAINT fk_customer FOREIGN KEY (Email) REFERENCES CUSTOMERS (Email),
    CONSTRAINT fk_payment FOREIGN KEY (Credit_Number) REFERENCES PAYMENTS (Credit_Number)
);

-- תיקון בטבלת DESIGNES
CREATE TABLE DESIGNES (
    Design_ID INT NOT NULL,
    Product_ID INT NOT NULL,
    Size VARCHAR(10) NULL,
    Shape VARCHAR(10) NULL,
    Color VARCHAR(10) NULL,
    "File" VARCHAR(50) NULL,
    Template VARCHAR(20) NULL,
    PRIMARY KEY (Design_ID, Product_ID), 
    CONSTRAINT fk_product FOREIGN KEY (Product_ID) REFERENCES PRODUCTS (Product_ID)
);


CREATE TABLE CARTS (
    Cart_ID INT NOT NULL,
    Email VARCHAR(50) NOT NULL,
    Creation_Date DATETIME NULL,
    Update_Date DATETIME NULL,
    PRIMARY KEY (Cart_ID, Email),
    CONSTRAINT fk_customers FOREIGN KEY (Email) REFERENCES CUSTOMERS(Email)
);

CREATE TABLE BELONGS_TO (
    Cart_ID INT NOT NULL,
    Email VARCHAR(50) NOT NULL,
    Design_ID INT NOT NULL,
    Product_ID INT NOT NULL,
    Quantity SMALLINT NULL,
    AddedAt DATE NULL,
    PRIMARY KEY (Cart_ID, Email, Design_ID, Product_ID), 
    CONSTRAINT fk_cart FOREIGN KEY (Cart_ID, Email) REFERENCES CARTS(Cart_ID, Email),
    CONSTRAINT fk_design_product FOREIGN KEY (Design_ID, Product_ID) REFERENCES DESIGNES(Design_ID, Product_ID)
);

-- אילוצים לטבלת CUSTOMERS
ALTER TABLE CUSTOMERS
ADD CONSTRAINT ck_email CHECK (Email LIKE '%@%.%');

ALTER TABLE CUSTOMERS
ADD CONSTRAINT ck_password CHECK (
    Password LIKE '%[A-Z]%' AND  
    Password LIKE '%[0-9]%' AND  
    Password NOT LIKE '% %'
);

ALTER TABLE CUSTOMERS
ADD CONSTRAINT ck_signed_to_newsletter CHECK (Signed_To_Newsletter IN (0, 1));

-- אילוצים לטבלת PRODUCTS
ALTER TABLE PRODUCTS
ADD CONSTRAINT ck_available CHECK (Available IN (0, 1));

ALTER TABLE PRODUCTS
ADD CONSTRAINT ck_price CHECK (Price > 0);

-- אילוצים לטבלת PAYMENTS
ALTER TABLE PAYMENTS
ADD CONSTRAINT ck_cvv CHECK (CVV BETWEEN 0 AND 999);

ALTER TABLE PAYMENTS
ADD CONSTRAINT ck_credit_number CHECK (LEN(Credit_Number) = 16);

ALTER TABLE PAYMENTS
ADD CONSTRAINT ck_expiration_date CHECK (
    Expiration_Date >= GETDATE()
);



--שאילתותתתתתתת
--1 לא מקונן
SELECT		C.Email, P.Category 
FROM		CUSTOMERS C JOIN CARTS CR ON C.Email = CR.Email
			JOIN ORDERS O ON CR.Email = O.Email
			JOIN BELONGS_TO BT ON CR.Cart_ID = BT.Cart_ID 
			JOIN PRODUCTS P ON BT.Product_ID = P.Product_ID
WHERE		C.Signed_to_newsletter = 1 
			  AND O.Order_ID IS NOT NULL 
GROUP BY     C.Email, P.Category
ORDER BY    C.Email, P.Category;


--2 לא מקונן
SELECT		S.City, P.Product_Name, 
			Total_Quantity = SUM(BT.Quantity)
FROM		SHIPPINGS S
			 JOIN ORDERS O ON S.Track_ID = O.Track_ID 
			 JOIN CARTS C ON O.Email = C.Email
			 JOIN BELONGS_TO BT ON C.Cart_ID = BT.Cart_ID AND C.Email = BT.Email 
			 JOIN PRODUCTS P ON BT.Product_ID = P.Product_ID 
WHERE	    S.City IN ('Miami', 'New York', 'Beersheba') 
GROUP BY    S.City, P.Product_Name 
HAVING     SUM(BT.Quantity) >= 40
ORDER BY   S.City, Total_Quantity DESC;

--1 מקונן
SELECT 
    P.Product_Name, P.Price
FROM 
    PRODUCTS P
WHERE 
    P.Product_ID NOT IN (
        SELECT BT.Product_ID
        FROM BELONGS_TO BT
        JOIN CARTS C ON BT.Cart_ID = C.Cart_ID AND BT.Email = C.Email
        JOIN ORDERS O ON C.Email = O.Email
        WHERE O.Order_Date BETWEEN '2022-10-01' AND '2022-12-31'
    )
    AND P.Price = (
        SELECT MAX(Price)
        FROM PRODUCTS
    );

	--2 מקונן
SELECT 
    C.Email,
    P.Product_Name,
    P.Category,
    In_Stock = P.Available
FROM 
    (SELECT DISTINCT BT.Email, BT.Product_ID
     FROM BELONGS_TO BT
     JOIN PRODUCTS P ON BT.Product_ID = P.Product_ID
     WHERE P.Available = 0
    ) AS OutOfStockProducts
JOIN CUSTOMERS C ON OutOfStockProducts.Email = C.Email
JOIN PRODUCTS P ON OutOfStockProducts.Product_ID = P.Product_ID
ORDER BY C.Email, P.Product_Name;


--שאילתות חלון 1
SELECT
    C.Email,
    O.Order_Date,
    Total_Spent = SUM(BT.Quantity * P.Price),
    Rank = RANK() OVER (PARTITION BY DATEPART(MONTH, O.Order_Date) ORDER BY SUM(BT.Quantity * P.Price) DESC),
    Previous_Month_Spent = LAG(SUM(BT.Quantity * P.Price)) OVER (PARTITION BY C.Email ORDER BY O.Order_Date),
    Change_in_Spending = SUM(BT.Quantity * P.Price) - LAG(SUM(BT.Quantity * P.Price)) OVER (PARTITION BY C.Email ORDER BY O.Order_Date)
FROM
    CUSTOMERS C
    JOIN ORDERS O ON C.Email = O.Email
    JOIN CARTS CT ON C.Email = CT.Email 
    JOIN BELONGS_TO BT ON CT.Cart_ID = BT.Cart_ID AND CT.Email = BT.Email 
    JOIN PRODUCTS P ON BT.Product_ID = P.Product_ID
GROUP BY
    C.Email, O.Order_Date
ORDER BY
    C.Email, O.Order_Date;

-- שאילתת חלון 2
	SELECT
    C.Email,
    Total_Spent = SUM(BT.Quantity * P.Price),
    Spending_Category = NTILE(3) OVER (ORDER BY SUM(BT.Quantity * P.Price) DESC),
    Average_Spent_Per_Customer = AVG(SUM(BT.Quantity * P.Price)) OVER ()
FROM
    CUSTOMERS C
    JOIN ORDERS O ON C.Email = O.Email
    JOIN CARTS CT ON C.Email = CT.Email 
    JOIN BELONGS_TO BT ON CT.Cart_ID = BT.Cart_ID AND CT.Email = BT.Email 
    JOIN PRODUCTS P ON BT.Product_ID = P.Product_ID
GROUP BY
    C.Email
ORDER BY
    Total_Spent DESC;


-- CTE
WITH 
-- תת-שאילתה 1: זיהוי הלקוחות שהוציאו הכי הרבה כסף
High_Spending_Customers AS (
    SELECT 
        C.Email,
        Total_Spent = SUM(BT.Quantity * P.Price)
    FROM 
        CUSTOMERS C
    JOIN 
        ORDERS O ON C.Email = O.Email
    JOIN 
        CARTS CT ON C.Email = CT.Email
    JOIN 
        BELONGS_TO BT ON CT.Cart_ID = BT.Cart_ID AND CT.Email = BT.Email
    JOIN 
        PRODUCTS P ON BT.Product_ID = P.Product_ID
    GROUP BY 
        C.Email
    HAVING 
        SUM(BT.Quantity * P.Price) > 1000  
),

-- תת-שאילתה 2: זיהוי המוצרים הנרכשים ביותר
Most_Purchased_Products AS (
    SELECT 
        P.Product_Name,
        Total_Quantity = SUM(BT.Quantity),
        RowNum = ROW_NUMBER() OVER (ORDER BY SUM(BT.Quantity) DESC) 
    FROM 
        BELONGS_TO BT
    JOIN 
        PRODUCTS P ON BT.Product_ID = P.Product_ID
    GROUP BY 
        P.Product_Name
),

-- תת-שאילתה 3: זיהוי המוצרים שהניבו את הרווחים הגבוהים ביותר
Highest_Profit_Products AS (
    SELECT 
        P.Product_Name,
        Total_Profit = SUM(BT.Quantity * P.Price),
        RowNum = ROW_NUMBER() OVER (ORDER BY SUM(BT.Quantity * P.Price) DESC) 
    FROM 
        BELONGS_TO BT
    JOIN 
        PRODUCTS P ON BT.Product_ID = P.Product_ID
    GROUP BY 
        P.Product_Name
)

-- השאילתה הראשית
SELECT 
    High_Spender_Email = H.Email,
    Most_Purchased_Product = M.Product_Name,
    Highest_Profit_Product = HP.Product_Name,
    H.Total_Spent,
    Most_Purchased_Quantity = M.Total_Quantity,
    HP.Total_Profit
FROM 
    High_Spending_Customers H
CROSS JOIN 
    (SELECT Product_Name, Total_Quantity FROM Most_Purchased_Products WHERE RowNum = 1) M 
CROSS JOIN 
    (SELECT Product_Name, Total_Profit FROM Highest_Profit_Products WHERE RowNum = 1) HP 
ORDER BY 
    H.Total_Spent DESC;




	--השאילתה VIEW
CREATE VIEW CustomerOrdersView AS
SELECT 
    o.Order_ID,
    o.Order_Date,
    o.Order_Status,
    s.Street,
    s.City,
    s.Zip,
    s.Shipping_Method,
    s.Estimated_Date,
    c.Email,
    Customer_Name = c.FirstName + ' ' + c.LastName
FROM 
    ORDERS o
JOIN 
    CUSTOMERS c ON o.Email = c.Email
JOIN 
    SHIPPINGS s ON o.Track_ID = s.Track_ID;

--	השאילתה שמפעילה את הview
SELECT * 
FROM CustomerOrdersView;



--פונקציה שמחזירה סקלאר 
CREATE FUNCTION GetCustomerTotalSpent (@CustomerEmail VARCHAR(50))
RETURNS DECIMAL(10, 2)
AS
BEGIN
    DECLARE @TotalSpent DECIMAL(10, 2);

    SELECT @TotalSpent = SUM(BT.Quantity * P.Price)
    FROM CUSTOMERS C
    JOIN CARTS CT ON C.Email = CT.Email
    JOIN BELONGS_TO BT ON CT.Cart_ID = BT.Cart_ID AND CT.Email = BT.Email
    JOIN PRODUCTS P ON BT.Product_ID = P.Product_ID
    WHERE C.Email = @CustomerEmail;

    RETURN ISNULL(@TotalSpent, 0); 

END;


--מפעילה את הפונקציה
SELECT 
    C.Email,
    CustomerName = C.FirstName + ' ' + C.LastName,
    TotalSpent = dbo.GetCustomerTotalSpent(C.Email) 
FROM CUSTOMERS C
ORDER BY TotalSpent DESC;


--פונקציה שמשתמשת בVIEW
CREATE FUNCTION GetPendingOrders ()
RETURNS TABLE
AS
RETURN
    SELECT 
        Order_ID,
        Customer_Name,
        Order_Date,
        Shipping_Method,
        Estimated_Date
    FROM CustomerOrdersView
    WHERE Order_Status = 'Pending';


SELECT * 
FROM GetPendingOrders();




--TRIGER
CREATE TRIGGER UpdateProductStock
ON BELONGS_TO
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    -- הפחתת מלאי בעת הוספה או עדכון של פריטים
    UPDATE PRODUCTS
    SET Stock_Quantity = Stock_Quantity - (
        SELECT SUM(Quantity)
        FROM INSERTED
        WHERE INSERTED.Product_ID = PRODUCTS.Product_ID
    )
    WHERE Product_ID IN (SELECT DISTINCT Product_ID FROM INSERTED);

    -- הוספת מלאי בחזרה בעת מחיקת פריטים
    UPDATE PRODUCTS
    SET Stock_Quantity = Stock_Quantity + (
        SELECT SUM(Quantity)
        FROM DELETED
        WHERE DELETED.Product_ID = PRODUCTS.Product_ID
    )
    WHERE Product_ID IN (SELECT DISTINCT Product_ID FROM DELETED);

    -- עדכון שדה Available בהתאם למלאי
    UPDATE PRODUCTS
    SET Available = CASE 
                        WHEN Stock_Quantity > 0 THEN 1
                        ELSE 0
                    END;
END;



--דוגמה INSERT
INSERT INTO BELONGS_TO (Cart_ID, Email, Design_ID, Product_ID, Quantity, AddedAt)
VALUES 
(4001, 'sophia.williams@bezeqint.net', 6020, 1047, 6, GETDATE());

SELECT Product_ID, Stock_Quantity, Available
FROM PRODUCTS;


--מחיקה לדוגמה 
DELETE FROM BELONGS_TO
WHERE 
    Cart_ID = 4001 
    AND Email = 'sophia.williams@bezeqint.net'
    AND Design_ID = 6020
    AND Product_ID = 1047
    AND Quantity = 6;




-- פרוצדורה שמורה
CREATE PROCEDURE UpdateShippingAddress
    @CustomerEmail VARCHAR(50),
    @NewStreet VARCHAR(50),
    @NewNumber INT,
    @NewCity VARCHAR(30),
    @NewZip VARCHAR(10)
AS
BEGIN
    -- בדיקה אם הסטטוס הוא DELIVERED
    IF EXISTS (
        SELECT 1
        FROM SHIPPINGS
        WHERE Track_ID IN (
            SELECT DISTINCT Track_ID
            FROM CARTS
            WHERE Email = @CustomerEmail
        )
        AND Status = 'Delivered'
    )
    BEGIN
        PRINT 'Error: Cannot update address. The shipment has already been delivered.';
        RETURN;
    END;



--לבדוק לפני השינוי
SELECT Track_ID, Street, Number, City, Zip, Status, Estimated_Date
FROM Shippings
WHERE Track_ID IN (
    SELECT DISTINCT Track_ID
    FROM Orders
    WHERE Email = 'chris.smith@gmail.com'
);

--לשנות
UPDATE Shippings
SET 
    Street = 'New Street',
    Number = 100,
    City = 'new city',
    Zip = '99999',
    Status = 'In Transit', -- ערך קיים וחוקי
    Estimated_Date = DATEADD(DAY, 3, GETDATE())
WHERE Track_ID IN (
    SELECT DISTINCT Track_ID
    FROM Orders
    WHERE Email = 'chris.smith@gmail.com'
);

-- לבדוק אחרי השינוי
SELECT Track_ID, Street, Number, City, Zip, Status, Estimated_Date
FROM Shippings
WHERE Track_ID IN (
    SELECT DISTINCT Track_ID
    FROM Orders
    WHERE Email = 'chris.smith@gmail.com'
);
Go
 --View: Revenue by Region (Top 5 Cities)
CREATE VIEW Revenue_By_Region AS
SELECT TOP 5
    s.City,
    SUM(bt.Quantity * p.Price) AS total_revenue,
    COUNT(DISTINCT o.Order_ID) AS total_orders
FROM orders o
JOIN shippings s ON o.Track_ID = s.Track_ID
JOIN belongs_to bt ON o.Email = bt.Email
JOIN products p ON bt.Product_ID = p.Product_ID
GROUP BY s.City
ORDER BY total_revenue DESC;

GO
SELECT * 
FROM Revenue_By_Region;

GO
CREATE VIEW Revenue_By_Period_2023 AS
SELECT 
    DATEPART(QUARTER, o.Order_Date) AS Quarter,
    SUM(bt.Quantity * p.Price) AS total_revenue
FROM orders o
JOIN belongs_to bt ON o.Email = bt.Email
JOIN products p ON bt.Product_ID = p.Product_ID
WHERE YEAR(o.Order_Date) = 2023
GROUP BY DATEPART(QUARTER, o.Order_Date);

GO
SELECT * 
FROM Revenue_By_Period_2023
ORDER BY Quarter;

GO
-- View: Sales by Category
CREATE VIEW Sales_By_Category AS
SELECT 
    p.Category,
    SUM(bt.Quantity * p.Price) AS total_revenue,
    COUNT(DISTINCT o.Order_ID) AS total_orders
FROM orders o
JOIN belongs_to bt ON o.Email = bt.Email
JOIN products p ON bt.Product_ID = p.Product_ID
GROUP BY p.Category;

GO
SELECT * 
FROM Sales_By_Category;

GO
-- View: Top 5 Products
CREATE VIEW Top_5_Products AS
SELECT TOP 5
    p.Product_ID,
    p.Product_Name,
    SUM(bt.Quantity * p.Price) AS total_revenue,
    COUNT(DISTINCT o.Order_ID) AS total_orders
FROM orders o
JOIN belongs_to bt ON o.Email = bt.Email
JOIN products p ON bt.Product_ID = p.Product_ID
GROUP BY p.Product_ID, p.Product_Name
ORDER BY total_revenue DESC;

GO
SELECT * 
FROM Top_5_Products;


GO
-- View: Seasonality Trends
CREATE VIEW Seasonality_Trends AS
SELECT 
    MONTH(o.Order_Date) AS Month,
    SUM(bt.Quantity * p.Price) AS total_revenue
FROM orders o
JOIN belongs_to bt ON o.Email = bt.Email
JOIN products p ON bt.Product_ID = p.Product_ID
GROUP BY MONTH(o.Order_Date);

GO
SELECT * 
FROM Seasonality_Trends;

GO
-- View: Bottom 2 Products
CREATE VIEW Bottom_2_Products AS
SELECT TOP 2
    p.Product_ID,
    p.Product_Name,
    SUM(bt.Quantity * p.Price) AS total_revenue,
    COUNT(DISTINCT o.Order_ID) AS total_orders
FROM orders o
JOIN belongs_to bt ON o.Email = bt.Email
JOIN products p ON bt.Product_ID = p.Product_ID
GROUP BY p.Product_ID, p.Product_Name
ORDER BY total_revenue ASC;

GO
SELECT * 
FROM Bottom_2_Products;


GO
CREATE VIEW Total_Orders2023 AS
SELECT 
    COUNT(DISTINCT o.Order_ID) AS total_orders
	FROM orders o
JOIN belongs_to bt ON o.Email = bt.Email
JOIN products p ON bt.Product_ID = p.Product_ID
WHERE YEAR(o.Order_Date) = 2023;

GO
SELECT * 
FROM Total_Orders2023;

GO
--View: Cancelled Orders for 2023
CREATE VIEW Cancelled_Orders_2023 AS
SELECT 
    COUNT(DISTINCT Order_ID) AS cancelled_orders,
    COUNT(DISTINCT Order_ID) * 100.0 / (SELECT COUNT(DISTINCT Order_ID) FROM orders WHERE YEAR(Order_Date) = 2023) AS percentage_cancelled
FROM orders
WHERE YEAR(Order_Date) = 2023 AND Order_Status = 'Cancelled';

GO
SELECT * 
FROM Cancelled_Orders_2023;

GO
-- View: Total Revenue for 2023 vs Target
CREATE VIEW Total_Revenue_2023 AS
SELECT 
    SUM(bt.Quantity * p.Price) AS total_revenue,
    300000 AS revenue_target,
    (SUM(bt.Quantity * p.Price) * 100.0 / 300000) AS percentage_to_target
FROM orders o
JOIN belongs_to bt ON o.Email = bt.Email
JOIN products p ON bt.Product_ID = p.Product_ID
WHERE YEAR(o.Order_Date) = 2023;

GO
SELECT * 
FROM Total_Revenue_2023;

GO
-- View: Total Products Sold in 2023
CREATE VIEW Total_Products_Sold_2023 AS
SELECT 
    SUM(bt.Quantity) AS total_products_sold
FROM orders o
JOIN belongs_to bt ON o.Email = bt.Email
WHERE YEAR(o.Order_Date) = 2023;

GO
SELECT * 
FROM Total_Products_Sold_2023;

GO
-- View: Average Order Price in 2023
CREATE VIEW Average_Order_Price_2023 AS
SELECT 
    SUM(bt.Quantity * p.Price) * 1.0 / COUNT(DISTINCT o.Order_ID) AS average_order_price
FROM orders o
JOIN belongs_to bt ON o.Email = bt.Email
JOIN products p ON bt.Product_ID = p.Product_ID
WHERE YEAR(o.Order_Date) = 2023;

GO
SELECT * 
FROM Average_Order_Price_2023;

GO
-- View: Revenue by Year (2020-2023)
CREATE VIEW Revenue_By_Year AS
SELECT 
    YEAR(o.Order_Date) AS Year,
    SUM(bt.Quantity * p.Price) AS total_revenue
FROM orders o
JOIN belongs_to bt ON o.Email = bt.Email
JOIN products p ON bt.Product_ID = p.Product_ID
WHERE YEAR(o.Order_Date) BETWEEN 2020 AND 2023
GROUP BY YEAR(o.Order_Date);

GO
SELECT *
FROM Revenue_By_Year
ORDER BY Year;
