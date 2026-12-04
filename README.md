# Ola Ride Bookings Analysis (SQL)

An end-to-end SQL analysis of 103,024 Ola ride bookings from July 2024. The project covers data cleaning, loading into MySQL, and 25 queries that answer business questions on bookings, cancellations, revenue, customers and trends.

**Tools:** MySQL, MySQL Workbench, Python (pandas) for cleaning

---

## Problem Statement

Ola earns revenue only from completed rides, yet **37.9% of bookings fail** because the customer cancels, the driver cancels, or no driver is found. Every failed booking is a lost fare and a poor customer experience.

This project analyses one month of booking data to answer:
1. How much of the demand is lost, and how much revenue does that represent?
2. Why do bookings get cancelled, and who is responsible (customers or drivers)?
3. When, where and on which vehicle types do failures concentrate?
4. How do vehicle types, payment methods and customer groups contribute to revenue?
5. How does revenue change from day to day across the month?

---

## Dataset

| Item | Detail |
|---|---|
| Rows | 103,024 bookings (1 to 31 July 2024) |
| Granularity | One row per booking |
| Booking outcomes | Success, Canceled by Driver, Canceled by Customer, Driver Not Found |
| Vehicle types | Auto, Bike, eBike, Mini, Prime Plus, Prime Sedan, Prime SUV |
| Locations | 50 pickup and drop areas of Bengaluru |
| Key columns | status, vehicle type, pickup/drop, booking value, ride distance, payment method, driver and customer ratings, cancellation and incomplete-ride reasons, turnaround times (V_TAT, C_TAT) |

---

## Data Cleaning

Done in pandas before loading into MySQL:

- Removed the `Vehicle Images` column, because every value was a `#NAME?` error.
- Converted the text `"null"` into real `NULL` values.
- Split the date-time column into a `DATE` column and a 24-hour `TIME` column.
- Set `ride_distance` to `NULL` for cancelled and failed bookings (it was `0`), so averages use completed rides only.
- Trimmed text columns and checked for duplicate booking IDs (none found).
- Fixed column types in MySQL (dates, times, integers, decimals).

---

## SQL Queries (25)

All queries are in [`sql/ola_25_queries.sql`](sql/ola_25_queries.sql).

| Section | Queries | Skills used |
|---|---|---|
| A. Basic queries | Q1 to Q10 | `SELECT`, `WHERE`, `GROUP BY`, `ORDER BY`, `LIMIT`, aggregate functions |
| B. Business KPIs | Q11 to Q15 | `CASE WHEN` (conditional aggregation), date and time functions, `NULLIF` |
| C. Window functions | Q16 to Q20 | `LAG`, `DENSE_RANK`, `SUM() OVER`, `AVG() OVER`, running totals, 7-day moving average |
| D. CTE-based analysis | Q21 to Q25 | multi-step CTEs, joins, `UNION ALL`, customer segmentation, Pareto analysis |

---

## Key Insights

**Booking outcomes**
- Only **62.09%** of bookings are completed. Drivers cancel 17.89%, customers cancel 10.19%, and no driver is found for 9.83%.
- Completed rides generated **35.08 million** in revenue, with an average fare of **548**.
- Failed bookings are estimated to have cost about **21.4 million** in lost revenue (failed bookings multiplied by the average successful fare for each vehicle type). That is roughly 61% of the revenue actually earned.
- 3,926 completed bookings (6.1%) were left incomplete, mainly because of customer demand (1,601) and vehicle breakdown (1,591).

**Cancellations**
- Drivers cancel more often than customers: 18,434 driver cancellations against 10,499 from customers.
- The top driver reason is **personal and car-related issues** (35.5% of driver cancellations). The top customer reason is **the driver not moving towards the pickup location** (30.2% of customer cancellations).
- Together, the top 4 reasons explain about 65% of all cancellations (Pareto analysis, Q23), so a few fixes would cover most of the problem.
- One in four customer cancellations (25.4%) happens because the driver asked the customer to cancel.

**Vehicles, payments and pricing**
- Prime Sedan earns the most revenue (5.22 million) and Prime SUV the least (4.88 million), but the gap between vehicle types is small.
- **Auto** rides are much shorter: 10 km on average, against about 25 km for every other type. Its revenue per km is **54.89**, about 2.5 times the 21.7 to 22.3 range of other vehicle types.
- **Cash** is the top payment method (54.8% of rides), followed by UPI (40.5%). Cards together are under 5%.

**Time and customers**
- Failure rates are almost flat across the day (about 36.4% to 39.6%). The highest failure hour is 10 am (39.6%) and demand peaks around noon.
- Weekday and weekend bookings behave alike: failure rate is 37.96% on weekdays and 37.76% on weekends, and the daily booking volume is about the same.
- Daily revenue peaked on 2 July (1.19 million) and was lowest on 31 July (1.07 million).
- **91.6%** of customers (86,590 of 94,544) booked only once. The 27 loyal customers (4 or more bookings) are a tiny group, but each is worth far more (1,312 per customer against 341 for one-time customers).
- Repeat customers (2 to 3 bookings) are 8.4% of customers but bring 15.8% of revenue.

---

## Recommendations

1. **Cut driver cancellations first.** They are the largest source of lost rides. Test driver incentives for accepting and completing rides, and handle vehicle and personal-issue cancellations with better driver availability checks.
2. **Fix the "driver not moving" problem.** Use live pickup tracking and automatic reassignment when a driver is not heading to the pickup point.
3. **Stop drivers asking customers to cancel.** Add penalties or flags for this behaviour.
4. **Improve repeat usage.** With over 90% one-time customers, a loyalty or second-ride offer has a large upside.
5. **Review Auto pricing.** Its fare per km is far above other vehicle types, so check whether it is priced correctly or whether the distance data is limited.
6. **Target the worst pickup areas.** Vijayanagar, Tumkur Road and Whitefield have the highest cancellation rates (about 30% of bookings cancelled). Add driver supply there, which also helps reduce the 9.83% of bookings where no driver is found.

---

## Notes and Limitations

- The data covers one month only, so month-over-month trends are not possible.
- Differences between vehicle types, hours and weekdays are small. These patterns should be treated as indicative and tested with more data.
- Fares do not rise strongly with distance in this dataset, so fare per km should be read with care.

---

## How to Run

1. Install MySQL and MySQL Workbench.
2. Load `data/ola_bookings_clean.csv` into a database named `ola`, in a table named `booking` (Table Data Import Wizard).
3. Run `sql/fix_column_types.sql` once to turn blank cells into `NULL` and set proper column types.
4. Open `sql/ola_25_queries.sql`, select a query and press **Ctrl + Enter**.

## Project Structure

```
ola-ride-analysis/
|-- data/
|   |-- ola_bookings_clean.csv
|-- sql/
|   |-- fix_column_types.sql
|   |-- ola_25_queries.sql
|-- README.md
```

## Next Steps

- Power BI dashboard with KPI cards, trend lines and cancellation breakdowns
- Python EDA (pandas, matplotlib, seaborn) on the same dataset
