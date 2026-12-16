-- Q5. Who causes the delay: the seller (slow handover) or the carrier (slow transit)?
-- A seller "missed the deadline" when the parcel reached the carrier after the shipping limit.
-- Technique: join, CTEs, CASE, window SUM.
WITH limits AS (                   -- multi-item orders: use the latest shipping deadline
    SELECT order_id, MAX(shipping_limit_date) AS ship_by
    FROM order_items
    GROUP BY order_id
),
classified AS (
    SELECT o.is_late,
           o.order_delivered_carrier_date > l.ship_by AS seller_missed,
           julianday(o.order_delivered_carrier_date)  - julianday(o.order_purchase_timestamp)     AS handover_days,
           julianday(o.order_delivered_customer_date) - julianday(o.order_delivered_carrier_date) AS transit_days
    FROM delivered_orders o
    JOIN limits l ON l.order_id = o.order_id
    WHERE o.order_delivered_carrier_date IS NOT NULL
),
grouped AS (
    SELECT is_late,
           seller_missed,
           COUNT(*)           AS orders,
           AVG(handover_days) AS handover_days,
           AVG(transit_days)  AS transit_days
    FROM classified
    GROUP BY is_late, seller_missed
)
SELECT CASE is_late WHEN 1 THEN 'Late' ELSE 'On time' END                  AS delivery,
       CASE seller_missed WHEN 1 THEN 'Seller missed deadline'
                          ELSE 'Seller met deadline' END                   AS seller_handover,
       orders,
       ROUND(100.0 * orders / SUM(orders) OVER (PARTITION BY is_late), 1)  AS pct_within_delivery,
       ROUND(100.0 * orders / SUM(orders) OVER (PARTITION BY seller_missed), 1) AS pct_within_handover,
       ROUND(handover_days, 1)                                             AS avg_handover_days,
       ROUND(transit_days, 1)                                              AS avg_transit_days
FROM grouped
ORDER BY is_late DESC, seller_missed DESC;
