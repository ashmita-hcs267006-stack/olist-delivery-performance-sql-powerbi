-- One row per delivered order: the fact table behind the Power BI report.
SELECT o.order_id,
       o.order_month || '-01'                 AS month,
       c.customer_state                       AS state,
       ROUND(v.revenue, 2)                    AS revenue,
       o.is_late,
       CASE WHEN o.days_vs_promise <= -7 THEN '7+ days early'
            WHEN o.days_vs_promise <= 0  THEN '0-6 days early'
            WHEN o.days_vs_promise <= 3  THEN '1-3 days late'
            WHEN o.days_vs_promise <= 7  THEN '4-7 days late'
            ELSE '8+ days late' END           AS delivery_band,
       CASE WHEN o.days_vs_promise <= -7 THEN 1
            WHEN o.days_vs_promise <= 0  THEN 2
            WHEN o.days_vs_promise <= 3  THEN 3
            WHEN o.days_vs_promise <= 7  THEN 4
            ELSE 5 END                        AS band_order,
       r.score                                AS review_score
FROM delivered_orders o
JOIN customers c         ON c.customer_id = o.customer_id
JOIN order_value v       ON v.order_id = o.order_id
LEFT JOIN order_review r ON r.order_id = o.order_id;
