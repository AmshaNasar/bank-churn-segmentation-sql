"""
stats_tests.py — Validate the SQL findings with hypothesis tests.

Run from the repo root:  ./venv/bin/python analysis/stats_tests.py

WHY THIS FILE EXISTS
--------------------
Every number produced so far is descriptive: it describes the 10,000 customers
in this file and nothing more. A hypothesis test answers a different question:
if there were genuinely no relationship in the wider population, how surprising
would this sample be?

The SQL gives effect sizes. This gives confidence in them.

WHAT WE PULL FROM POSTGRES
--------------------------
Aggregated counts, not raw rows, wherever a test only needs counts. The
aggregation logic stays in SQL where it is reviewable — pandas is used for the
statistics, not to re-do work the database already did.
"""

import pandas as pd
from sqlalchemy import create_engine
from scipy import stats
from statsmodels.stats.proportion import (
    proportions_ztest,
    proportion_confint,
    confint_proportions_2indep,
)

engine = create_engine("postgresql+psycopg2://localhost/churn")

results = []          # collected for the Bonferroni pass at the end
SEP = "=" * 78


def record(name, statistic, pvalue, effect):
    results.append(
        {"test": name, "statistic": statistic, "p_value": pvalue, "effect": effect}
    )


# =============================================================================
# TEST 1 — Geography x Churn:  chi-square test of independence
#
# Chi-square is the right test for a relationship between two CATEGORICAL
# variables with more than two levels. It answers "are these three countries
# churning at rates that differ more than chance would produce?" It does NOT
# tell you which country differs — that needs follow-up comparisons.
# =============================================================================
print(SEP)
print("TEST 1 — Geography x Churn (chi-square test of independence)")
print(SEP)

geo = pd.read_sql("""
    SELECT geography,
           COUNT(*) FILTER (WHERE churned)     AS churned,
           COUNT(*) FILTER (WHERE NOT churned) AS retained
    FROM customers GROUP BY geography ORDER BY geography
""", engine).set_index("geography")

chi2, p, dof, expected = stats.chi2_contingency(geo.values)
# Cramer's V converts chi-square into an effect size between 0 and 1, so the
# result does not depend on sample size the way chi-square itself does.
n = geo.values.sum()
cramers_v = (chi2 / (n * (min(geo.shape) - 1))) ** 0.5

print(geo)
print(f"\nchi2 = {chi2:.2f}, dof = {dof}, p = {p:.3e}")
print(f"Cramer's V = {cramers_v:.3f}  (0.1 small, 0.3 medium, 0.5 large)")
record("Geography x Churn (chi-square)", chi2, p, f"Cramer's V = {cramers_v:.3f}")


# =============================================================================
# TEST 2 — Activity x Churn:  two-proportion z-test
#
# Two groups, binary outcome -> compare two proportions directly. This is the
# most decision-relevant test in the project, because activity is the driver a
# bank can actually act on.
# =============================================================================
print("\n" + SEP)
print("TEST 2 — Activity x Churn (two-proportion z-test)")
print(SEP)

act = pd.read_sql("""
    SELECT is_active,
           COUNT(*)                        AS n,
           COUNT(*) FILTER (WHERE churned) AS churned
    FROM customers GROUP BY is_active ORDER BY is_active
""", engine)

inactive = act[~act.is_active].iloc[0]
active = act[act.is_active].iloc[0]

z, p = proportions_ztest(
    [inactive.churned, active.churned], [inactive.n, active.n]
)
lo, hi = confint_proportions_2indep(
    int(inactive.churned), int(inactive.n),
    int(active.churned), int(active.n), method="wald"
)
gap = inactive.churned / inactive.n - active.churned / active.n

print(f"inactive: {inactive.churned}/{inactive.n} = {100*inactive.churned/inactive.n:.2f}%")
print(f"active:   {active.churned}/{active.n} = {100*active.churned/active.n:.2f}%")
print(f"\ngap = {100*gap:.2f} pp,  z = {z:.2f},  p = {p:.3e}")
print(f"95% CI on the gap: [{100*lo:.2f}, {100*hi:.2f}] pp")
record("Activity x Churn (z-test)", z, p, f"{100*gap:.2f} pp gap")


# =============================================================================
# TEST 3 — Age:  Welch's t-test
#
# Welch's, not Student's, because the two groups have different variances and
# very different sizes. Welch's does not assume equal variance. It is the safer
# default and there is essentially no cost to using it when variances happen to
# be equal — which is why many statisticians recommend it as the default.
# =============================================================================
print("\n" + SEP)
print("TEST 3 — Age, churned vs retained (Welch's t-test)")
print(SEP)

ages = pd.read_sql("SELECT age, churned FROM customers", engine)
a_churn = ages[ages.churned].age
a_stay = ages[~ages.churned].age

t, p = stats.ttest_ind(a_churn, a_stay, equal_var=False)
# Cohen's d — the difference in means expressed in standard deviations.
pooled_sd = ((a_churn.std() ** 2 + a_stay.std() ** 2) / 2) ** 0.5
d = (a_churn.mean() - a_stay.mean()) / pooled_sd

print(f"churned mean age  = {a_churn.mean():.1f} (n = {len(a_churn)})")
print(f"retained mean age = {a_stay.mean():.1f} (n = {len(a_stay)})")
print(f"\nt = {t:.2f}, p = {p:.3e}, Cohen's d = {d:.3f}  (0.2 small, 0.5 medium, 0.8 large)")
record("Age (Welch's t)", t, p, f"Cohen's d = {d:.3f}")


# =============================================================================
# TEST 4 — Gender x Churn:  two-proportion z-test
#
# Real effect, but see the note printed below about acting on it.
# =============================================================================
print("\n" + SEP)
print("TEST 4 — Gender x Churn (two-proportion z-test)")
print(SEP)

gen = pd.read_sql("""
    SELECT gender, COUNT(*) AS n, COUNT(*) FILTER (WHERE churned) AS churned
    FROM customers GROUP BY gender ORDER BY gender
""", engine)
f_row = gen[gen.gender == "Female"].iloc[0]
m_row = gen[gen.gender == "Male"].iloc[0]

z, p = proportions_ztest([f_row.churned, m_row.churned], [f_row.n, m_row.n])
gap = f_row.churned / f_row.n - m_row.churned / m_row.n
print(f"female: {100*f_row.churned/f_row.n:.2f}%   male: {100*m_row.churned/m_row.n:.2f}%")
print(f"gap = {100*gap:.2f} pp,  z = {z:.2f},  p = {p:.3e}")
print("\nNOTE: statistically real, but targeting retention offers by gender would")
print("raise fair-treatment and discrimination concerns for a regulated bank.")
print("Report the finding; recommend finding the behavioural driver behind it.")
record("Gender x Churn (z-test)", z, p, f"{100*gap:.2f} pp gap")


# =============================================================================
# TESTS 5 & 6 — The expected NULL results
#
# These matter. Reporting a driver that ISN'T one shows you tested rather than
# hunted for confirmations. A portfolio with only positive findings looks like
# it stopped looking once it found something.
# =============================================================================
print("\n" + SEP)
print("TEST 5 — Credit card ownership x Churn (expected null)")
print(SEP)

cc = pd.read_sql("""
    SELECT has_credit_card, COUNT(*) AS n, COUNT(*) FILTER (WHERE churned) AS churned
    FROM customers GROUP BY has_credit_card ORDER BY has_credit_card
""", engine)
no_cc, yes_cc = cc.iloc[0], cc.iloc[1]
z, p = proportions_ztest([yes_cc.churned, no_cc.churned], [yes_cc.n, no_cc.n])
gap = yes_cc.churned / yes_cc.n - no_cc.churned / no_cc.n
print(f"has card: {100*yes_cc.churned/yes_cc.n:.2f}%   no card: {100*no_cc.churned/no_cc.n:.2f}%")
print(f"gap = {100*gap:.2f} pp,  z = {z:.2f},  p = {p:.4f}")
record("Credit card x Churn (z-test)", z, p, f"{100*gap:.2f} pp gap")

print("\n" + SEP)
print("TEST 6 — Estimated salary, churned vs retained (expected null)")
print(SEP)

sal = pd.read_sql("SELECT estimated_salary, churned FROM customers", engine)
s_churn = sal[sal.churned].estimated_salary.astype(float)
s_stay = sal[~sal.churned].estimated_salary.astype(float)
t, p = stats.ttest_ind(s_churn, s_stay, equal_var=False)
pooled_sd = ((s_churn.std() ** 2 + s_stay.std() ** 2) / 2) ** 0.5
d = (s_churn.mean() - s_stay.mean()) / pooled_sd
print(f"churned mean salary  = {s_churn.mean():,.0f}")
print(f"retained mean salary = {s_stay.mean():,.0f}")
print(f"t = {t:.2f}, p = {p:.4f}, Cohen's d = {d:.4f}")
record("Estimated salary (Welch's t)", t, p, f"Cohen's d = {d:.4f}")


# =============================================================================
# TEST 7 — The headline interaction, with confidence intervals
#
# The SQL said the activity gap widens from 5 pp (18-30) to 71 pp (60+). The
# 60+ inactive cell is only 89 customers, so that 71 pp needs an interval
# before it goes anywhere near a memo.
# =============================================================================
print("\n" + SEP)
print("TEST 7 — Activity gap by age band, with 95% confidence intervals")
print(SEP)

cells = pd.read_sql("""
    SELECT age_band, is_active,
           COUNT(*)                        AS n,
           COUNT(*) FILTER (WHERE churned) AS churned
    FROM customers GROUP BY age_band, is_active ORDER BY age_band, is_active
""", engine)

print(f"{'age band':<10}{'n inact':>9}{'inactive %':>13}{'n act':>8}"
      f"{'active %':>11}{'gap pp':>9}{'95% CI on gap':>22}{'p':>12}")
print("-" * 94)

for band in ["18-30", "31-40", "41-50", "51-60", "60+"]:
    sub = cells[cells.age_band == band]
    ia = sub[~sub.is_active].iloc[0]
    ac = sub[sub.is_active].iloc[0]
    z, p = proportions_ztest([ia.churned, ac.churned], [ia.n, ac.n])
    lo, hi = confint_proportions_2indep(
        int(ia.churned), int(ia.n), int(ac.churned), int(ac.n), method="wald"
    )
    gap = 100 * (ia.churned / ia.n - ac.churned / ac.n)
    print(f"{band:<10}{ia.n:>9}{100*ia.churned/ia.n:>12.2f}%{ac.n:>8}"
          f"{100*ac.churned/ac.n:>10.2f}%{gap:>9.1f}"
          f"{f'[{100*lo:.1f}, {100*hi:.1f}]':>22}{p:>12.2e}")

# The single most quotable cell: active 60+ vs the bank baseline
base = pd.read_sql("SELECT AVG(churned::int) AS r, COUNT(*) AS n FROM customers", engine).iloc[0]
old_active = cells[(cells.age_band == "60+") & (cells.is_active)].iloc[0]
lo, hi = proportion_confint(int(old_active.churned), int(old_active.n), method="wilson")
print(f"\nActive 60+ churn: {100*old_active.churned/old_active.n:.2f}% "
      f"(95% Wilson CI [{100*lo:.2f}, {100*hi:.2f}]), "
      f"vs bank baseline {100*base.r:.2f}%")


# =============================================================================
# MULTIPLE COMPARISONS — Bonferroni
#
# Running many tests inflates the chance that at least one crosses p < 0.05 by
# luck alone. Bonferroni is the bluntest correction: divide alpha by the number
# of tests. It is conservative — it over-corrects — but it is easy to defend
# and easy to explain, which is what you want in an interview.
# =============================================================================
print("\n" + SEP)
print("MULTIPLE COMPARISONS — Bonferroni correction")
print(SEP)

k = len(results)
alpha_adj = 0.05 / k
print(f"{k} tests run -> adjusted threshold alpha = 0.05/{k} = {alpha_adj:.5f}\n")
print(f"{'test':<36}{'p value':>13}{'survives?':>12}")
print("-" * 61)
for r in results:
    verdict = "YES" if r["p_value"] < alpha_adj else "no"
    print(f"{r['test']:<36}{r['p_value']:>13.3e}{verdict:>12}")

out = pd.DataFrame(results)
out["bonferroni_alpha"] = alpha_adj
out["survives_bonferroni"] = out.p_value < alpha_adj
out.to_csv("exports/hypothesis_tests.csv", index=False)
print("\nSaved -> exports/hypothesis_tests.csv")
