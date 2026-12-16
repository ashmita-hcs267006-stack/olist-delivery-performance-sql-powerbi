-- Q3. How much does a late delivery hurt customer reviews?
-- Technique: join, CTE with CASE bands, window SUM for shares of the total.
WITH banded AS (
    SELECT CASE WHEN o.days_vs_promise <= -7 THEN 1
                WHEN o.days_vs_promise <= 0  THEN 2
                WHEN o.days_vs_promise <= 3  THEN 3
                WHEN o.days_vs_promise <= 7  THEN 4
                ELSE 5 END AS band_order,
           r.score
    FROM delivered_orders o
    JOIN order_review r ON r.order_id = o.order_id
),
by_band AS (
    SELECT band_order,
           COUNT(*)        AS orders,
           AVG(score)      AS avg_review,
           SUM(score <= 2) AS bad_reviews
    FROM banded
    GROUP BY band_order
)
SELECT band_order,
       CASE band_order WHEN 1 THEN '7+ days early'
                       WHEN 2 THEN '0-6 days early'
                       WHEN 3 THEN '1-3 days late'
                       WHEN 4 THEN '4-7 days late'
                       ELSE        '8+ days late' END             AS delivery_band,
       orders,
       ROUND(avg_review, 2)                                       AS avg_review,
       ROUND(100.0 * bad_reviews / orders, 1)                     AS bad_review_pct,
       ROUND(100.0 * orders / SUM(orders) OVER (), 1)             AS share_of_orders_pct,
       ROUND(100.0 * bad_reviews / SUM(bad_reviews) OVER (), 1)   AS share_of_bad_reviews_pct
FROM by_band
ORDER BY band_order;
