-- ============================================================
-- 02. Headline KPIs
-- Business question: how big is the business and what does a typical order look like?
-- ============================================================
USE pizza_sales_db;

SELECT
    ROUND(SUM(total_price), 2)                                   AS total_revenue,
    COUNT(DISTINCT order_id)                                     AS total_orders,
    SUM(quantity)                                                AS total_pizzas_sold,
    ROUND(SUM(total_price) / COUNT(DISTINCT order_id), 2)        AS avg_order_value,
    ROUND(SUM(quantity) / COUNT(DISTINCT order_id), 2)           AS avg_pizzas_per_order,
    ROUND(SUM(total_price) / COUNT(DISTINCT order_date), 2)      AS avg_daily_revenue
FROM pizza_sales;
