-- Q1. Is the business still growing?
-- Technique: join, CTE, LAG, running SUM, moving AVG.
WITH monthly AS (
    SELECT o.order_month,
           COUNT(*)       AS orders,
           SUM(v.revenue) AS revenue,
           AVG(o.is_late) AS late_rate
    FROM delivered_orders o
    JOIN order_value v ON v.order_id = o.order_id
    GROUP BY o.order_month
)
SELECT order_month,
       orders,
       ROUND(revenue, 2) AS revenue,
       ROUND(100.0 * (revenue / LAG(revenue) OVER (ORDER BY order_month) - 1), 1) AS mom_growth_pct,
       ROUND(AVG(revenue) OVER (ORDER BY order_month ROWS 2 PRECEDING), 2)        AS revenue_3m_avg,
       ROUND(SUM(revenue) OVER (ORDER BY order_month), 2)                         AS running_revenue,
       ROUND(100.0 * late_rate, 1)                                                AS late_pct
FROM monthly
ORDER BY order_month;
