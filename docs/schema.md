# Schema

Source tables (Olist public dataset) and the objects the SQL creates on top of them.

```mermaid
erDiagram
    customers ||--o{ orders : places
    orders ||--|{ order_items : contains
    orders ||--o{ payments : "paid by"
    orders ||--o{ reviews : "reviewed in"
    products ||--o{ order_items : "sold as"
    sellers ||--o{ order_items : ships
    categories ||--o{ products : translates
    orders ||--|| delivered_orders : "view: filtered + is_late"
    order_items ||--|| order_value : "view: revenue per order"
    reviews ||--|| order_review : "table: latest review per order"
```

Derived objects (created by `sql/00_create_views.sql`):

| Object | Grain | Purpose |
|--------|-------|---------|
| `delivered_orders` (view) | 1 row per delivered order, Jan 2017 to Aug 2018 | adds `order_month`, `is_late`, `days_vs_promise` |
| `order_value` (view) | 1 row per order | sum of item `price` (freight excluded) |
| `order_review` (table) | 1 row per order | most recent review score |

`sql/07_export_fact_orders.sql` joins these into the one-row-per-order fact table used by Power BI.
