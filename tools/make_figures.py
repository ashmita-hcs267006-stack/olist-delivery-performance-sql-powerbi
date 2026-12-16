"""Draw the README figures from the committed query results in data/results.

Usage (needs matplotlib):  python tools/make_figures.py
Writes PNGs to images/. These are matplotlib charts of the SQL output, not Power BI screenshots.
"""
import csv
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "images"
OUT.mkdir(exist_ok=True)
BLUE, RED, GREY = "#2a6f97", "#c0392b", "#8d99a6"
plt.rcParams.update({"font.size": 10, "axes.spines.top": False, "axes.spines.right": False})


def rows(name):
    with open(ROOT / "data" / "results" / f"{name}.csv", newline="", encoding="utf-8") as f:
        return list(csv.DictReader(f))


def save(fig, name):
    fig.tight_layout()
    fig.savefig(OUT / name, dpi=130)
    plt.close(fig)


# 1. monthly revenue and late rate
m = rows("01_monthly_growth")
x = [r["order_month"] for r in m]
fig, ax = plt.subplots(figsize=(9, 4))
ax.bar(x, [float(r["revenue"]) / 1e6 for r in m], color=BLUE)
ax.set_ylabel("Revenue (R$ million, item price)")
ax.set_xticks(range(0, len(x), 2))
ax.set_xticklabels(x[::2], rotation=45, ha="right")
ax2 = ax.twinx()
ax2.spines["right"].set_visible(True)
ax2.plot(x, [float(r["late_pct"]) for r in m], color=RED, marker="o", ms=3)
ax2.set_ylabel("Late deliveries (%)", color=RED)
ax.set_title("Monthly revenue (bars) and late-delivery rate (line), by purchase month")
save(fig, "01_monthly_revenue_and_late_rate.png")

# 2. review score by delivery band
b = rows("03_delay_vs_review_scores")
fig, ax = plt.subplots(figsize=(7, 4))
cols = [BLUE, BLUE, RED, RED, RED]
bars = ax.bar([r["delivery_band"] for r in b], [float(r["avg_review"]) for r in b], color=cols)
ax.bar_label(bars, fmt="%.2f")
ax.set_ylim(0, 5)
ax.set_ylabel("Average review score (1-5)")
ax.set_title("Review score by delivery vs promised date")
plt.setp(ax.get_xticklabels(), rotation=20, ha="right")
save(fig, "02_review_score_by_delivery_band.png")

# 3. late rate by state (states with >= 1,000 orders)
s = [r for r in rows("04_late_delivery_by_state") if int(r["orders"]) >= 1000]
s.sort(key=lambda r: float(r["late_pct"]))
nat = float(s[0]["national_late_pct"])
fig, ax = plt.subplots(figsize=(7, 5))
ax.barh([r["state"] for r in s], [float(r["late_pct"]) for r in s],
        color=[RED if float(r["late_pct"]) > nat else GREY for r in s])
ax.axvline(nat, color="black", ls="--", lw=1)
ax.text(nat + 0.2, 0.2, f"national {nat}%", fontsize=9)
ax.set_xlabel("Late deliveries (% of delivered orders)")
ax.set_title("Late rate by customer state (states with 1,000+ orders)")
save(fig, "03_late_rate_by_state.png")

# 4. seller vs carrier
q = rows("05_seller_vs_carrier_root_cause")
fig, ax = plt.subplots(figsize=(7, 4))
labels = [f"{r['delivery']}\n{r['seller_handover'].replace('Seller ', 'seller ')}" for r in q]
w = 0.38
xs = range(len(q))
ax.bar([i - w / 2 for i in xs], [float(r["avg_handover_days"]) for r in q], w, label="Purchase to carrier handover", color=GREY)
ax.bar([i + w / 2 for i in xs], [float(r["avg_transit_days"]) for r in q], w, label="Carrier handover to customer", color=BLUE)
ax.set_xticks(list(xs))
ax.set_xticklabels(labels, fontsize=8)
ax.set_ylabel("Average days")
ax.legend(frameon=False)
ax.set_title("Where the time goes: seller handover vs carrier transit")
save(fig, "04_seller_vs_carrier_days.png")
print("figures written to", OUT)
