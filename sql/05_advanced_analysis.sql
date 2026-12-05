-- ============================================================
-- 05. Advanced analysis — business problems solved with CTEs,
--     window functions, self-joins and recursive SQL (MySQL 8)
-- ============================================================
USE pizza_sales_db;

-- ------------------------------------------------------------
-- 5.1 Month-over-month revenue growth + running total
-- Problem: management wants to see momentum, not just monthly totals
-- ------------------------------------------------------------
WITH monthly AS (
    SELECT MONTH(order_date) AS month_no,
           MONTHNAME(order_date) AS month_name,
           SUM(total_price) AS revenue
    FROM pizza_sales
    GROUP BY MONTH(order_date), MONTHNAME(order_date)
)
SELECT month_name,
       ROUND(revenue, 2) AS revenue,
       ROUND(100 * (revenue - LAG(revenue) OVER (ORDER BY month_no))
             / LAG(revenue) OVER (ORDER BY month_no), 2)                AS mom_growth_pct,
       ROUND(SUM(revenue) OVER (ORDER BY month_no), 2)                 AS running_revenue,
       ROUND(100 * SUM(revenue) OVER (ORDER BY month_no)
             / SUM(revenue) OVER (), 2)                                 AS pct_of_year_achieved
FROM monthly
ORDER BY month_no;

-- ------------------------------------------------------------
-- 5.2 Top 3 pizzas within each category
-- Problem: category managers need their own best-sellers, not a global list
-- ------------------------------------------------------------
WITH ranked AS (
    SELECT pizza_category, pizza_name,
           SUM(total_price) AS revenue,
           DENSE_RANK() OVER (PARTITION BY pizza_category
                              ORDER BY SUM(total_price) DESC) AS rnk
    FROM pizza_sales
    GROUP BY pizza_category, pizza_name
)
SELECT pizza_category, rnk, pizza_name, ROUND(revenue, 2) AS revenue
FROM ranked
WHERE rnk <= 3
ORDER BY pizza_category, rnk;

-- ------------------------------------------------------------
-- 5.3 Pareto (80/20) analysis
-- Problem: how many of the 32 pizzas drive 80% of revenue?
-- ------------------------------------------------------------
WITH pizza_rev AS (
    SELECT pizza_name, SUM(total_price) AS revenue
    FROM pizza_sales
    GROUP BY pizza_name
),
cumulative AS (
    SELECT pizza_name, revenue,
           ROW_NUMBER() OVER (ORDER BY revenue DESC)                       AS rank_no,
           100 * SUM(revenue) OVER (ORDER BY revenue DESC
                                    ROWS UNBOUNDED PRECEDING)
               / SUM(revenue) OVER ()                                      AS cum_pct
    FROM pizza_rev
)
SELECT COUNT(*)                                      AS pizzas_needed_for_80pct,
       (SELECT COUNT(*) FROM pizza_rev)              AS total_pizzas,
       ROUND(100 * COUNT(*) / (SELECT COUNT(*) FROM pizza_rev), 1) AS pct_of_menu
FROM cumulative
WHERE cum_pct - 100 * revenue / (SELECT SUM(revenue) FROM pizza_rev) < 80;

-- ------------------------------------------------------------
-- 5.4 Menu rationalisation — candidates to remove or reprice
-- Problem: which pizzas earn < 2% of revenue AND sell below the average pizza?
-- ------------------------------------------------------------
WITH pizza_stats AS (
    SELECT pizza_name, pizza_category,
           SUM(total_price) AS revenue,
           SUM(quantity)    AS qty
    FROM pizza_sales
    GROUP BY pizza_name, pizza_category
),
scored AS (
    SELECT pizza_name, pizza_category, revenue, qty,
           100 * revenue / SUM(revenue) OVER () AS pct_revenue,
           AVG(qty) OVER ()                     AS avg_qty
    FROM pizza_stats
)
SELECT pizza_name, pizza_category,
       ROUND(revenue, 2)     AS revenue,
       ROUND(pct_revenue, 2) AS pct_revenue,
       qty,
       ROUND(avg_qty, 0)     AS avg_qty_per_pizza
FROM scored
WHERE pct_revenue < 2 AND qty < avg_qty
ORDER BY revenue;

-- ------------------------------------------------------------
-- 5.5 Market basket — which pizzas are ordered together?
-- Problem: find the best pairs for combo deals
-- ------------------------------------------------------------
WITH order_pizzas AS (
    SELECT DISTINCT order_id, pizza_name
    FROM pizza_sales
)
SELECT a.pizza_name AS pizza_1,
       b.pizza_name AS pizza_2,
       COUNT(*)     AS orders_together
FROM order_pizzas a
JOIN order_pizzas b
  ON a.order_id = b.order_id
 AND a.pizza_name < b.pizza_name          -- each pair once, no self-pairs
GROUP BY a.pizza_name, b.pizza_name
ORDER BY orders_together DESC
LIMIT 10;

-- ------------------------------------------------------------
-- 5.6 Order-size segmentation
-- Problem: are revenues driven by single-pizza orders or large group orders?
-- ------------------------------------------------------------
WITH order_level AS (
    SELECT order_id,
           SUM(quantity)    AS pizzas,
           SUM(total_price) AS order_value
    FROM pizza_sales
    GROUP BY order_id
),
segmented AS (
    SELECT CASE WHEN pizzas = 1 THEN '1 pizza'
                WHEN pizzas = 2 THEN '2 pizzas'
                WHEN pizzas BETWEEN 3 AND 4 THEN '3-4 pizzas'
                ELSE '5+ pizzas (group/party)' END AS order_segment,
           CASE WHEN pizzas = 1 THEN 1 WHEN pizzas = 2 THEN 2
                WHEN pizzas BETWEEN 3 AND 4 THEN 3 ELSE 4 END AS sort_key,
           order_value
    FROM order_level
)
SELECT order_segment,
       COUNT(*)                                             AS orders,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)     AS pct_orders,
       ROUND(SUM(order_value), 2)                           AS revenue,
       ROUND(100 * SUM(order_value) / SUM(SUM(order_value)) OVER (), 2) AS pct_revenue,
       ROUND(AVG(order_value), 2)                           AS avg_order_value
FROM segmented
GROUP BY order_segment, sort_key
ORDER BY sort_key;

-- ------------------------------------------------------------
-- 5.7 Size mix within each category (conditional aggregation)
-- Problem: which sizes should each category's prep line stock most?
-- ------------------------------------------------------------
SELECT pizza_category,
       SUM(quantity) AS total_qty,
       ROUND(100 * SUM(CASE WHEN pizza_size = 'S' THEN quantity END) / SUM(quantity), 1) AS pct_S,
       ROUND(100 * SUM(CASE WHEN pizza_size = 'M' THEN quantity END) / SUM(quantity), 1) AS pct_M,
       ROUND(100 * SUM(CASE WHEN pizza_size = 'L' THEN quantity END) / SUM(quantity), 1) AS pct_L,
       ROUND(100 * SUM(CASE WHEN pizza_size IN ('XL','XXL') THEN quantity ELSE 0 END) / SUM(quantity), 1) AS pct_XL_XXL
FROM pizza_sales
GROUP BY pizza_category
ORDER BY total_qty DESC;

-- ------------------------------------------------------------
-- 5.8 Busiest day-and-hour slots
-- Problem: plan staff rosters for the true peak windows
-- ------------------------------------------------------------
SELECT DAYNAME(order_date)       AS order_day,
       HOUR(order_time)          AS order_hour,
       COUNT(DISTINCT order_id)  AS total_orders,
       ROUND(COUNT(DISTINCT order_id) / COUNT(DISTINCT order_date), 1) AS avg_orders_per_slot
FROM pizza_sales
GROUP BY DAYOFWEEK(order_date), DAYNAME(order_date), HOUR(order_time)
ORDER BY total_orders DESC
LIMIT 10;

-- ------------------------------------------------------------
-- 5.9 Unusually busy days vs 7-day moving average
-- Problem: spot demand spikes (events, holidays) for future planning
-- ------------------------------------------------------------
WITH daily AS (
    SELECT order_date, SUM(total_price) AS revenue
    FROM pizza_sales
    GROUP BY order_date
),
with_ma AS (
    SELECT order_date, revenue,
           AVG(revenue) OVER (ORDER BY order_date
                              ROWS BETWEEN 7 PRECEDING AND 1 PRECEDING) AS prev_7day_avg
    FROM daily
)
SELECT order_date, DAYNAME(order_date) AS order_day,
       ROUND(revenue, 2)                                    AS revenue,
       ROUND(prev_7day_avg, 2)                              AS prev_7day_avg,
       ROUND(100 * (revenue - prev_7day_avg) / prev_7day_avg, 1) AS pct_above_avg
FROM with_ma
WHERE prev_7day_avg IS NOT NULL
  AND revenue > 1.5 * prev_7day_avg
ORDER BY pct_above_avg DESC;

-- ------------------------------------------------------------
-- 5.10 Ingredient demand (recursive CTE string split)
-- Problem: forecast inventory — how many pizzas use each ingredient?
-- ------------------------------------------------------------
WITH RECURSIVE pizza_menu AS (
    SELECT pizza_name, pizza_ingredients, SUM(quantity) AS qty
    FROM pizza_sales
    GROUP BY pizza_name, pizza_ingredients
),
split AS (
    SELECT pizza_name, qty,
           TRIM(SUBSTRING_INDEX(pizza_ingredients, ',', 1)) AS ingredient,
           CASE WHEN LOCATE(',', pizza_ingredients) > 0
                THEN SUBSTRING(pizza_ingredients, LOCATE(',', pizza_ingredients) + 1)
                ELSE NULL END AS rest
    FROM pizza_menu
    UNION ALL
    SELECT pizza_name, qty,
           TRIM(SUBSTRING_INDEX(rest, ',', 1)),
           CASE WHEN LOCATE(',', rest) > 0
                THEN SUBSTRING(rest, LOCATE(',', rest) + 1)
                ELSE NULL END
    FROM split
    WHERE rest IS NOT NULL
)
SELECT ingredient,
       COUNT(DISTINCT pizza_name) AS used_in_pizzas,
       SUM(qty)                   AS pizzas_sold_using_it
FROM split
GROUP BY ingredient
ORDER BY pizzas_sold_using_it DESC
LIMIT 10;
