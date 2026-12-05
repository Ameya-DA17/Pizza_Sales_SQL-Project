-- ============================================================
-- 04. Product performance — what sells, and what doesn't?
-- ============================================================
USE pizza_sales_db;

-- 4.1 Revenue share by category
SELECT pizza_category,
       ROUND(SUM(total_price), 2)                                                AS revenue,
       ROUND(100 * SUM(total_price) / (SELECT SUM(total_price) FROM pizza_sales), 2) AS pct_revenue
FROM pizza_sales
GROUP BY pizza_category
ORDER BY revenue DESC;

-- 4.2 Revenue share by size
SELECT pizza_size,
       ROUND(SUM(total_price), 2)                                                AS revenue,
       ROUND(100 * SUM(total_price) / (SELECT SUM(total_price) FROM pizza_sales), 2) AS pct_revenue
FROM pizza_sales
GROUP BY pizza_size
ORDER BY FIELD(pizza_size, 'S', 'M', 'L', 'XL', 'XXL');

-- 4.3 Top 5 and bottom 5 pizzas by revenue, quantity and orders (one result set)
WITH pizza_stats AS (
    SELECT pizza_name,
           SUM(total_price)         AS revenue,
           SUM(quantity)            AS qty,
           COUNT(DISTINCT order_id) AS orders
    FROM pizza_sales
    GROUP BY pizza_name
)
SELECT 'Top 5'    AS bucket, pizza_name, ROUND(revenue, 2) AS revenue, qty, orders
FROM (SELECT * FROM pizza_stats ORDER BY revenue DESC LIMIT 5) t
UNION ALL
SELECT 'Bottom 5' AS bucket, pizza_name, ROUND(revenue, 2), qty, orders
FROM (SELECT * FROM pizza_stats ORDER BY revenue ASC  LIMIT 5) b;
