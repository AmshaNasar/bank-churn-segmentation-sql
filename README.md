# Why Are High-Value Bank Customers Leaving?

SQL-first churn and segmentation analysis of 10,000 European retail banking
customers — identifying the drivers, sizing the loss, and recommending a
targeted retention programme.

> **Headline finding: age doesn't drive churn — disengagement at age does.**
> Inactive customers over 60 churn at **82%**. Active customers over 60 churn at
> **11.2%** — roughly *half* the bank average. Same age, opposite outcome.

![Age and activity interaction](reports/figures/01_age_activity_interaction.png)

**Recommendation:** target inactive customers aged 41+ — 16.5% of the customer
base, but **42.3% of all deposit balances lost to churn**.
→ [Full memo](reports/recommendation_memo.md)

📊 **[Interactive dashboard (Looker Studio)](https://datastudio.google.com/reporting/80a373b8-9d7d-4aa0-bd26-4c42f9a203ab)**
— cross-filter by market, age band and engagement status. Built on
customer-level rows rather than pre-aggregated summaries, so every filter
genuinely recomputes rather than hiding rows.

---

## The questions

1. Which customer attributes drive churn, and which survive statistical validation?
2. Which segment concentrates both churn risk and deposit value?
3. What should the bank do first, and what is it actually worth?

## Key findings

- **Disengagement compounds with age.** The activity gap widens from 5.0 pp
  (18–30) to **70.8 pp** (60+), 95% CI [62.2, 79.4]. This interaction is the
  central result and it reframes the naive "older customers churn more" reading.
- **The money leaves faster than the people.** 20.37% of customers churned but
  they held 24.26% of deposits.
- **Germany churns at 2× France and Spain** (32.4% vs ~16%) — and it holds
  *within every age band*, so it is not an age-mix artefact.
- **3–4 product holders churn at 82–100% regardless of engagement.** Active
  3-product holders still churn at 75.2%. That is a product problem, not a
  retention one, and it needs a different owner.
- **Null results:** credit-card ownership (p = 0.475), estimated salary
  (d = 0.030, p = 0.229) and tenure (flat across 0–10 years) show no detectable
  effect on churn.

![Driver summary](reports/figures/05_driver_summary.png)

---

## What makes this analysis different

Most churn analyses of this dataset report the first pattern they find. Three
findings here **did not survive** scrutiny, and saying so is the point:

**1. A confound caught, not reported.** The obvious finding — "customers with
balances churn at 24% vs 14%" — is roughly half a Germany effect. Germany has
*zero* zero-balance customers, and stratifying by country cuts the true effect to
4–6 pp. Balance *size* turned out to have no independent effect at all.

**2. An aggregate hiding two opposite populations.** Churn appeared to peak at
51–60 and then fall for 60+. It doesn't. Only 19% of over-60s are inactive, so
the aggregate was dominated by a very low-churn active majority — masking the
largest interaction effect in the data.

**3. k-means was run, tested against a baseline, and rejected.** Silhouette
scores of 0.18–0.20 across k = 2…8 indicate no real cluster structure. Compared
head to head, the simple `age_band × activity` rule separated churn **three times
better**:

| Segmentation | Churn spread | Worst segment |
|---|---|---|
| k-means (k=6) | 26.2 pp | 897 customers |
| **age_band × activity** | **80.6 pp** | 336 customers |

The clusters remain in the repo as documented negative evidence. The
recommendation uses the simple rule.

---

## Method

**PostgreSQL** for all profiling, segmentation and aggregation — 11 numbered
queries in [`sql/`](sql/), readable top to bottom.
**Python** only for what SQL does not do well: hypothesis testing, clustering and
charts.

Pipeline is split so each stage re-runs independently:

```
00_schema.sql     define raw landing table (explicit types — bad data fails loudly)
01_load.sql       \copy the CSV in
02_transform.sql  build the clean analytics table (derived fields defined ONCE)
03–10             data quality → baseline → segments → deciles → cohorts
                  → interactions → money at risk → cluster profiles
```

Statistical validation ([`analysis/stats_tests.py`](analysis/stats_tests.py)):
chi-square for geography, two-proportion z-tests for activity/gender/card,
Welch's t-tests for age/salary. **Every p-value ships with an effect size**
(Cramér's V, Cohen's d) because at n = 10,000 nearly anything reaches
significance. Bonferroni correction applied across all six tests (α = 0.0083).

k-means cluster labels are written **back into Postgres** and profiled in SQL
alongside every other cut — the round trip that makes this a workflow rather than
a notebook.

## SQL techniques demonstrated

CTEs · window functions (`NTILE`, `SUM(SUM(x)) OVER ()` share-of-total) ·
conditional aggregation (`FILTER`) · `UNION ALL` unpivot · `CROSS JOIN` against a
scalar CTE · `CASE WHEN` bucketing · `CREATE TABLE AS` modelled layer ·
multi-table join profiling · `\copy` import/export

## Data quality

10,000 rows · **0 nulls** · **0 duplicate customer IDs** · all ranges plausible
(age 18–92, credit score 350–850, tenure 0–10, products 1–4) · no categorical
typos. Verified in [`sql/03_data_quality.sql`](sql/03_data_quality.sql).

## Limitations

- **Snapshot data, no event timestamps.** True cohort retention is impossible;
  `tenure` is used as a pseudo-cohort and is subject to survivorship bias (the
  10-year group contains only those who already survived 10 years).
- **Observational, not causal.** Whether disengagement *causes* churn or is the
  first *symptom* of a customer who has already decided to leave cannot be
  separated here — and it changes the recommendation. This is the argument for
  running the programme as an experiment.
- **Germany's balance data looks structurally different.** Not one German
  customer has a zero balance, which is implausible as a real-world fact. The
  Germany and balance effects cannot be fully disentangled.
- **Small cells at the extremes.** The 60+ inactive group is 89 customers. The
  effect is large enough to survive that, but its confidence interval is wide
  (17 points) and is reported alongside every figure.

## Run it

```bash
createdb churn
psql churn -f sql/00_schema.sql
psql churn -f sql/01_load.sql        # place Churn_Modelling.csv in data/ first
psql churn -f sql/02_transform.sql

python3 -m venv venv && ./venv/bin/pip install -r requirements.txt
./venv/bin/python analysis/stats_tests.py
./venv/bin/python analysis/segmentation.py
./venv/bin/python analysis/charts.py
```

Dataset source and schema: [`data/README.md`](data/README.md). The CSV is not
committed.

**Stack:** PostgreSQL 16 · Python 3.9 (pandas, scipy, statsmodels, scikit-learn,
matplotlib)
