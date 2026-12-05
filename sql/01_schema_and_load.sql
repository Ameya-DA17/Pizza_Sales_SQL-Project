-- ============================================================
-- 01. Schema & data load (MySQL 8)
-- Dataset: 1 year of pizza sales (Jan–Dec 2015), 48,620 order lines
-- ============================================================

CREATE DATABASE IF NOT EXISTS pizza_sales_db;
USE pizza_sales_db;

DROP TABLE IF EXISTS pizza_sales;
CREATE TABLE pizza_sales (
    pizza_id          INT PRIMARY KEY,          -- order line id
    order_id          INT           NOT NULL,
    pizza_name_id     VARCHAR(50)   NOT NULL,
    quantity          INT           NOT NULL,
    order_date        DATE          NOT NULL,
    order_time        TIME          NOT NULL,
    unit_price        DECIMAL(8,2)  NOT NULL,
    total_price       DECIMAL(8,2)  NOT NULL,
    pizza_size        VARCHAR(5)    NOT NULL,
    pizza_category    VARCHAR(20)   NOT NULL,
    pizza_ingredients VARCHAR(250)  NOT NULL,
    pizza_name        VARCHAR(100)  NOT NULL
);

-- Load the CSV; dates arrive as text (dd-mm-yyyy or d/m/yyyy), so convert on load
LOAD DATA LOCAL INFILE 'data/pizza_sales.csv'
INTO TABLE pizza_sales
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(pizza_id, order_id, pizza_name_id, quantity, @order_date, order_time,
 unit_price, total_price, pizza_size, pizza_category, pizza_ingredients, @pizza_name)
SET order_date = COALESCE(STR_TO_DATE(@order_date, '%d-%m-%Y'),
                          STR_TO_DATE(@order_date, '%d/%m/%Y')),
    pizza_name = TRIM(TRAILING '\r' FROM @pizza_name);   -- safe for Windows line endings

-- Indexes for the date/time and product analysis below
CREATE INDEX idx_order      ON pizza_sales (order_id);
CREATE INDEX idx_order_date ON pizza_sales (order_date);
CREATE INDEX idx_pizza_name ON pizza_sales (pizza_name);

-- ---------- Data quality checks ----------
-- Row count and date range
SELECT COUNT(*) AS total_rows, MIN(order_date) AS first_day, MAX(order_date) AS last_day
FROM pizza_sales;

-- Missing / invalid values
SELECT
    SUM(order_date IS NULL)                   AS null_dates,
    SUM(quantity <= 0)                        AS bad_quantity,
    SUM(total_price <> unit_price * quantity) AS price_mismatch
FROM pizza_sales;

-- Duplicate order lines
SELECT pizza_id, COUNT(*) FROM pizza_sales GROUP BY pizza_id HAVING COUNT(*) > 1;
