-- Run this ONCE on your current table ola.booking.
-- It (1) turns blank cells into real NULLs and (2) changes the text columns
-- to proper types (dates, times, numbers) so AVG, MAX, MIN and date functions work correctly.
USE ola;

SET SQL_SAFE_UPDATES = 0;

UPDATE booking
SET v_tat                  = NULLIF(v_tat, ''),
    c_tat                  = NULLIF(c_tat, ''),
    customer_cancel_reason = NULLIF(customer_cancel_reason, ''),
    driver_cancel_reason   = NULLIF(driver_cancel_reason, ''),
    incomplete_ride        = NULLIF(incomplete_ride, ''),
    incomplete_reason      = NULLIF(incomplete_reason, ''),
    payment_method         = NULLIF(payment_method, ''),
    ride_distance          = NULLIF(ride_distance, ''),
    driver_rating          = NULLIF(driver_rating, ''),
    customer_rating        = NULLIF(customer_rating, '');

ALTER TABLE booking
  MODIFY booking_date    DATE,
  MODIFY booking_time    TIME,
  MODIFY v_tat           INT,
  MODIFY c_tat           INT,
  MODIFY ride_distance   INT,
  MODIFY driver_rating   DECIMAL(2,1),
  MODIFY customer_rating DECIMAL(2,1);

-- Check: expected  103024 | 63967 | 63967 | 63967
SELECT COUNT(*)           AS total_rows,
       COUNT(ride_distance) AS rows_with_distance,
       COUNT(driver_rating) AS rows_with_driver_rating,
       COUNT(payment_method) AS rows_with_payment
FROM booking;
