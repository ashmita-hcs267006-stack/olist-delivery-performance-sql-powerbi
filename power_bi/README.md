# Power BI report

`OlistDelivery.pbix` is the finished report (data embedded). Open it in Power BI Desktop.
Pages: *Sales overview* (KPI cards, revenue and late rate by month, top categories, state slicer; the state filter does not change the category chart) and
*Delivery and reviews* (late rate and volume by state, bad-review rate by delivery band, seller-vs-carrier root cause, recommendation).

Model: one fact table `orders` (one row per delivered order, produced by `sql/07_export_fact_orders.sql`) plus `categories`
(from `02_category_revenue`) and `root_cause` (from `05_seller_vs_carrier_root_cause`), with measures
*Order count*, *Total revenue*, *Late rate*, *Average review* and *Bad review rate*.

The `.pbix` contains order-level data derived from the Olist dataset (CC BY-NC-SA 4.0: non-commercial, attribution, share-alike).
The report was built against files in a local `data/results` folder; refreshing it requires re-pointing the `DataFolder` parameter
(Transform data > Edit parameters) at your own `data/results`, and the CSV names it expects are the pre-rename ones (`z_export_fact_orders.csv`, `q2_categories.csv`, `q5_root_cause.csv`).
