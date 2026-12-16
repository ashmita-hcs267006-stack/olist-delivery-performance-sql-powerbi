# Olist Delivery Performance: SQL + Power BI

Is late delivery costing a Brazilian marketplace its customers' goodwill? An end-to-end analysis of
**96,203 delivered orders** (Jan 2017 to Aug 2018) from the public Olist e-commerce dataset,
built with **SQL (SQLite, window functions and CTEs)** and a two-page **Power BI report**.

![Monthly revenue and late rate](images/01_monthly_revenue_and_late_rate.png)

> **Tools:** SQL (SQLite dialect) · Power BI (`.pbix` and text-based `.pbip` project) · PowerShell · Python (verification and charts)
> **Dataset:** [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) (Kaggle, CC BY-NC-SA 4.0). Raw data is **not** in this repo; see [data/README.md](data/README.md).

## Business problem

Olist is a marketplace connecting small sellers to customers across Brazil. A parcel is **late** when it
arrives on a later calendar day than the delivery date promised at checkout. The project asks five questions:

| # | Question | SQL | Techniques |
|---|----------|-----|------------|
| 1 | Is the business still growing? | [01_monthly_growth.sql](sql/01_monthly_growth.sql) | join, CTE, `LAG`, running `SUM`, moving `AVG` |
| 2 | Which categories drive revenue? | [02_category_revenue.sql](sql/02_category_revenue.sql) | 4-table join, CTEs, `RANK`, cumulative share |
| 3 | How much does lateness hurt reviews? | [03_delay_vs_review_scores.sql](sql/03_delay_vs_review_scores.sql) | join, `CASE` bands, window shares |
| 4 | Where is lateness concentrated? | [04_late_delivery_by_state.sql](sql/04_late_delivery_by_state.sql) | 3-table join, `RANK`, window totals |
| 5 | Seller or carrier: who causes the delay? | [05_seller_vs_carrier_root_cause.sql](sql/05_seller_vs_carrier_root_cause.sql) | CTEs, `CASE`, partitioned `SUM` |

Shared cleaning rules (delivered orders only, complete months only, one review per order) are in
[00_create_views.sql](sql/00_create_views.sql); data-quality checks are in
[06_data_quality_checks.sql](sql/06_data_quality_checks.sql).

## Key findings

Every figure below is read from the query outputs in [data/results/](data/results/).

- **Late orders are 6.8% of deliveries but 32.5% of 1-2 star reviews.** Average review score is 4.30 when an
  order arrives 7+ days early, 3.28 when 1-3 days late and 1.69 when 8+ days late (Q3).
- **Growth has plateaued.** Jan-Aug 2018 revenue (item price) was 141% above Jan-Aug 2017, but monthly revenue
  has stayed between about R$0.83M and R$0.98M since January 2018 (Q1). Late rates peaked in Nov 2017 (12.4%),
  Feb 2018 (14.1%) and Mar 2018 (19.0%).
- **Category is not the delay problem.** Seven of 74 categories give about half of revenue (49.9%), and the top 10 are
  all 5.4-7.5% late (Q2).
- **Rio de Janeiro is the big hotspot.** RJ is 12.1% late and holds 22.9% of all late orders; Sao Paulo has more late
  orders (1,817) only because of volume, its rate is 4.5%. Alagoas (21.5%), Maranhao (17.5%) and Sergipe (15.4%) have the highest
  rates on much smaller volumes (Q4).
- **Mostly a carrier/transit problem, not a seller one.** 72.3% of late orders were handed to the carrier on
  time; they then spent 31.6 days in transit on average, against 8.0 days for on-time orders (Q5).
  Orders where the seller missed the shipping deadline are late 21.1% of the time versus 5.4% when it was met.

<p>
<img src="images/02_review_score_by_delivery_band.png" width="48%" alt="Review score by delivery band">
<img src="images/03_late_rate_by_state.png" width="48%" alt="Late rate by state">
</p>

### Recommendation (from the analysis)

Fix delivery reliability before spending more on growth: review carriers on Rio de Janeiro and Northeast
routes, warn customers before the promised date passes, and enforce the seller shipping deadline. Cutting the late
rate from 6.8% to 4% would mean roughly 2,700 fewer late orders over this period
(96,203 x 2.8 percentage points). Longer promised dates could reduce checkout sales, which this data cannot measure.

![Seller vs carrier](images/04_seller_vs_carrier_days.png)

## Power BI report

[`power_bi/OlistDelivery.pbix`](power_bi/OlistDelivery.pbix) has two pages, *Sales overview* (KPI cards,
revenue and late rate by month, top categories, state slicer) and *Delivery and reviews* (late rate and volume by state,
bad-review rate by delivery band, seller-vs-carrier root cause, recommendation). The data is embedded; open it in
Power BI Desktop. The same report as text files is in [`power_bi/pbip/`](power_bi/pbip/). See
[power_bi/README.md](power_bi/README.md). The README images are matplotlib charts of the SQL output, not
Power BI screenshots (none were exported).

## Repository structure

```
sql/            numbered SQL scripts (views, five questions, data checks, BI export)
data/results/   query outputs as CSV (small); data/README.md = how to get the raw data
power_bi/       OlistDelivery.pbix and the text-based pbip project
scripts/        run_analysis.ps1: builds SQLite DB from the raw CSVs and writes all results (Windows)
tools/          verify_sql.py (cross-platform re-run + compare), make_figures.py (README charts)
docs/           data dictionary, schema diagram, methodology, limitations
images/         charts used in this README
```

## How to reproduce

1. Download the dataset from [Kaggle](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) into `data/raw/`
   (eight CSV files, see [data/README.md](data/README.md)).
2. **Windows (no install):** `powershell -ExecutionPolicy Bypass -File scripts\run_analysis.ps1`. Uses the SQLite engine
   built into Windows, loads `data/raw/` into `data/olist.db` and writes `data/results/*.csv`.
3. **Any OS with Python 3.9+:** `python tools/verify_sql.py data/raw` re-runs every SQL script in an in-memory SQLite
   database and compares each result with the committed CSV.
4. Optional: `python tools/make_figures.py` (needs matplotlib) redraws the charts.

## Verification status

- All six result queries (Q1-Q5 and the data checks) were re-run with Python's `sqlite3` against the raw CSVs and
  **matched the committed CSVs exactly**; the export script produced 96,203 rows.
- The Power BI file was opened and checked by the author in Power BI Desktop, per the original project notes.
  It was **not** re-opened as part of this packaging, and the `.pbip` copy had its CSV file names
  updated to the new numbered names without re-opening it in Power BI.
- `scripts/run_analysis.ps1` was not re-run during packaging.

## Limitations

- **Correlation, not proof:** late orders may differ from others in distance, product or season.
- **Review timing:** 74.8% of late orders were reviewed *before* arrival, and 75.5% of those scored 1-2 versus 25.5% for
  late orders reviewed afterwards ([06_data_quality_checks.sql](sql/06_data_quality_checks.sql)). So the review gap also
  reflects how late the parcel already was when the customer reviewed.
- **Dataset version:** the project used 100,000 review rows from an unofficial GitHub copy; the current Kaggle release has about
  99,200, so review figures (Q2, Q3) may shift slightly with the Kaggle file.
- Revenue is item price only, without freight. Scope is delivered orders only.

More detail: [docs/methodology.md](docs/methodology.md), [docs/schema.md](docs/schema.md),
[docs/data_dictionary.md](docs/data_dictionary.md).

## Licence

Code, SQL and documentation: [MIT](LICENSE). The Olist dataset (and the order-level data embedded in the
`.pbix`) is a separate work under **CC BY-NC-SA 4.0** (non-commercial, share-alike, attribution to Olist). Cite via [CITATION.cff](CITATION.cff).

## Author

GitHub: [ashmita-hcs267006-stack](https://github.com/ashmita-hcs267006-stack)
