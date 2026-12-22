-- =====================================================================================
-- QuickHelp: ONE script — creates the database, loads the data, runs the 9 analysis queries.
-- MySQL 8 / MySQL Workbench. Data is SIMULATED (see README.md).
--
-- Business problem: QuickHelp, a 10-minute home-services company in Bengaluru, is losing
-- bookings because workers are not where and when customers need them. Management must
-- decide where revenue comes from, where and when demand peaks, and how to re-allocate
-- and schedule its 350 workers.
--
-- How to run: paste into one Workbench query tab and press Ctrl+Shift+Enter (run all).
-- Each query's result opens in its own result tab at the bottom.
-- The CSV files are read from MySQL's import folder:
--   C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/quickhelp/*.csv
-- =====================================================================================


-- ===================== PART A: CREATE DATABASE AND TABLES =====================
CREATE DATABASE IF NOT EXISTS quickhelp;
USE quickhelp;

DROP TABLE IF EXISTS worker_shifts, bookings, calendar, customers, workers, services, areas;

CREATE TABLE areas (
    area_id VARCHAR(5) PRIMARY KEY, area_name VARCHAR(40), zone VARCHAR(20),
    est_households INT, affluence_index DECIMAL(4,2), lat DECIMAL(8,4), lon DECIMAL(8,4),
    launch_date DATE);

CREATE TABLE services (
    service_id VARCHAR(5) PRIMARY KEY, service_name VARCHAR(40), category VARCHAR(20),
    list_price_inr INT, duration_min INT);

CREATE TABLE workers (
    worker_id VARCHAR(6) PRIMARY KEY, home_area_id VARCHAR(5), primary_shift VARCHAR(10),
    join_date DATE, weekly_off VARCHAR(3), skill VARCHAR(25), attendance_rate DECIMAL(4,2));

CREATE TABLE customers (
    customer_id VARCHAR(8) PRIMARY KEY, area_id VARCHAR(5), acquisition_channel VARCHAR(20),
    household_type VARCHAR(30), first_booking_date DATE);

CREATE TABLE calendar (
    `date` DATE PRIMARY KEY, day_of_week VARCHAR(3), is_weekend TINYINT,
    week_start DATE, `month` VARCHAR(10), festival_period VARCHAR(20));

CREATE TABLE bookings (
    booking_id VARCHAR(9) PRIMARY KEY, customer_id VARCHAR(8), area_id VARCHAR(5),
    service_id VARCHAR(5), worker_id VARCHAR(6) NULL, requested_at DATETIME, booking_date DATE,
    booking_hour INT, day_of_week VARCHAR(3), booking_type VARCHAR(10), status VARCHAR(25),
    wait_minutes INT NULL, within_sla TINYINT NULL, list_price_inr DECIMAL(8,2),
    discount_inr DECIMAL(8,2), revenue_inr DECIMAL(8,2), customer_rating TINYINT NULL,
    payment_mode VARCHAR(10) NULL,
    INDEX ix_area (area_id), INDEX ix_date (booking_date), INDEX ix_status (status));

CREATE TABLE worker_shifts (
    shift_date DATE, worker_id VARCHAR(6), area_id VARCHAR(5), `shift` VARCHAR(10),
    scheduled_hours INT, attended TINYINT, busy_minutes INT, jobs_done INT, pay_inr INT,
    PRIMARY KEY (shift_date, worker_id), INDEX ix_area_date (area_id, shift_date));


-- ===================== PART B: LOAD THE CSV FILES =====================
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/quickhelp/areas.csv'
INTO TABLE areas FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\r\n' IGNORE 1 LINES;

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/quickhelp/services.csv'
INTO TABLE services FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\r\n' IGNORE 1 LINES;

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/quickhelp/workers.csv'
INTO TABLE workers FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\r\n' IGNORE 1 LINES;

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/quickhelp/customers.csv'
INTO TABLE customers FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\r\n' IGNORE 1 LINES;

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/quickhelp/calendar.csv'
INTO TABLE calendar FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\r\n' IGNORE 1 LINES
(`date`, day_of_week, @is_weekend, week_start, `month`, festival_period)
SET is_weekend = (@is_weekend = 'True');

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/quickhelp/bookings.csv'
INTO TABLE bookings FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\r\n' IGNORE 1 LINES
(booking_id, customer_id, area_id, service_id, @worker_id, requested_at, booking_date,
 booking_hour, day_of_week, booking_type, status, @wait_minutes, @within_sla,
 list_price_inr, discount_inr, revenue_inr, @customer_rating, @payment_mode)
SET worker_id       = NULLIF(@worker_id, ''),
    wait_minutes    = NULLIF(@wait_minutes, ''),
    within_sla      = NULLIF(@within_sla, ''),
    customer_rating = NULLIF(@customer_rating, ''),
    payment_mode    = NULLIF(@payment_mode, '');

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/quickhelp/worker_shifts.csv'
INTO TABLE worker_shifts FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\r\n' IGNORE 1 LINES;

-- Check: expected 119477 / 23338 / 350 / 30239 / 15 / 8 / 91
SELECT 'bookings' AS table_name, COUNT(*) AS row_count FROM bookings
UNION ALL SELECT 'worker_shifts', COUNT(*) FROM worker_shifts
UNION ALL SELECT 'workers', COUNT(*) FROM workers
UNION ALL SELECT 'customers', COUNT(*) FROM customers
UNION ALL SELECT 'areas', COUNT(*) FROM areas
UNION ALL SELECT 'services', COUNT(*) FROM services
UNION ALL SELECT 'calendar', COUNT(*) FROM calendar;


-- ===================== PART C: ANALYSIS QUERIES =====================

-- Q1. How is the business performing overall? (headline KPIs)
SELECT
    COUNT(*)                                                         AS total_bookings,
    SUM(CASE WHEN status = 'completed' THEN 1 ELSE 0 END)            AS completed,
    ROUND(100.0 * AVG(CASE WHEN status = 'completed' THEN 1 ELSE 0 END), 1)             AS fulfilment_pct,
    ROUND(100.0 * AVG(CASE WHEN status = 'unfulfilled_no_worker' THEN 1 ELSE 0 END), 1) AS lost_no_worker_pct,
    ROUND(100.0 * AVG(CASE WHEN status = 'cancelled_by_customer' THEN 1 ELSE 0 END), 1) AS cancelled_pct,
    SUM(revenue_inr)                                                 AS revenue_inr,
    ROUND(SUM(revenue_inr) / SUM(CASE WHEN status = 'completed' THEN 1 ELSE 0 END), 0) AS avg_order_value_inr,
    ROUND(AVG(wait_minutes), 1)                                      AS avg_wait_min,
    ROUND(100.0 * AVG(within_sla), 1)                                AS within_15min_pct,
    ROUND(AVG(customer_rating), 2)                                   AS avg_rating
FROM bookings;


-- Q2. Where does revenue come from, and how much leaks away, by area?
--     Lost revenue = list price of bookings we could not serve or that were cancelled.
SELECT
    a.area_name,
    a.zone,
    COUNT(*)                                                         AS bookings,
    SUM(b.revenue_inr)                                               AS revenue_inr,
    ROUND(100.0 * SUM(b.revenue_inr) / SUM(SUM(b.revenue_inr)) OVER (), 1) AS revenue_share_pct,
    SUM(CASE WHEN b.status <> 'completed' THEN b.list_price_inr ELSE 0 END) AS revenue_lost_inr,
    ROUND(100.0 * AVG(CASE WHEN b.status = 'unfulfilled_no_worker' THEN 1 ELSE 0 END), 1) AS lost_no_worker_pct,
    ROUND(AVG(b.wait_minutes), 1)                                    AS avg_wait_min
FROM bookings b
JOIN areas a ON a.area_id = b.area_id
GROUP BY a.area_name, a.zone
ORDER BY revenue_inr DESC;


-- Q3. Which services earn the money?
SELECT
    s.category,
    s.service_name,
    s.list_price_inr,
    SUM(CASE WHEN b.status = 'completed' THEN 1 ELSE 0 END)          AS jobs_completed,
    SUM(b.revenue_inr)                                               AS revenue_inr,
    ROUND(100.0 * SUM(b.revenue_inr) / SUM(SUM(b.revenue_inr)) OVER (), 1) AS revenue_share_pct,
    ROUND(100.0 * AVG(CASE WHEN b.status = 'unfulfilled_no_worker' THEN 1 ELSE 0 END), 1) AS lost_no_worker_pct
FROM bookings b
JOIN services s ON s.service_id = b.service_id
GROUP BY s.category, s.service_name, s.list_price_inr
ORDER BY revenue_inr DESC;


-- Q4. When does traffic peak, and when do we fail to serve it? (by hour of day)
SELECT
    booking_hour,
    COUNT(*)                                                         AS bookings,
    ROUND(COUNT(*) * 1.0 / (SELECT COUNT(*) FROM calendar), 0)       AS avg_bookings_per_day,
    ROUND(100.0 * AVG(CASE WHEN status = 'unfulfilled_no_worker' THEN 1 ELSE 0 END), 1) AS lost_no_worker_pct,
    ROUND(AVG(wait_minutes), 1)                                      AS avg_wait_min,
    ROUND(100.0 * AVG(within_sla), 1)                                AS within_15min_pct
FROM bookings
GROUP BY booking_hour
ORDER BY booking_hour;


-- Q5. Do we have enough workers on shift at each hour?
--     Workers on shift per hour (from the roster) vs bookings per hour, averaged over days.
--     Shift windows: Morning 06-14, Day 10-18, Evening 13-21.
WITH shift_window (shift, start_hour, end_hour) AS (
    SELECT 'Morning', 6, 14 UNION ALL SELECT 'Day', 10, 18 UNION ALL SELECT 'Evening', 13, 21
),
hours (h) AS (
    SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9 UNION ALL SELECT 10
    UNION ALL SELECT 11 UNION ALL SELECT 12 UNION ALL SELECT 13 UNION ALL SELECT 14 UNION ALL SELECT 15
    UNION ALL SELECT 16 UNION ALL SELECT 17 UNION ALL SELECT 18 UNION ALL SELECT 19 UNION ALL SELECT 20
),
on_shift AS (
    SELECT ws.shift_date, hrs.h, COUNT(*) AS workers
    FROM worker_shifts ws
    JOIN shift_window sw ON sw.shift = ws.shift
    JOIN hours hrs ON hrs.h >= sw.start_hour AND hrs.h < sw.end_hour
    WHERE ws.attended = 1
    GROUP BY ws.shift_date, hrs.h
),
demand AS (
    SELECT booking_date, booking_hour AS h, COUNT(*) AS bookings
    FROM bookings
    GROUP BY booking_date, booking_hour
)
SELECT
    o.h                                                              AS hour,
    ROUND(AVG(o.workers), 0)                                         AS avg_workers_on_shift,
    ROUND(AVG(COALESCE(d.bookings, 0)), 0)                           AS avg_bookings,
    ROUND(AVG(COALESCE(d.bookings, 0) * 1.0 / o.workers), 2)         AS bookings_per_worker
FROM on_shift o
LEFT JOIN demand d ON d.booking_date = o.shift_date AND d.h = o.h
GROUP BY o.h
ORDER BY o.h;


-- Q6. Which areas are under- or over-staffed? (utilisation, service level and margin)
--     Utilisation = busy minutes / (present shifts x 480 min).
--     Contribution margin = revenue - worker pay (other costs not modelled).
WITH supply AS (
    SELECT area_id,
           COUNT(DISTINCT worker_id)                                  AS workers,
           SUM(attended)                                              AS worker_days,
           SUM(busy_minutes) * 1.0 / NULLIF(SUM(attended) * 480, 0)   AS utilisation,
           SUM(pay_inr)                                               AS pay_inr
    FROM worker_shifts
    GROUP BY area_id
),
demand AS (
    SELECT area_id,
           COUNT(*)                                                   AS bookings,
           AVG(CASE WHEN status = 'unfulfilled_no_worker' THEN 1.0 ELSE 0 END) AS lost_rate,
           SUM(revenue_inr)                                           AS revenue_inr
    FROM bookings
    GROUP BY area_id
)
SELECT
    a.area_name,
    s.workers,
    d.bookings,
    ROUND(100 * s.utilisation, 1)                                    AS utilisation_pct,
    ROUND(100 * d.lost_rate, 1)                                      AS lost_no_worker_pct,
    ROUND(d.revenue_inr / s.worker_days, 0)                          AS revenue_per_worker_day,
    ROUND(100.0 * (d.revenue_inr - s.pay_inr) / d.revenue_inr, 1)   AS contribution_margin_pct,
    CASE
        WHEN d.lost_rate >= 0.12 AND s.utilisation >= 0.60 THEN 'Under-staffed: add workers'
        WHEN d.lost_rate >= 0.12                          THEN 'Losing bookings at peaks: fix shift timing'
        WHEN s.utilisation < 0.50                         THEN 'Over-staffed: move workers out'
        ELSE 'Balanced'
    END                                                              AS staffing_verdict
FROM supply s
JOIN demand d ON d.area_id = s.area_id
JOIN areas a  ON a.area_id = s.area_id
ORDER BY d.lost_rate DESC;


-- Q7. How did performance move week by week, and what did the Diwali rush do?
SELECT
    c.week_start,
    MAX(c.festival_period)                                           AS period,
    COUNT(*)                                                         AS bookings,
    ROUND(100.0 * AVG(CASE WHEN b.status = 'completed' THEN 1 ELSE 0 END), 1) AS fulfilment_pct,
    ROUND(100.0 * AVG(CASE WHEN b.status = 'unfulfilled_no_worker' THEN 1 ELSE 0 END), 1) AS lost_no_worker_pct,
    SUM(b.revenue_inr)                                               AS revenue_inr,
    SUM(CASE WHEN b.status <> 'completed' THEN b.list_price_inr ELSE 0 END) AS revenue_lost_inr
FROM bookings b
JOIN calendar c ON c.date = b.booking_date
GROUP BY c.week_start
ORDER BY c.week_start;


-- Q8. Which acquisition channels bring the most valuable customers?
WITH per_customer AS (
    SELECT customer_id,
           COUNT(*)                                                   AS bookings,
           SUM(revenue_inr)                                           AS revenue_inr
    FROM bookings
    GROUP BY customer_id
)
SELECT
    c.acquisition_channel,
    COUNT(*)                                                         AS customers,
    ROUND(AVG(p.bookings), 2)                                        AS avg_bookings_per_customer,
    ROUND(100.0 * AVG(CASE WHEN p.bookings > 1 THEN 1 ELSE 0 END), 1) AS repeat_customer_pct,
    ROUND(AVG(p.revenue_inr), 0)                                     AS revenue_per_customer_inr
FROM customers c
JOIN per_customer p ON p.customer_id = c.customer_id
GROUP BY c.acquisition_channel
ORDER BY revenue_per_customer_inr DESC;


-- Q9. How many workers should each area have for November's demand?
--     Need = November demand (all requests, incl. lost) x (job duration + ~9 min travel)
--            / productive minutes one worker gives per day.
--     One worker on the roster gives 480 min x 65% target utilisation x ~0.78 attendance
--     (6 working days of 7 x ~91% turn-up) = ~243 productive minutes a day.
WITH nov_demand AS (
    SELECT b.area_id,
           SUM(s.duration_min + 9) * 1.0 / 30                         AS demand_min_per_day
    FROM bookings b
    JOIN services s ON s.service_id = b.service_id
    WHERE b.booking_date BETWEEN '2026-11-01' AND '2026-11-30'
    GROUP BY b.area_id
),
current_staff AS (
    SELECT home_area_id AS area_id, COUNT(*) AS workers_now
    FROM workers
    WHERE join_date <= '2026-11-30'
    GROUP BY home_area_id
)
SELECT
    a.area_name,
    cs.workers_now,
    CAST(ROUND(nd.demand_min_per_day / (480 * 0.65 * 0.78)) AS SIGNED) AS workers_needed,
    CAST(ROUND(nd.demand_min_per_day / (480 * 0.65 * 0.78)) AS SIGNED) - cs.workers_now AS gap
FROM nov_demand nd
JOIN current_staff cs ON cs.area_id = nd.area_id
JOIN areas a ON a.area_id = nd.area_id
ORDER BY gap DESC;
