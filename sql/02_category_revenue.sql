-- Q2. Which product categories drive revenue, and how concentrated is it?
-- Technique: 4-table join, CTEs, RANK, share and cumulative share with window SUM.
WITH order_category AS (          -- one row per order per category
    SELECT o.order_id,
           COALESCE(t.product_category_name_english, p.product_category_name, 'unknown') AS category,
           SUM(CAST(i.price AS REAL)) AS revenue,
           MAX(o.is_late)             AS is_late
    FROM delivered_orders o
    JOIN order_items i     ON i.order_id = o.order_id
    JOIN products p        ON p.product_id = i.product_id
    LEFT JOIN categories t ON t.product_category_name = p.product_category_name
    GROUP BY o.order_id, category
),
by_category AS (
    SELECT c.category,
           COUNT(*)       AS orders,
           SUM(c.revenue) AS revenue,
           AVG(c.is_late) AS late_rate,
           AVG(r.score)   AS avg_review
    FROM order_category c
    LEFT JOIN order_review r ON r.order_id = c.order_id
    GROUP BY c.category
)
SELECT RANK() OVER (ORDER BY revenue DESC)                  AS revenue_rank,
       category,
       orders,
       ROUND(revenue, 2)                                    AS revenue,
       ROUND(100.0 * revenue / SUM(revenue) OVER (), 1)     AS revenue_share_pct,
       ROUND(100.0 * SUM(revenue) OVER (ORDER BY revenue DESC, category)
                   / SUM(revenue) OVER (), 1)               AS cumulative_share_pct,
       ROUND(100.0 * late_rate, 1)                          AS late_pct,
       ROUND(avg_review, 2)                                 AS avg_review
FROM by_category
ORDER BY revenue_rank;
