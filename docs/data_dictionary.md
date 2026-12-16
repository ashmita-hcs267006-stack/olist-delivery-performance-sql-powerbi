# Data dictionary

## Raw Olist tables (Kaggle, CC BY-NC-SA 4.0)
Columns as they appear in the CSV headers (including the original `lenght` spelling).

| Table (loaded as) | Columns |
|-------------------|---------|
| `orders` | order_id, customer_id, order_status, order_purchase_timestamp, order_approved_at, order_delivered_carrier_date, order_delivered_customer_date, order_estimated_delivery_date |
| `order_items` | order_id, order_item_id, product_id, seller_id, shipping_limit_date, price, freight_value |
| `payments` | order_id, payment_sequential, payment_type, payment_installments, payment_value |
| `reviews` | review_id, order_id, review_score, review_comment_title, review_comment_message, review_creation_date, review_answer_timestamp |
| `customers` | customer_id, customer_unique_id, customer_zip_code_prefix, customer_city, customer_state |
| `products` | product_id, product_category_name, product_name_lenght, product_description_lenght, product_photos_qty, product_weight_g, product_length_cm, product_height_cm, product_width_cm |
| `sellers` | seller_id, seller_zip_code_prefix, seller_city, seller_state |
| `categories` | product_category_name, product_category_name_english |

## Derived fields
| Field | Definition |
|-------|------------|
| `order_month` | `YYYY-MM` of purchase timestamp |
| `is_late` | 1 if delivered on a later calendar day than promised, else 0 |
| `days_vs_promise` | delivered date minus promised date, in days (negative = early) |
| `revenue` | sum of item price per order (BRL, excl. freight) |
| `score` / `review_score` | review score 1-5 (latest review per order) |
| `delivery_band`, `band_order` | 5 bands from `days_vs_promise`, with sort order 1-5 |

## Result files (`data/results/`)
| File | Columns |
|------|---------|
| `01_monthly_growth.csv` | order_month, orders, revenue, mom_growth_pct, revenue_3m_avg, running_revenue, late_pct |
| `02_category_revenue.csv` | revenue_rank, category, orders, revenue, revenue_share_pct, cumulative_share_pct, late_pct, avg_review |
| `03_delay_vs_review_scores.csv` | band_order, delivery_band, orders, avg_review, bad_review_pct, share_of_orders_pct, share_of_bad_reviews_pct |
| `04_late_delivery_by_state.csv` | state, orders, late_orders, late_pct, national_late_pct, late_rate_rank, share_of_late_pct, revenue |
| `05_seller_vs_carrier_root_cause.csv` | delivery, seller_handover, orders, pct_within_delivery, pct_within_handover, avg_handover_days, avg_transit_days |
| `06_data_quality_checks.csv` | check_name, value |
| `07_export_fact_orders.csv` (git-ignored) | order_id, month, state, revenue, is_late, delivery_band, band_order, review_score |
