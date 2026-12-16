-- Shared cleaning rules, used by every question.
-- Scope: delivered orders bought Jan 2017 to Aug 2018 (the complete months).
-- Late = delivered on a later calendar day than the date promised to the customer.

CREATE INDEX IF NOT EXISTS ix_items_order  ON order_items (order_id);
CREATE INDEX IF NOT EXISTS ix_orders_id    ON orders (order_id);
CREATE INDEX IF NOT EXISTS ix_cust_id      ON customers (customer_id);
CREATE INDEX IF NOT EXISTS ix_prod_id      ON products (product_id);

DROP VIEW IF EXISTS delivered_orders;
CREATE VIEW delivered_orders AS
SELECT order_id,
       customer_id,
       substr(order_purchase_timestamp, 1, 7) AS order_month,
       order_purchase_timestamp,
       order_delivered_carrier_date,
       order_delivered_customer_date,
       date(order_delivered_customer_date) > date(order_estimated_delivery_date) AS is_late,
       CAST(julianday(date(order_delivered_customer_date))
            - julianday(date(order_estimated_delivery_date)) AS INTEGER)          AS days_vs_promise
FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL
  AND order_purchase_timestamp >= '2017-01-01'
  AND order_purchase_timestamp <  '2018-09-01';

-- One row per order, so joining to it never duplicates revenue.
DROP VIEW IF EXISTS order_value;
CREATE VIEW order_value AS
SELECT order_id, SUM(CAST(price AS REAL)) AS revenue
FROM order_items
GROUP BY order_id;

-- Some orders have more than one review: keep the most recent.
DROP TABLE IF EXISTS order_review;
CREATE TABLE order_review AS
WITH ranked AS (
    SELECT order_id,
           CAST(review_score AS INTEGER) AS score,
           ROW_NUMBER() OVER (PARTITION BY order_id
                              ORDER BY review_answer_timestamp DESC, review_id) AS rn
    FROM reviews
)
SELECT order_id, score FROM ranked WHERE rn = 1;
CREATE INDEX ix_review_order ON order_review (order_id);
