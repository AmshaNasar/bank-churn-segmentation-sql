"""
segmentation.py — k-means segmentation, written back to Postgres for profiling.

Run from the repo root:  ./venv/bin/python analysis/segmentation.py

THE HONEST QUESTION THIS FILE ASKS
----------------------------------
We already have a strong, simple segmentation from the SQL: age band x activity.
It is interpretable, it is actionable, and its effect sizes are large.

So k-means has to EARN its place. The test at the end compares the two
directly. If the simple rule-based split separates churn better than the
clusters do, we say so and recommend the simple one. Running a technique and
then reporting that it did not beat the obvious baseline is a stronger result
than quietly shipping the fancier method.
"""

import matplotlib
matplotlib.use("Agg")            # no display needed; write PNGs straight to disk

import matplotlib.pyplot as plt
import pandas as pd
from sklearn.cluster import KMeans
from sklearn.metrics import silhouette_score
from sklearn.preprocessing import StandardScaler
from sqlalchemy import create_engine, text

engine = create_engine("postgresql+psycopg2://localhost/churn")
SEP = "=" * 78

# =============================================================================
# LOAD
#
# We pull raw rows here rather than aggregates, because clustering operates on
# individual customers. This is one of the few places pandas genuinely needs
# row-level data.
# =============================================================================
df = pd.read_sql("""
    SELECT customer_id, age, credit_score, balance, num_of_products,
           tenure, is_active, churned, geography, age_band
    FROM customers
""", engine)

FEATURES = ["age", "credit_score", "balance", "num_of_products", "tenure", "is_active"]

X = df[FEATURES].copy()
X["is_active"] = X["is_active"].astype(int)
X["balance"] = X["balance"].astype(float)

# =============================================================================
# SCALE
#
# k-means measures Euclidean distance. Unscaled, `balance` runs 0-250,000 while
# `num_of_products` runs 1-4, so balance would dominate every distance
# calculation and the other five features would be noise. StandardScaler puts
# each feature on mean 0, standard deviation 1.
#
# CAVEAT WORTH STATING IN THE README: two of these features are awkward for
# k-means. `is_active` is binary, so after scaling it takes exactly two values
# and acts more like a hard split than a distance. `balance` is zero-inflated
# (36% of customers sit at exactly 0). Both distort Euclidean geometry. We keep
# them because they are the business-relevant variables, but this is a real
# limitation, not a detail to hide.
# =============================================================================
X_scaled = StandardScaler().fit_transform(X)

# =============================================================================
# CHOOSE k — elbow and silhouette
#
# Elbow: within-cluster sum of squares always falls as k rises, so we look for
#        the bend where extra clusters stop buying much.
# Silhouette: measures how well each point sits in its own cluster versus the
#        nearest other one. Ranges -1 to 1; higher is better. Unlike the elbow
#        it has an actual optimum rather than a judgement call.
# =============================================================================
print(SEP)
print("CHOOSING k")
print(SEP)
print(f"{'k':>3}{'inertia':>16}{'silhouette':>14}")
print("-" * 33)

ks = range(2, 9)
inertias, silhouettes = [], []
for k in ks:
    km = KMeans(n_clusters=k, random_state=42, n_init=10)
    labels = km.fit_predict(X_scaled)
    sil = silhouette_score(X_scaled, labels, sample_size=5000, random_state=42)
    inertias.append(km.inertia_)
    silhouettes.append(sil)
    print(f"{k:>3}{km.inertia_:>16,.0f}{sil:>14.4f}")

fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(11, 4))
ax1.plot(list(ks), inertias, marker="o")
ax1.set_title("Elbow: inertia falls with k")
ax1.set_xlabel("k"); ax1.set_ylabel("within-cluster sum of squares")
ax2.plot(list(ks), silhouettes, marker="o", color="darkorange")
ax2.set_title("Silhouette: higher is better")
ax2.set_xlabel("k"); ax2.set_ylabel("mean silhouette score")
plt.tight_layout()
plt.savefig("reports/figures/kmeans_k_selection.png", dpi=130)
print("\nSaved -> reports/figures/kmeans_k_selection.png")

best_k = list(ks)[silhouettes.index(max(silhouettes))]
print(f"Best silhouette at k = {best_k} ({max(silhouettes):.4f})")

# Silhouette often prefers k=2, which tends to be too coarse to act on. We take
# the best score but report the trade-off openly rather than silently
# overriding the metric.
K = best_k
print(f"\nUsing k = {K}")

# =============================================================================
# FIT AND WRITE BACK TO POSTGRES
#
# This is the step that makes the project an analytics WORKFLOW rather than a
# notebook: the cluster labels become a table in the database, joinable to
# everything else, profiled in SQL alongside every other cut.
# =============================================================================
km = KMeans(n_clusters=K, random_state=42, n_init=10)
df["cluster_id"] = km.fit_predict(X_scaled)

df[["customer_id", "cluster_id"]].to_sql(
    "customer_segments", engine, if_exists="replace", index=False
)
with engine.begin() as conn:
    conn.execute(text("ALTER TABLE customer_segments ADD PRIMARY KEY (customer_id)"))
print(f"Wrote {len(df):,} cluster labels -> table customer_segments")

# =============================================================================
# DOES k-means BEAT THE SIMPLE RULE?
#
# Comparison metric: the spread between the highest- and lowest-churn segment.
# A segmentation that separates churn well produces a wide spread. We also
# report how many customers land in the worst segment, because a segmentation
# that isolates 40 people is not useful for planning a campaign.
# =============================================================================
print("\n" + SEP)
print("k-MEANS CLUSTERS vs THE SIMPLE age_band x activity RULE")
print(SEP)

km_prof = (df.groupby("cluster_id")
             .agg(customers=("customer_id", "count"),
                  churn=("churned", "mean"),
                  avg_age=("age", "mean"),
                  avg_balance=("balance", "mean"),
                  pct_active=("is_active", "mean"))
             .sort_values("churn", ascending=False))
km_prof["churn"] = (100 * km_prof["churn"]).round(2)
km_prof["pct_active"] = (100 * km_prof["pct_active"]).round(1)
km_prof["avg_age"] = km_prof["avg_age"].round(1)
km_prof["avg_balance"] = km_prof["avg_balance"].round(0)
print("\nk-means clusters:")
print(km_prof.to_string())

df["simple_segment"] = df.age_band + " / " + df.is_active.map({True: "active", False: "inactive"})
simple = (df.groupby("simple_segment")
            .agg(customers=("customer_id", "count"), churn=("churned", "mean"))
            .sort_values("churn", ascending=False))
simple["churn"] = (100 * simple["churn"]).round(2)
print("\nSimple rule (age_band x activity):")
print(simple.to_string())

km_spread = km_prof.churn.max() - km_prof.churn.min()
simple_spread = simple.churn.max() - simple.churn.min()

print(f"\nChurn spread, k-means         : {km_spread:.1f} pp "
      f"(worst segment holds {km_prof.customers.iloc[0]:,} customers)")
print(f"Churn spread, simple rule     : {simple_spread:.1f} pp "
      f"(worst segment holds {simple.customers.iloc[0]:,} customers)")
print(f"\nVERDICT: {'k-means' if km_spread > simple_spread else 'the simple rule'} "
      f"separates churn better.")

km_prof.to_csv("exports/kmeans_cluster_profiles.csv")
simple.to_csv("exports/simple_segment_profiles.csv")
print("\nSaved -> exports/kmeans_cluster_profiles.csv, exports/simple_segment_profiles.csv")
