-- Q4. Where are late deliveries concentrated?
-- Technique: 3-table join, CTE, RANK, window totals.
WITH by_state AS (
    SELECT c.customer_state AS state,
           COUNT(*)         AS orders,
           SUM(o.is_late)   AS late_orders,
           SUM(v.revenue)   AS revenue
    FROM delivered_orders o
    JOIN customers c   ON c.customer_id = o.customer_id
    JOIN order_value v ON v.order_id = o.order_id
    GROUP BY c.customer_state
)
SELECT state,
       orders,
       late_orders,
       ROUND(100.0 * late_orders / orders, 1)                              AS late_pct,
       ROUND(100.0 * SUM(late_orders) OVER () / SUM(orders) OVER (), 1)    AS national_late_pct,
       RANK() OVER (ORDER BY 1.0 * late_orders / orders DESC)              AS late_rate_rank,
       ROUND(100.0 * late_orders / SUM(late_orders) OVER (), 1)            AS share_of_late_pct,
       ROUND(revenue, 2)                                                   AS revenue
FROM by_state
ORDER BY late_orders DESC;
