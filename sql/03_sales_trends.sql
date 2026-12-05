-- ============================================================
-- 03. Sales trends — when do customers order?
-- Used for staffing, oven capacity and promotion timing
-- ============================================================
USE pizza_sales_db;

-- 3.1 Orders and revenue by day of week
SELECT DAYNAME(order_date)                  AS order_day,
       COUNT(DISTINCT order_id)             AS total_orders,
       ROUND(SUM(total_price), 2)           AS revenue
FROM pizza_sales
GROUP BY DAYOFWEEK(order_date), DAYNAME(order_date)
ORDER BY DAYOFWEEK(order_date);

-- 3.2 Orders by hour of day — peak-hour staffing
SELECT HOUR(order_time)                     AS order_hour,
       COUNT(DISTINCT order_id)             AS total_orders,
       ROUND(100 * COUNT(DISTINCT order_id)
             / (SELECT COUNT(DISTINCT order_id) FROM pizza_sales), 2) AS pct_of_orders
FROM pizza_sales
GROUP BY HOUR(order_time)
ORDER BY order_hour;

-- 3.3 Monthly orders and revenue
SELECT MONTH(order_date)                    AS month_no,
       MONTHNAME(order_date)                AS month_name,
       COUNT(DISTINCT order_id)             AS total_orders,
       ROUND(SUM(total_price), 2)           AS revenue
FROM pizza_sales
GROUP BY MONTH(order_date), MONTHNAME(order_date)
ORDER BY month_no;
