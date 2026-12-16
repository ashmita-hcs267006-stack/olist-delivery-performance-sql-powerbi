# Methodology

**Scope.** Orders with status `delivered` and a customer delivery date, purchased 2017-01-01 to 2018-08-31
(the complete months). Result: 96,203 orders (`06_data_quality_checks.sql`).

**Late.** `date(order_delivered_customer_date) > date(order_estimated_delivery_date)`, i.e. comparison by calendar day.
`days_vs_promise` is the integer day difference (negative = early).

**Revenue.** Sum of item `price` per order, no freight. Joining through the one-row-per-order `order_value`
view avoids double-counting multi-item orders.

**Reviews.** Some orders have several reviews; the latest by `review_answer_timestamp` is kept.

**Delivery bands (Q3, export).** 7+ days early; 0-6 days early; 1-3 days late; 4-7 days late; 8+ days late.
"Bad review" = score 1 or 2.

**Seller vs carrier (Q5).** The seller "missed the deadline" when `order_delivered_carrier_date` is after the latest
`shipping_limit_date` of the order's items. Handover time = purchase to carrier; transit time = carrier to customer.

**Categories (Q2).** Item category via `product_category_name_translation` (English); unmatched stay in `unknown`.
An order spanning several categories counts once per category.

**Engine.** SQLite (window functions need 3.25+). Dates are stored as text and compared with `date()` / `julianday()`.
Porting to PostgreSQL or SQL Server needs replacing `julianday`, `substr`, and the boolean-as-integer comparisons.

**Validation.** `tools/verify_sql.py` re-runs every script and compares against `data/results/`.

## Limitations
See the *Limitations* section of the main README (correlation vs causation, review timing, dataset version, revenue definition).
