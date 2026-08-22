"""
charts.py — Five charts, each earning its place.

Run from the repo root:  ./venv/bin/python analysis/charts.py

CHART STANDARDS USED HERE
-------------------------
1. Every title states the FINDING, not the variable. "Churn by Geography" tells
   the reader nothing; "German customers churn at twice the rate" tells them the
   answer before they parse the bars.
2. A baseline reference line (20.37%) on every churn-rate chart, so no bar is
   read in isolation.
3. Direct value labels on every mark. This is also an accessibility requirement:
   one of our colours sits below 3:1 contrast on the light surface, so identity
   must not depend on colour alone.
4. Recessive grid and axes — the data is the ink, the scaffolding is not.
5. Five charts total. Anything that did not change a conclusion was cut.

Colours are a validated categorical palette (CVD-checked, all pairs).
"""

import matplotlib
matplotlib.use("Agg")

import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
from sqlalchemy import create_engine

engine = create_engine("postgresql+psycopg2://localhost/churn")

# --- validated categorical palette (light mode) ------------------------------
BLUE, ORANGE, AQUA = "#2a78d6", "#eb6834", "#1baf7a"
SURFACE, INK, INK_2, MUTED = "#fcfcfb", "#0b0b0b", "#52514e", "#a8a7a1"
BASELINE = 20.37

plt.rcParams.update({
    "figure.facecolor": SURFACE, "axes.facecolor": SURFACE,
    "font.size": 10, "text.color": INK,
    "axes.labelcolor": INK_2, "xtick.color": INK_2, "ytick.color": INK_2,
    "axes.edgecolor": MUTED, "axes.linewidth": 0.8,
})


def style(ax, title, subtitle=None, ylabel=None):
    """Recessive scaffolding; finding-as-title."""
    ax.set_title(title, fontsize=13, fontweight="bold", color=INK, loc="left", pad=16 if subtitle else 10)
    if subtitle:
        ax.text(0, 1.02, subtitle, transform=ax.transAxes, fontsize=9.5, color=INK_2)
    if ylabel:
        ax.set_ylabel(ylabel, fontsize=9.5)
    ax.spines[["top", "right"]].set_visible(False)
    ax.grid(axis="y", color=MUTED, alpha=0.3, linewidth=0.7)
    ax.set_axisbelow(True)


def baseline(ax, x_right):
    ax.axhline(BASELINE, color=INK_2, linestyle="--", linewidth=1.1, zorder=1)
    ax.text(x_right, BASELINE + 1.5, f"bank baseline {BASELINE}%",
            fontsize=8.5, color=INK_2, ha="right")


def label_bars(ax, bars, fmt="{:.1f}%", size=8.5):
    for b in bars:
        ax.text(b.get_x() + b.get_width() / 2, b.get_height() + 1.2,
                fmt.format(b.get_height()), ha="center", fontsize=size, color=INK)


# =============================================================================
# CHART 1 — The headline interaction
# =============================================================================
d = pd.read_sql("""
    SELECT age_band,
           ROUND(100.0*AVG(churned::int) FILTER (WHERE is_active),2)     AS active,
           ROUND(100.0*AVG(churned::int) FILTER (WHERE NOT is_active),2) AS inactive
    FROM customers GROUP BY age_band ORDER BY age_band
""", engine).astype({"active": float, "inactive": float})

fig, ax = plt.subplots(figsize=(9, 5))
x = np.arange(len(d)); w = 0.38
b1 = ax.bar(x - w/2 - 0.01, d.active,   w, label="Active",   color=BLUE)
b2 = ax.bar(x + w/2 + 0.01, d.inactive, w, label="Inactive", color=ORANGE)
label_bars(ax, b1); label_bars(ax, b2)
ax.set_xticks(x); ax.set_xticklabels(d.age_band)
baseline(ax, len(d) - 0.4)
style(ax,
      "Disengagement becomes near-deterministic with age",
      "Inactive over-60s churn at 82%. Active over-60s churn at 11% — half the bank average.",
      "churn rate")
ax.set_ylim(0, 100); ax.legend(frameon=False, loc="upper left", bbox_to_anchor=(0, 0.93))
plt.tight_layout(); plt.savefig("reports/figures/01_age_activity_interaction.png", dpi=140)
plt.close()

# =============================================================================
# CHART 2 — The recommendation: churn rate vs share of money lost
# =============================================================================
d = pd.read_sql("""
    SELECT age_band,
           CASE WHEN is_active THEN 'active' ELSE 'inactive' END AS engagement,
           COUNT(*) AS customers,
           ROUND(100.0*AVG(churned::int),2) AS churn_pct,
           ROUND(100.0*SUM(balance) FILTER (WHERE churned)
                 / NULLIF(SUM(SUM(balance) FILTER (WHERE churned)) OVER (),0),2) AS pct_losses
    FROM customers GROUP BY age_band, is_active
""", engine).astype({"churn_pct": float, "pct_losses": float})

fig, ax = plt.subplots(figsize=(9, 5.5))
colors = [ORANGE if e == "inactive" else BLUE for e in d.engagement]
sizes = d.customers / 2.2
ax.scatter(d.churn_pct, d.pct_losses, s=sizes, c=colors,
           alpha=0.75, edgecolors=SURFACE, linewidths=2, zorder=3)

# Label placement: the default is directly above, offset by the bubble's own
# radius so big bubbles do not swallow their labels. Three points collide in
# the low-churn/low-loss corner, so those get explicit overrides.
OVERRIDE = {
    ("18-30", "active"):   (-46, -14),   # push left, sits clear of 60+ active
    ("60+",   "active"):   (34, -20),    # push down-right
    ("18-30", "inactive"): (-34, 12),    # push up-left
}
for _, r in d.iterrows():
    radius_pt = ((r.customers / 2.2) / np.pi) ** 0.5
    dx, dy = OVERRIDE.get((r.age_band, r.engagement), (0, radius_pt + 9))
    ax.annotate(f"{r.age_band} {r.engagement}\n{r.customers:,} cust",
                (r.churn_pct, r.pct_losses), textcoords="offset points",
                xytext=(dx, dy), ha="center", fontsize=8, color=INK_2, zorder=4)

ax.axvline(BASELINE, color=INK_2, linestyle="--", linewidth=1.1)
ax.text(BASELINE + 1.5, 28, "baseline churn", fontsize=8.5, color=INK_2)
style(ax,
      "41–50 inactive is the priority: the most money, not the highest rate",
      "Bubble size = customers. The 51–60 inactive group churns harder; the 41–50 group is 4× larger.",
      "share of all deposits lost")
ax.set_xlabel("churn rate (%)", fontsize=9.5)
ax.set_xlim(0, 95); ax.set_ylim(0, 30)
plt.tight_layout(); plt.savefig("reports/figures/02_priority_churn_vs_money.png", dpi=140)
plt.close()

# =============================================================================
# CHART 3 — Products: engagement does not rescue multi-product holders
# =============================================================================
d = pd.read_sql("""
    SELECT num_of_products,
           COUNT(*) AS customers,
           ROUND(100.0*AVG(churned::int) FILTER (WHERE is_active),2)     AS active,
           ROUND(100.0*AVG(churned::int) FILTER (WHERE NOT is_active),2) AS inactive
    FROM customers GROUP BY num_of_products ORDER BY num_of_products
""", engine).astype({"active": float, "inactive": float})

fig, ax = plt.subplots(figsize=(9, 5))
x = np.arange(len(d)); w = 0.38
b1 = ax.bar(x - w/2 - 0.01, d.active,   w, label="Active",   color=BLUE)
b2 = ax.bar(x + w/2 + 0.01, d.inactive, w, label="Inactive", color=ORANGE)
label_bars(ax, b1); label_bars(ax, b2)
ax.set_xticks(x)
ax.set_xticklabels([f"{p} product{'s' if p > 1 else ''}\n(n={c:,})"
                    for p, c in zip(d.num_of_products, d.customers)])
baseline(ax, len(d) - 0.4)
style(ax,
      "3–4 product holders churn regardless of engagement — a product problem, not a relationship one",
      "Active 3-product holders still churn at 75%. Every 4-product holder left. Together just 3.3% of the book.",
      "churn rate")
ax.set_ylim(0, 115); ax.legend(frameon=False, loc="upper left")
plt.tight_layout(); plt.savefig("reports/figures/03_products_by_engagement.png", dpi=140)
plt.close()

# =============================================================================
# CHART 4 — Geography holds within every age band
# =============================================================================
d = pd.read_sql("""
    SELECT age_band,
           ROUND(100.0*AVG(churned::int) FILTER (WHERE geography='Germany'),2) AS germany,
           ROUND(100.0*AVG(churned::int) FILTER (WHERE geography='France'),2)  AS france,
           ROUND(100.0*AVG(churned::int) FILTER (WHERE geography='Spain'),2)   AS spain
    FROM customers GROUP BY age_band ORDER BY age_band
""", engine).astype({"germany": float, "france": float, "spain": float})

fig, ax = plt.subplots(figsize=(9, 5))
x = np.arange(len(d)); w = 0.26
b1 = ax.bar(x - w - 0.015, d.germany, w, label="Germany", color=BLUE)
b2 = ax.bar(x,             d.france,  w, label="France",  color=ORANGE)
b3 = ax.bar(x + w + 0.015, d.spain,   w, label="Spain",   color=AQUA)
for bars in (b1, b2, b3):
    label_bars(ax, bars, size=7.5)
ax.set_xticks(x); ax.set_xticklabels(d.age_band)
baseline(ax, len(d) - 0.4)
style(ax,
      "Germany's churn premium is real — it holds inside every age band",
      "Roughly 2× France and Spain at every life stage, so it is not an age-mix artefact.",
      "churn rate")
ax.set_ylim(0, 85); ax.legend(frameon=False, loc="upper left")
plt.tight_layout(); plt.savefig("reports/figures/04_geography_within_age.png", dpi=140)
plt.close()

# =============================================================================
# CHART 5 — What survived: validated, confounded, and null drivers
#
# Including the nulls is the point. A chart with only positive findings looks
# like the analysis stopped once it found something.
# =============================================================================
drivers = [
    ("Germany vs France/Spain",     16.12, "validated"),
    ("Inactive vs active",          12.58, "validated"),
    ("Female vs male",               8.62, "validated"),
    ("Has balance vs none",         10.26, "confounded"),
    ("Tenure (max–min spread)",      5.78, "null"),
    ("Has credit card vs none",      0.63, "null"),
]
labels = [d[0] for d in drivers][::-1]
vals   = [d[1] for d in drivers][::-1]
kinds  = [d[2] for d in drivers][::-1]
cmap   = {"validated": BLUE, "confounded": ORANGE, "null": MUTED}

fig, ax = plt.subplots(figsize=(9, 5))
bars = ax.barh(labels, vals, color=[cmap[k] for k in kinds], height=0.6)
for b, v, k in zip(bars, vals, kinds):
    note = {"validated": "", "confounded": "  → 4–6 pp within country",
            "null": "  → not significant"}[k]
    ax.text(v + 0.4, b.get_y() + b.get_height()/2, f"{v:.2f} pp{note}",
            va="center", fontsize=8.5, color=INK)
ax.set_title("Three of six candidate drivers survived validation",
             fontsize=13, fontweight="bold", color=INK, loc="left", pad=16)
ax.text(0, 1.02, "Bonferroni-adjusted α = 0.0083 across 6 tests. Nulls shown deliberately.",
        transform=ax.transAxes, fontsize=9.5, color=INK_2)
ax.set_xlabel("churn-rate gap (percentage points)", fontsize=9.5)
ax.spines[["top", "right"]].set_visible(False)
ax.grid(axis="x", color=MUTED, alpha=0.3, linewidth=0.7); ax.set_axisbelow(True)
ax.set_xlim(0, 26)
handles = [plt.Rectangle((0, 0), 1, 1, color=cmap[k]) for k in ["validated", "confounded", "null"]]
ax.legend(handles, ["Validated", "Confounded by geography", "No detectable effect"],
          frameon=False, loc="lower right", fontsize=9)
plt.tight_layout(); plt.savefig("reports/figures/05_driver_summary.png", dpi=140)
plt.close()

print("Wrote 5 charts -> reports/figures/")
