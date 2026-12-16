-- Data quality and robustness checks behind the caveats in the README.
WITH late_reviews AS (
    SELECT o.order_id,
           date(MIN(r.review_creation_date)) < date(o.order_delivered_customer_date) AS asked_before_arrival,
           v.score
    FROM delivered_orders o
    JOIN order_review v ON v.order_id = o.order_id
    JOIN reviews r      ON r.order_id = o.order_id
    WHERE o.is_late = 1
    GROUP BY o.order_id
)
SELECT 'review rows' AS check_name, COUNT(*) AS value FROM reviews
UNION ALL SELECT 'distinct orders reviewed', COUNT(DISTINCT order_id) FROM reviews
UNION ALL SELECT 'reviews with no matching order',
    COUNT(*) FROM reviews WHERE order_id NOT IN (SELECT order_id FROM orders)
UNION ALL SELECT 'delivered in-scope orders', COUNT(*) FROM delivered_orders
UNION ALL SELECT 'in-scope orders without a review',
    COUNT(*) FROM delivered_orders WHERE order_id NOT IN (SELECT order_id FROM order_review)
UNION ALL SELECT 'late orders: % reviewed before arrival',
    ROUND(100.0 * AVG(asked_before_arrival), 1) FROM late_reviews
UNION ALL SELECT 'late, reviewed after arrival: % scoring 1-2',
    ROUND(100.0 * AVG(score <= 2), 1) FROM late_reviews WHERE asked_before_arrival = 0
UNION ALL SELECT 'late, reviewed before arrival: % scoring 1-2',
    ROUND(100.0 * AVG(score <= 2), 1) FROM late_reviews WHERE asked_before_arrival = 1
UNION ALL SELECT 'RJ late orders: % where seller met deadline',
    ROUND(100.0 * AVG(o.order_delivered_carrier_date <= l.ship_by), 1)
    FROM delivered_orders o
    JOIN customers c ON c.customer_id = o.customer_id
    JOIN (SELECT order_id, MAX(shipping_limit_date) AS ship_by
          FROM order_items GROUP BY order_id) l ON l.order_id = o.order_id
    WHERE o.is_late = 1 AND c.customer_state = 'RJ' AND o.order_delivered_carrier_date IS NOT NULL;
