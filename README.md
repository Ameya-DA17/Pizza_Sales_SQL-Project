# 🍕 Pizza Sales Analysis — SQL (MySQL)

Analysis of **one year of sales (48,620 order lines, 21,350 orders)** from a pizza restaurant, using SQL to answer the questions an operations or business team would ask: *When are we busiest? Which products make the money? What should we cut, combine or promote?*

**Tools:** MySQL 8 · CTEs · window functions (`LAG`, `DENSE_RANK`, `ROW_NUMBER`, running totals, moving averages) · self-joins · recursive CTEs · conditional aggregation

---

## 🎯 Business problems solved

| # | Business question | SQL technique |
|---|---|---|
| 1 | What are revenue, orders and average order value? | Aggregations |
| 2 | Which days and hours are busiest — how should staff be rostered? | Date/time functions, day × hour grouping |
| 3 | Is revenue growing month to month? | `LAG()`, running totals with `SUM() OVER` |
| 4 | What are the best-sellers **within each category**? | `DENSE_RANK() OVER (PARTITION BY …)` |
| 5 | How many pizzas drive 80% of revenue? | Pareto analysis with cumulative window sums |
| 6 | Which pizzas should be removed or repriced? | Multi-step CTE + window averages |
| 7 | Which pizzas are bought together (combo deals)? | Self-join market-basket analysis |
| 8 | Do small or large orders drive revenue? | Order-level CTE + `CASE` segmentation |
| 9 | Which sizes should each category stock most? | Conditional aggregation (pivot) |
| 10 | Which days had unusual demand spikes? | 7-day moving average with `ROWS BETWEEN` |
| 11 | How much of each ingredient do we use (inventory)? | Recursive CTE to split ingredient lists |

---

## 📌 Headline KPIs

| Total revenue | Total orders | Pizzas sold | Avg order value | Pizzas per order |
|---|---|---|---|---|
| **$817,860** | **21,350** | **49,574** | **$38.31** | **2.32** |

---

## 💡 Key insights

**Demand patterns**
- **Two daily peaks:** lunch (12–1 PM, ~23% of orders) and dinner (5–7 PM, ~22%). The single busiest slots are **Thursday and Friday at 12–1 PM**.
- **Friday is the strongest day** ($136K revenue); **Sunday the weakest** ($99K).
- **7 days had demand spikes 50–98% above the previous week's average**, including US Thanksgiving week (26–27 Nov), 3–4 July and 31 Dec — useful for planning stock and staff a year ahead.
- Monthly revenue is stable ($64K–$73K); **July is the best month**, Sept–Oct the softest.

**Products**
- **Chicken pizzas lead revenue** — Thai, Barbecue and California Chicken are the top 3 overall.
- **Large size = 46% of revenue**; XL and XXL together are under 2%.
- **Revenue is not concentrated:** 22 of 32 pizzas (69% of the menu) are needed to reach 80% of revenue, so there's no small "hero" group — the whole menu matters.
- **7 pizzas earn < 2% of revenue each and sell below average** — led by **The Brie Carre** (1.4% of revenue, 490 sold) — candidates for removal or repricing.

**Customers & orders**
- **3–4 pizza orders are 30% of orders but 45% of revenue**, while single-pizza orders are 38% of orders but only 16% of revenue.
- **Most frequent pairs:** Hawaiian + Thai Chicken (270 orders), Barbecue Chicken + Pepperoni (269), Hawaiian + Pepperoni (259).
- **Garlic and tomatoes** go into 27K+ pizzas each — the two most critical inventory items.

---

## ✅ Recommendations

1. **Staff up for 12–1 PM and 5–7 PM**, especially Thursday–Friday lunch.
2. **Launch combo deals** around the top pairs (e.g. Hawaiian + Thai Chicken) to move single-pizza orders into 2+ pizza orders, where revenue per order is 2–3.5× higher.
3. **Review the 7 low performers** — remove, reprice or reposition The Brie Carre first.
4. **Run a Sunday promotion** to lift the weakest day.
5. **Pre-plan stock and staff** for Thanksgiving week, 4 July and New Year's Eve.

---

## 🔍 Sample queries

<details>
<summary><b>Month-over-month growth with running total</b> — <code>LAG()</code>, window sums</summary>

```sql
WITH monthly AS (
    SELECT MONTH(order_date) AS month_no, MONTHNAME(order_date) AS month_name,
           SUM(total_price) AS revenue
    FROM pizza_sales
    GROUP BY MONTH(order_date), MONTHNAME(order_date)
)
SELECT month_name,
       ROUND(revenue, 2) AS revenue,
       ROUND(100 * (revenue - LAG(revenue) OVER (ORDER BY month_no))
             / LAG(revenue) OVER (ORDER BY month_no), 2)       AS mom_growth_pct,
       ROUND(SUM(revenue) OVER (ORDER BY month_no), 2)         AS running_revenue
FROM monthly
ORDER BY month_no;
```
</details>

<details>
<summary><b>Market basket — pizzas ordered together</b> — self-join</summary>

```sql
WITH order_pizzas AS (
    SELECT DISTINCT order_id, pizza_name FROM pizza_sales
)
SELECT a.pizza_name AS pizza_1, b.pizza_name AS pizza_2, COUNT(*) AS orders_together
FROM order_pizzas a
JOIN order_pizzas b
  ON a.order_id = b.order_id
 AND a.pizza_name < b.pizza_name
GROUP BY a.pizza_name, b.pizza_name
ORDER BY orders_together DESC
LIMIT 10;
```

| pizza_1 | pizza_2 | orders_together |
|---|---|---|
| The Hawaiian Pizza | The Thai Chicken Pizza | 270 |
| The Barbecue Chicken Pizza | The Pepperoni Pizza | 269 |
| The Hawaiian Pizza | The Pepperoni Pizza | 259 |
</details>

<details>
<summary><b>Demand spikes vs 7-day moving average</b> — <code>ROWS BETWEEN</code></summary>

```sql
WITH daily AS (
    SELECT order_date, SUM(total_price) AS revenue
    FROM pizza_sales GROUP BY order_date
),
with_ma AS (
    SELECT order_date, revenue,
           AVG(revenue) OVER (ORDER BY order_date
                              ROWS BETWEEN 7 PRECEDING AND 1 PRECEDING) AS prev_7day_avg
    FROM daily
)
SELECT order_date, ROUND(revenue, 2) AS revenue, ROUND(prev_7day_avg, 2) AS prev_7day_avg,
       ROUND(100 * (revenue - prev_7day_avg) / prev_7day_avg, 1) AS pct_above_avg
FROM with_ma
WHERE revenue > 1.5 * prev_7day_avg
ORDER BY pct_above_avg DESC;
```

| order_date | revenue | prev_7day_avg | pct_above_avg |
|---|---|---|---|
| 2015-10-15 | 4320.20 | 2182.79 | 97.9 |
| 2015-11-26 | 4405.95 | 2227.73 | 97.8 |
| 2015-11-27 | 4422.45 | 2472.16 | 78.9 |
</details>

All queries are in the [`sql/`](sql) folder.

---

## 📁 Project structure

```
├── data/
│   └── pizza_sales.csv            # raw data (48,620 rows)
├── sql/
│   ├── 01_schema_and_load.sql     # table design, CSV load, data-quality checks
│   ├── 02_kpis.sql                # headline KPIs
│   ├── 03_sales_trends.sql        # day, hour and month trends
│   ├── 04_product_performance.sql # category, size, top/bottom pizzas
│   └── 05_advanced_analysis.sql   # 10 advanced business problems
└── README.md
```

## ▶️ How to run

1. Install MySQL 8 and enable local file loading (`SET GLOBAL local_infile = 1;`).
2. From the project folder, run the scripts in order:
   ```bash
   mysql -u root -p --local-infile=1 < sql/01_schema_and_load.sql
   mysql -u root -p < sql/05_advanced_analysis.sql
   ```

**Dataset:** Pizza Place Sales (Maven Analytics) — 1 year of orders for a fictional pizza restaurant, Jan–Dec 2015.

---

👤 **Ameya Vaidya** — Data Analyst · [LinkedIn](https://www.linkedin.com/in/vaidya-ameya) · [GitHub](https://github.com/Ameya-DA17)
