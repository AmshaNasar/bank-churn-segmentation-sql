# Memo: Retention Strategy for Disengaged Customers Aged 41+

**To:** Head of Retail Product
**From:** Syeda Amsha Nasar
**Re:** Churn analysis of 10,000 retail banking customers — findings and recommendation

---

## Recommendation

**Launch a re-engagement programme targeting inactive customers aged 41 and over,
and run it as a controlled experiment rather than a full rollout.**

This group is 16.5% of the customer base but accounts for **42.3% of all deposit
balances lost to churn**. It is the single largest concentration of avoidable
loss in the book.

Separately and with a different owner: **investigate the 3–4 product cohort as a
product problem, not a retention one** (see "Second finding" below).

---

## The problem, quantified

Overall churn is **20.37%** (2,037 of 10,000 customers). But the customers
leaving hold more money than average: they took **24.26%** of total deposits with
them. This is not a headcount problem, it is a balance-sheet problem.

The loss is heavily concentrated:

| Segment | Customers | % of base | Churn rate | % of all deposits lost |
|---|---|---|---|---|
| **Inactive, aged 41+** | **1,651** | **16.5%** | **52.8%** | **42.3%** |
| Everyone else | 8,349 | 83.5% | 14.0% | 57.7% |

---

## What drives it (validated)

All figures below survive a Bonferroni-adjusted threshold of α = 0.0083 across
six tests.

**1. Disengagement, and it compounds sharply with age.** This is the core
finding. Inactivity raises churn by **12.58 pp overall** (z = 15.61, p < 0.001,
95% CI [11.01, 14.15]) — but the gap is not uniform:

| Age band | Active | Inactive | Gap | 95% CI on gap |
|---|---|---|---|---|
| 18–30 | 5.1% | 10.1% | 5.0 pp | [2.7, 7.3] |
| 31–40 | 9.2% | 14.9% | 5.7 pp | [3.8, 7.6] |
| 41–50 | 25.4% | 41.6% | 16.2 pp | [12.4, 20.0] |
| 51–60 | 34.7% | 85.7% | 51.0 pp | [45.3, 56.7] |
| 60+ | 11.2% | 82.0% | **70.8 pp** | [62.2, 79.4] |

The headline is **not** "older customers leave." Engaged over-60s churn at
**11.2%** (95% CI [8.39, 14.79]) — roughly *half* the bank average, and among
the most loyal customers we have. Disengaged over-60s churn at 82%. Same age,
opposite outcome.

**2. Germany.** German customers churn at 32.4% versus ~16% in France and Spain
(χ², p < 0.001, Cramér's V = 0.174). This holds *within every age band*, so it is
not an age-mix artefact. The effect is real but moderate in size, and its cause
is not visible in this data — it warrants a separate market-level review.

**3. Gender.** Women churn 8.62 pp more than men (z = 10.65, p < 0.001),
consistently across all three markets and not explained by age. **I do not
recommend acting on this directly** — targeting retention offers by gender raises
fair-treatment and discrimination exposure for a regulated institution. The
useful next step is identifying the behavioural driver correlated with it.

## What does not drive it

Reported because testing and finding nothing is a result:

- **Credit card ownership** — 0.63 pp difference, p = 0.475. No effect.
- **Estimated salary** — Cohen's d = 0.030, p = 0.229. No effect.
- **Tenure** — flat from year 0 to year 10, no trend. Loyalty does not protect.
- **Balance size** — the apparent effect disappeared under stratification; it was
  Germany's balance distribution showing through, not balance itself.

---

## Second finding: a product problem, not a retention one

Customers holding 3–4 products churn at 82.7% and 100% respectively. Critically,
**engagement does not rescue them** — *active* 3-product holders still churn at
75.2%, and every 4-product holder left regardless of activity.

That pattern points at the product or fee structure, not the relationship. It is
a small group (326 customers, 3.3% of the base) so the financial impact is
limited, but a 100% churn rate on any product bundle warrants review by the
product team. It should not be folded into the retention programme.

---

## Expected impact

**Assumption, stated openly:** a re-engagement programme moves some inactive
customers toward the behaviour of active customers in the same age band, closing
part of the observed gap. I model **20% of the gap closed**, which is
deliberately conservative.

| Age band | Inactive customers | Gap to close | 20% of gap | Customers retained | Deposits retained |
|---|---|---|---|---|---|
| 41–50 | 1,226 | 16.19 pp | 3.24 pp | 40 | €3.21m |
| 51–60 | 336 | 51.01 pp | 10.20 pp | 34 | €3.10m |
| 60+ | 89 | 70.82 pp | 14.16 pp | 13 | €1.06m |
| **Total** | **1,651** | | | **87** | **€7.36m** |

Arithmetic for the first row: 1,226 × 16.19 pp × 0.20 = 39.7 customers;
39.7 × €80,768 average inactive balance = €3.21m. (Customer counts in the table
are rounded for readability; the money column uses unrounded values.)

**An important caveat on what this is worth.** €7.36m is *deposits retained*, not
profit. Deposits are a funding source; their P&L value is the net interest margin
earned on them. At an indicative 1–2% margin, €7.36m in retained deposits is
roughly **€75k–150k of annual contribution**. The programme should be budgeted
against that figure, not against the headline. Retaining €7.36m of balances does
not mean earning €7.36m.

---

## What this analysis cannot tell you

1. **Direction of causation is unresolved.** Does disengagement *cause* churn, or
   is it the first observable symptom of a customer who has already decided to
   leave? Observational data cannot separate these. This matters commercially: if
   it is the latter, re-engagement campaigns fire too late and the real
   investment should go into detecting disengagement earlier.
2. **No time dimension.** This is a single snapshot with no event timestamps, so
   true cohort retention analysis is impossible and "inactive" has no duration
   attached. A customer inactive for one month and one inactive for two years are
   indistinguishable here.
3. **Germany's balance data looks structurally different.** Not one German
   customer has a zero balance, which is implausible as a real-world fact and
   suggests a different product structure or collection method. The Germany
   effect and any balance effect cannot be fully separated.

---

## How we would verify

Run the programme as an experiment, not a rollout.

- **Population:** inactive customers aged 41+ (n ≈ 1,651)
- **Design:** randomise 50/50 to outreach versus holdout
- **Primary metric:** 90-day churn rate — pre-declared, single metric
- **Secondary:** reactivation rate (return to active status)
- **Guardrails:** support-contact volume, complaint rate, opt-out rate
- **Sizing:** at a 52.8% baseline, detecting a 5 pp absolute reduction with 80%
  power (α = 0.05, two-sided) requires **1,568 per arm — 3,137 in total**. The
  eligible population is 1,651, roughly half what that needs. Splitting the
  available population 50/50 gives ~825 per arm, which powers the test to detect
  approximately **a 7 pp reduction, not 5 pp**. Either accept the larger minimum
  detectable effect, or accumulate sample across multiple intake cohorts. Settle
  this before launch, not after.

Starting with the 41–50 band gives the largest eligible population and therefore
the best-powered test.

---

*Analysis: PostgreSQL for all segmentation and aggregation; Python (scipy,
statsmodels) for hypothesis testing. Full methodology, queries and limitations in
the repository README.*
