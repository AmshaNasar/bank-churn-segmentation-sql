# Data

The raw CSV is **not committed** to this repository (Kaggle licence terms are
unclear for redistribution). Download it yourself to reproduce the analysis.

## Source

**Kaggle — "Churn Modelling" / Bank Customer Churn**

Search Kaggle for `Churn_Modelling.csv`. Place the downloaded file here:

```
data/Churn_Modelling.csv
```

## Shape

- ~10,000 rows, one row per customer
- Snapshot data — **no event timestamps**
- Target column: `Exited` (1 = churned)
- Overall churn rate: ~20.4%

## Columns

| Column | Type | Notes |
|---|---|---|
| `RowNumber` | int | Row index — dropped |
| `CustomerId` | int | Unique customer key |
| `Surname` | text | Dropped (no analytical signal) |
| `CreditScore` | int | 350–850 |
| `Geography` | text | France / Spain / Germany |
| `Gender` | text | Male / Female |
| `Age` | int | |
| `Tenure` | int | Years with the bank, 0–10 |
| `Balance` | float | Many zeros — treated as its own signal |
| `NumOfProducts` | int | 1–4 |
| `HasCrCard` | 0/1 | |
| `IsActiveMember` | 0/1 | |
| `EstimatedSalary` | float | |
| `Exited` | 0/1 | **Target** |

## Known limitation

Because this is a snapshot with no event timestamps, true time-based cohort
retention analysis is not possible. `Tenure` is used as a **pseudo-cohort** axis
throughout, and this is stated explicitly in the analysis.
