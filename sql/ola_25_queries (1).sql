-- =====================================================================
-- OLA BOOKINGS PROJECT : YOUR 25 QUERIES (matches your table ola.booking)
-- Run ola_fix_column_types.sql ONCE before these queries.
-- Tip: select ONE query and press Ctrl + Enter to run only that query.
-- =====================================================================
USE ola;

/* =====================================================================
   SECTION A: BASIC QUERIES (Q1-Q10)
   ===================================================================== */

-- Q1. Retrieve all successful bookings
SELECT * FROM booking WHERE Booking_Status = 'Success';

-- Q2. Find the average ride distance for each vehicle type
SELECT Vehicle_Type, AVG(Ride_Distance) AS avg_distance
FROM booking
GROUP BY Vehicle_Type;

-- Q3. Get the total number of canceled rides by customers
SELECT COUNT(*) AS cancelled_by_customer
FROM booking
WHERE Booking_Status = 'Canceled by Customer';

-- Q4. List the top 5 customers who booked the highest number of rides
SELECT Customer_ID, COUNT(Booking_ID) AS total_rides
FROM booking
GROUP BY Customer_ID
ORDER BY total_rides DESC
LIMIT 5;

-- Q5. Get the number of rides canceled by drivers due to personal and car-related issues
SELECT COUNT(*) AS driver_cancel_personal_car
FROM booking
WHERE driver_cancel_reason = 'Personal & Car related issue';

-- Q6. Find the maximum and minimum driver ratings for Prime Sedan bookings
SELECT MAX(driver_rating) AS max_rating, MIN(driver_rating) AS min_rating
FROM booking
WHERE Vehicle_Type = 'Prime Sedan';

-- Q7. Retrieve all rides where payment was made using UPI
SELECT * FROM booking WHERE Payment_Method = 'UPI';

-- Q8. Find the average customer rating per vehicle type
SELECT Vehicle_Type, AVG(Customer_Rating) AS avg_customer_rating
FROM booking
GROUP BY Vehicle_Type;

-- Q9. Calculate the total booking value of rides completed successfully
SELECT SUM(Booking_Value) AS total_successful_value
FROM booking
WHERE Booking_Status = 'Success';

-- Q10. List all incomplete rides along with the reason
SELECT Booking_ID, incomplete_reason
FROM booking
WHERE incomplete_ride = 'Yes';


/* =====================================================================
   SECTION B: BUSINESS KPI QUERIES (Q11-Q15)
   Skills: conditional aggregation (CASE WHEN), date functions
   ===================================================================== */

-- Q11. What are the overall success rate, failure rate and total revenue?
-- Why it matters: headline numbers for the dashboard KPI cards and README.
SELECT
    COUNT(*)                                                        AS total_bookings,
    SUM(CASE WHEN Booking_Status = 'Success' THEN 1 ELSE 0 END)     AS successful_bookings,
    ROUND(100 * SUM(CASE WHEN Booking_Status = 'Success' THEN 1 ELSE 0 END)
          / COUNT(*), 2)                                            AS success_rate_pct,
    ROUND(100 * SUM(CASE WHEN Booking_Status <> 'Success' THEN 1 ELSE 0 END)
          / COUNT(*), 2)                                            AS failure_rate_pct,
    SUM(CASE WHEN Booking_Status = 'Success' THEN Booking_Value END) AS total_revenue
FROM booking;

-- Q12. What is the cancellation rate for each vehicle type, and which is worst?
-- Why it matters: shows where cancellations concentrate.
SELECT
    Vehicle_Type,
    COUNT(*) AS total_bookings,
    SUM(CASE WHEN Booking_Status = 'Canceled by Customer' THEN 1 ELSE 0 END) AS customer_cancels,
    SUM(CASE WHEN Booking_Status = 'Canceled by Driver'   THEN 1 ELSE 0 END) AS driver_cancels,
    ROUND(100 * SUM(CASE WHEN Booking_Status LIKE 'Canceled%' THEN 1 ELSE 0 END)
          / COUNT(*), 2) AS cancel_rate_pct
FROM booking
GROUP BY Vehicle_Type
ORDER BY cancel_rate_pct DESC;

-- Q13. Which hours of the day have the highest failure rate?
-- Why it matters: identifies peak failure windows for incentives or supply planning.
SELECT
    HOUR(booking_time) AS hour_of_day,
    COUNT(*)     AS bookings,
    ROUND(100 * SUM(CASE WHEN Booking_Status <> 'Success' THEN 1 ELSE 0 END)
          / COUNT(*), 2) AS failure_rate_pct
FROM booking
GROUP BY HOUR(booking_time)
ORDER BY failure_rate_pct DESC;

-- Q14. How do weekday and weekend bookings compare in volume and failure rate?
SELECT
    CASE WHEN DAYOFWEEK(booking_date) IN (1, 7) THEN 'Weekend' ELSE 'Weekday' END AS day_type,
    COUNT(*) AS bookings,
    ROUND(100 * SUM(CASE WHEN Booking_Status <> 'Success' THEN 1 ELSE 0 END)
          / COUNT(*), 2) AS failure_rate_pct,
    ROUND(AVG(Booking_Value), 2) AS avg_booking_value
FROM booking
GROUP BY day_type;

-- Q15. What is the average booking value per km for each vehicle type?
-- Why it matters: a pricing-efficiency check across vehicle categories.
SELECT
    Vehicle_Type,
    ROUND(SUM(Booking_Value) / NULLIF(SUM(Ride_Distance), 0), 2) AS revenue_per_km
FROM booking
WHERE Booking_Status = 'Success'
GROUP BY Vehicle_Type
ORDER BY revenue_per_km DESC;


/* =====================================================================
   SECTION C: WINDOW FUNCTIONS (Q16-Q20)
   Skills: LAG, DENSE_RANK, SUM() OVER, running totals
   ===================================================================== */

-- Q16. How do daily bookings change day over day, and what is the 7-day trend?
-- (The dataset covers one month, so month-over-month is not possible.)
-- Window functions: LAG() and a 7-day moving AVG() OVER
WITH daily AS (
    SELECT booking_date AS booking_date,
           COUNT(*) AS bookings
    FROM booking
    GROUP BY booking_date
)
SELECT
    booking_date,
    bookings,
    LAG(bookings) OVER (ORDER BY booking_date) AS prev_day_bookings,
    ROUND(100 * (bookings - LAG(bookings) OVER (ORDER BY booking_date))
          / NULLIF(LAG(bookings) OVER (ORDER BY booking_date), 0), 2) AS day_over_day_change_pct,
    ROUND(AVG(bookings) OVER (ORDER BY booking_date
                              ROWS BETWEEN 6 PRECEDING AND CURRENT ROW), 2) AS moving_avg_7d
FROM daily
ORDER BY booking_date;

-- Q17. Who are the top 3 customers in each vehicle type by total spend?
-- Window function: DENSE_RANK() with PARTITION BY (handles ties, unlike LIMIT)
WITH spend AS (
    SELECT Vehicle_Type, Customer_ID, SUM(Booking_Value) AS total_spend
    FROM booking
    WHERE Booking_Status = 'Success'
    GROUP BY Vehicle_Type, Customer_ID
),
ranked AS (
    SELECT *,
           DENSE_RANK() OVER (PARTITION BY Vehicle_Type ORDER BY total_spend DESC) AS rnk
    FROM spend
)
SELECT Vehicle_Type, Customer_ID, total_spend, rnk
FROM ranked
WHERE rnk <= 3
ORDER BY Vehicle_Type, rnk;

-- Q18. What share of total revenue does each payment method contribute?
-- Window function: SUM() OVER ()
SELECT
    Payment_Method,
    SUM(Booking_Value) AS revenue,
    ROUND(100 * SUM(Booking_Value) / SUM(SUM(Booking_Value)) OVER (), 2) AS revenue_share_pct
FROM booking
WHERE Booking_Status = 'Success'
GROUP BY Payment_Method
ORDER BY revenue DESC;

-- Q19. What is the running (cumulative) revenue by day?
-- Window function: SUM() OVER (ORDER BY ...)
WITH daily AS (
    SELECT booking_date AS booking_date, SUM(Booking_Value) AS daily_revenue
    FROM booking
    WHERE Booking_Status = 'Success'
    GROUP BY booking_date
)
SELECT
    booking_date,
    daily_revenue,
    SUM(daily_revenue) OVER (ORDER BY booking_date) AS cumulative_revenue
FROM daily
ORDER BY booking_date;

-- Q20. How does each vehicle type's average ride distance compare with the overall average?
-- Window function: AVG() OVER ()
SELECT DISTINCT
    Vehicle_Type,
    ROUND(AVG(Ride_Distance) OVER (PARTITION BY Vehicle_Type), 2) AS vehicle_avg_distance,
    ROUND(AVG(Ride_Distance) OVER (), 2)                           AS overall_avg_distance,
    ROUND(AVG(Ride_Distance) OVER (PARTITION BY Vehicle_Type)
          - AVG(Ride_Distance) OVER (), 2)                         AS difference
FROM booking
WHERE Booking_Status = 'Success';


/* =====================================================================
   SECTION D: CTE-BASED BUSINESS ANALYSIS (Q21-Q25)
   Skills: multi-step CTEs, joins, segmentation, Pareto analysis
   ===================================================================== */

-- Q21. How do one-time, repeat and loyal customers compare in count and revenue?
WITH cust AS (
    SELECT Customer_ID,
           COUNT(*) AS rides,
           SUM(CASE WHEN Booking_Status = 'Success' THEN Booking_Value ELSE 0 END) AS value
    FROM booking
    GROUP BY Customer_ID
),
seg AS (
    SELECT *,
           CASE WHEN rides = 1 THEN 'One-time'
                WHEN rides BETWEEN 2 AND 3 THEN 'Repeat'
                ELSE 'Loyal (4+)' END AS segment
    FROM cust
)
SELECT segment,
       COUNT(*)                      AS customers,
       SUM(value)                    AS total_revenue,
       ROUND(AVG(value), 2)          AS avg_revenue_per_customer
FROM seg
GROUP BY segment
ORDER BY total_revenue DESC;

-- Q22. How much revenue is estimated to be lost to failed bookings, per vehicle type?
-- Estimate = failed bookings x average successful booking value
WITH avg_val AS (
    SELECT Vehicle_Type, AVG(Booking_Value) AS avg_booking_value
    FROM booking
    WHERE Booking_Status = 'Success'
    GROUP BY Vehicle_Type
),
failed AS (
    SELECT Vehicle_Type, COUNT(*) AS failed_bookings
    FROM booking
    WHERE Booking_Status <> 'Success'
    GROUP BY Vehicle_Type
)
SELECT f.Vehicle_Type,
       f.failed_bookings,
       ROUND(a.avg_booking_value, 2)                   AS avg_booking_value,
       ROUND(f.failed_bookings * a.avg_booking_value, 2) AS est_revenue_lost
FROM failed f
JOIN avg_val a ON a.Vehicle_Type = f.Vehicle_Type
ORDER BY est_revenue_lost DESC;

-- Q23. What are the top cancellation reasons, with % share and cumulative % (Pareto)?
-- Combines the driver and customer reason columns (blanks are real NULLs in the clean data).
WITH reasons AS (
    SELECT 'Driver' AS cancelled_by, driver_cancel_reason AS reason
    FROM booking
    WHERE driver_cancel_reason IS NOT NULL AND driver_cancel_reason <> ''
    UNION ALL
    SELECT 'Customer', customer_cancel_reason
    FROM booking
    WHERE customer_cancel_reason IS NOT NULL AND customer_cancel_reason <> ''
),
counts AS (
    SELECT cancelled_by, reason, COUNT(*) AS cnt
    FROM reasons
    GROUP BY cancelled_by, reason
)
SELECT
    cancelled_by,
    reason,
    cnt,
    ROUND(100 * cnt / SUM(cnt) OVER (), 2) AS pct_of_all_cancels,
    ROUND(100 * SUM(cnt) OVER (ORDER BY cnt DESC) / SUM(cnt) OVER (), 2) AS cumulative_pct
FROM counts
ORDER BY cnt DESC;

-- Q24. Which customers have cancelled 3 or more rides, and what share of their bookings is that?
WITH cust_cancels AS (
    SELECT Customer_ID,
           COUNT(*) AS total_bookings,
           SUM(CASE WHEN Booking_Status = 'Canceled by Customer' THEN 1 ELSE 0 END) AS cancels
    FROM booking
    GROUP BY Customer_ID
)
SELECT Customer_ID, total_bookings, cancels,
       ROUND(100 * cancels / total_bookings, 2) AS cancel_share_pct
FROM cust_cancels
WHERE cancels >= 3
ORDER BY cancels DESC, cancel_share_pct DESC;

-- Q25. Do ratings differ between completed rides and incomplete rides?
-- (Only rides that were actually taken have ratings, and they all have Booking_Status = 'Success'.
--  So the useful comparison is incomplete_ride = 'No' versus 'Yes'.)
WITH rated AS (
    SELECT CASE WHEN incomplete_ride = 'Yes' THEN 'Incomplete ride' ELSE 'Completed ride' END AS ride_outcome,
           driver_rating,
           Customer_Rating
    FROM booking
    WHERE driver_rating IS NOT NULL OR Customer_Rating IS NOT NULL
)
SELECT ride_outcome,
       COUNT(*)                       AS rated_bookings,
       ROUND(AVG(driver_rating), 2)  AS avg_driver_rating,
       ROUND(AVG(Customer_Rating), 2) AS avg_customer_rating
FROM rated
GROUP BY ride_outcome;
