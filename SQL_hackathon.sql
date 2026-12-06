
USE Sahulat_data;
GO

/* =========================================
   1. TABLE ROW COUNT VALIDATION
   ========================================= */

SELECT COUNT(*) AS Total_Customers
FROM [service].[customers];

SELECT COUNT(*) AS Total_Providers
FROM [service].[providers];

SELECT COUNT(*) AS Total_Services
FROM [service].[services];

SELECT COUNT(*) AS Total_Bookings
FROM [service].[Sahulat_Data_Pack];

SELECT COUNT(*) AS Total_Payments
FROM [service].[payments];

SELECT COUNT(*) AS Total_Reviews
FROM [service].[reviews];


/* =========================================
   2. PRIMARY KEY UNIQUENESS CHECKS
   ========================================= */

SELECT
    COUNT(*) AS TotalRows,
    COUNT(DISTINCT customer_id) AS UniqueIDs
FROM [service].[customers];

SELECT
    COUNT(*) AS TotalRows,
    COUNT(DISTINCT provider_id) AS UniqueIDs
FROM [service].[providers];

SELECT
    COUNT(*) AS TotalRows,
    COUNT(DISTINCT service_id) AS UniqueIDs
FROM [service].[services];

SELECT
    COUNT(*) AS TotalRows,
    COUNT(DISTINCT booking_id) AS UniqueIDs
FROM [service].[Sahulat_Data_Pack];


/* =========================================
   3. FOREIGN KEY / ORPHAN CHECKS
   ========================================= */

-- Bookings to Customers
SELECT b.customer_id
FROM [service].[Sahulat_Data_Pack] b
LEFT JOIN [service].[customers] c
    ON b.customer_id = c.customer_id
WHERE c.customer_id IS NULL;

-- Bookings to Providers
-- NOTE: Provider IDs currently have mismatched formats.
SELECT b.provider_id
FROM [service].[Sahulat_Data_Pack] b
LEFT JOIN [service].[providers] p
    ON b.provider_id = p.provider_id
WHERE p.provider_id IS NULL;

-- Payments to Bookings
SELECT p.booking_id
FROM [service].[payments] p
LEFT JOIN [service].[Sahulat_Data_Pack] b
    ON p.booking_id = b.booking_id
WHERE b.booking_id IS NULL;

-- Reviews to Bookings
SELECT r.booking_id
FROM [service].[reviews] r
LEFT JOIN [service].[Sahulat_Data_Pack] b
    ON r.booking_id = b.booking_id
WHERE b.booking_id IS NULL;


/* =========================================
   4. SERVICE ID CONVERSION VALIDATION
   ========================================= */

SELECT
    COUNT(*) AS Total_Rows,
    COUNT(service_id_new) AS Converted_Rows,
    COUNT(DISTINCT service_id_new) AS Unique_Service_IDs
FROM [service].[Sahulat_Data_Pack];

-- Check missing service IDs
SELECT b.service_id_new
FROM [service].[Sahulat_Data_Pack] b
LEFT JOIN [service].[services] s
    ON b.service_id_new = s.service_id
WHERE s.service_id IS NULL;


--Phase 3 – 12 SQL Analysis Questions


-- Q1: Monthly Bookings

SELECT
    YEAR(booked_at) AS Booking_Year,
    MONTH(booked_at) AS Booking_Month,
    COUNT(*) AS Total_Bookings
FROM [service].[Sahulat_Data_Pack]
GROUP BY
    YEAR(booked_at),
    MONTH(booked_at)
ORDER BY
    Booking_Year,
    Booking_Month;



-- Q2: Top 10 Services by Revenue

SELECT TOP 10
    s.service_id,
    s.category,
    COUNT(DISTINCT b.booking_id) AS Total_Bookings,
    SUM(p.amount_pkr) AS Total_Revenue
FROM [service].[Sahulat_Data_Pack] b
INNER JOIN [service].[services] s
    ON b.service_id_new = s.service_id
INNER JOIN [service].[payments] p
    ON b.booking_id = p.booking_id
GROUP BY
    s.service_id,
    s.category
ORDER BY
    Total_Revenue DESC;

-- Q3: Bookings by Status

SELECT
    status,
    COUNT(*) AS Total_Bookings
FROM [service].[Sahulat_Data_Pack]
GROUP BY status
ORDER BY Total_Bookings DESC;

-- Q4: Customers and Revenue per Area

WITH CustomerCounts AS (
    SELECT
        area,
        COUNT(DISTINCT customer_id) AS Total_Customers
    FROM [service].[Sahulat_Data_Pack]
    GROUP BY area
),
AreaRevenue AS (
    SELECT
        b.area,
        SUM(p.amount_pkr) AS Total_Revenue
    FROM [service].[Sahulat_Data_Pack] b
    INNER JOIN [service].[payments] p
        ON b.booking_id = p.booking_id
    GROUP BY b.area
)
SELECT
    c.area,
    c.Total_Customers,
    r.Total_Revenue
FROM CustomerCounts c
LEFT JOIN AreaRevenue r
    ON c.area = r.area
ORDER BY r.Total_Revenue DESC;



-- Q5: Average Rating per Category

SELECT
    s.category,
    COUNT(r.booking_id) AS Total_Reviews,
    AVG(CAST(r.rating AS DECIMAL(10,2))) AS Average_Rating
FROM [service].[reviews] r
INNER JOIN [service].[Sahulat_Data_Pack] b
    ON r.booking_id = b.booking_id
INNER JOIN [service].[services] s
    ON b.service_id_new = s.service_id
GROUP BY s.category
HAVING COUNT(r.booking_id) >= 50
ORDER BY Average_Rating DESC;

-- Q6: Payment Method Share with Average Amount

-- Q6: Payment Method Share with Average Amount

SELECT
    method,
    COUNT(*) AS Total_Payments,
    CAST(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER ()
        AS DECIMAL(10,2)
    ) AS Payment_Share_Percent,
    AVG(CAST(amount_pkr AS DECIMAL(10,2))) AS Average_Amount
FROM [service].[payments]
GROUP BY method
ORDER BY Total_Payments DESC;

-- Q7: Average Days from Booking to Scheduled Date per Area

SELECT
    area,
    AVG(
        CAST(DATEDIFF(DAY, booked_at, scheduled_for) AS DECIMAL(10,2))
    ) AS Average_Days
FROM [service].[Sahulat_Data_Pack]
GROUP BY area
ORDER BY Average_Days DESC;

-- Q8: Top 10 Providers by Revenue with Average Rating

SELECT
    b.provider_id,
    SUM(p.amount_pkr) AS Total_Revenue
FROM [service].[Sahulat_Data_Pack] b
INNER JOIN [service].[payments] p
    ON b.booking_id = p.booking_id
GROUP BY b.provider_id
ORDER BY Total_Revenue DESC;


-- Q9: Monthly Revenue with Month-over-Month Growth

WITH MonthlyRevenue AS (
    SELECT
        YEAR(p.paid_at) AS Revenue_Year,
        MONTH(p.paid_at) AS Revenue_Month,
        SUM(p.amount_pkr) AS Total_Revenue
    FROM [service].[payments] p
    GROUP BY
        YEAR(p.paid_at),
        MONTH(p.paid_at)
),
RevenueGrowth AS (
    SELECT
        Revenue_Year,
        Revenue_Month,
        Total_Revenue,
        LAG(Total_Revenue) OVER (
            ORDER BY Revenue_Year, Revenue_Month
        ) AS Previous_Month_Revenue
    FROM MonthlyRevenue
)
SELECT
    Revenue_Year,
    Revenue_Month,
    Total_Revenue,
    CAST(
        (Total_Revenue - Previous_Month_Revenue) * 100.0
        / NULLIF(Previous_Month_Revenue, 0)
        AS DECIMAL(10,2)
    ) AS Growth_Percent
FROM RevenueGrowth
ORDER BY Revenue_Year, Revenue_Month;

-- Q10: Top 3 Services by Revenue Within Each Area

WITH ServiceRevenue AS (
    SELECT
        b.area,
        s.service_id,
        s.category,
        SUM(p.amount_pkr) AS Total_Revenue
    FROM [service].[Sahulat_Data_Pack] b
    INNER JOIN [service].[services] s
        ON b.service_id_new = s.service_id
    INNER JOIN [service].[payments] p
        ON b.booking_id = p.booking_id
    GROUP BY
        b.area,
        s.service_id,
        s.category
),
RankedServices AS (
    SELECT
        area,
        service_id,
        category,
        Total_Revenue,
        ROW_NUMBER() OVER (
            PARTITION BY area
            ORDER BY Total_Revenue DESC
        ) AS Service_Rank
    FROM ServiceRevenue
)
SELECT
    area,
    service_id,
    category,
    Total_Revenue,
    Service_Rank
FROM RankedServices
WHERE Service_Rank <= 3
ORDER BY area, Service_Rank;


-- Q11: Average Quoted Price per Category

SELECT
    s.category,
    COUNT(*) AS Total_Bookings,
    AVG(CAST(b.quoted_price_pkr AS DECIMAL(10,2))) AS Average_Quoted_Price
FROM [service].[Sahulat_Data_Pack] b
INNER JOIN [service].[services] s
    ON b.service_id_new = s.service_id
GROUP BY s.category
ORDER BY Average_Quoted_Price DESC;


-- Q12: Customers with More Than 10 Bookings

SELECT
    customer_id,
    COUNT(*) AS Total_Bookings
FROM [service].[Sahulat_Data_Pack]
GROUP BY customer_id
HAVING COUNT(*) > 10
ORDER BY Total_Bookings DESC;