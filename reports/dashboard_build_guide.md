# Looker Studio Dashboard — Build Guide

Everything is exported and ready. This is the click-by-click build. Budget ~45
minutes. All free, no card required.

The data source is **customer-level**, so every filter genuinely recalculates
rather than just hiding rows.

---

## Step 1 — Get the data into Google Sheets (5 min)

1. Go to [sheets.google.com](https://sheets.google.com) → **Blank spreadsheet**
2. Name it **`Bank Churn Dashboard Data`**
3. **File → Import → Upload** → select
   `exports/dashboard_customers.csv`
   - Import location: **Replace current sheet**
   - Separator type: **Comma**
4. Rename that tab (bottom left) to **`customers`**
5. Add a second tab (**+** bottom left), rename it **`drivers`**, then
   **File → Import → Upload** → `exports/dashboard_drivers.csv`
   - Import location: **Replace current sheet** (make sure the `drivers` tab is
     the active one first, or it will overwrite your customer data)

> If the import lands 10,000 rows but the numbers look like text, select the
> `balance` column → **Format → Number → Number**. Looker Studio will not
> aggregate a text column.

---

## Step 2 — Connect Looker Studio (5 min)

1. Go to [lookerstudio.google.com](https://lookerstudio.google.com)
2. **Create → Report**
3. Choose the **Google Sheets** connector
4. Pick `Bank Churn Dashboard Data` → worksheet **`customers`** → **Add**
5. Name the report **`Bank Customer Churn — Drivers & Retention Priority`**

Delete the default table it drops on the canvas.

---

## Step 3 — Create the calculated fields (10 min)

This is the part that matters. **Resource → Manage added data sources → `customers` → EDIT → Add a field.**

Create these four:

**`Churn Rate`**
```
AVG(churned)
```
Set its **Type → Percent**. Because `churned` is 0/1, its average *is* the churn
rate — and critically, Looker recomputes it for whatever slice a filter selects.

**`Customers`**
```
COUNT(customer_id)
```

**`Deposits Lost`**
```
SUM(balance_lost)
```
Type → **Currency → EUR (€)**

**`Total Deposits`**
```
SUM(balance)
```
Type → **Currency → EUR (€)**

Click **Done**, then **Close**.

> **Why not just use a "record count" and eyeball it?** Because averaging a 0/1
> flag is the only way the rate stays correct under filtering. Pre-computed rates
> would give you an average-of-averages the moment two segments of different
> sizes are combined — France is twice Spain, so that error would be real.

---

## Step 4 — Build the page (20 min)

### Row 1 — Four scorecards across the top

**Insert → Scorecard**, four times. Set the metric on each:

| Scorecard | Metric | Label |
|---|---|---|
| 1 | `Churn Rate` | Overall churn rate |
| 2 | `Customers` | Customers |
| 3 | `Deposits Lost` | Deposits lost to churn |
| 4 | `Total Deposits` | Total deposits |

Expected values with no filters: **20.4%**, **10,000**, **€185.6M**, **€764.9M**.
If your scorecards show those, the calculated fields are right.

### Row 2 — The headline chart

**Insert → Column chart**

- **Dimension:** `age_band`
- **Breakdown dimension:** `engagement`
- **Metric:** `Churn Rate`
- **Sort:** `age_band` ascending

Under **Style**: turn on **Show data labels**, set Series 1 (Active) to
`#2a78d6` and Series 2 (Inactive) to `#eb6834`.

Title it with the finding, not the variables:
> **Disengagement becomes near-deterministic with age**

### Row 3 — The priority chart

**Insert → Scatter chart**

- **Dimension:** `segment`
- **Metric X:** `Churn Rate`
- **Metric Y:** `Deposits Lost`
- **Bubble size:** `Customers`

Title:
> **41–50 inactive is the priority: the most money, not the highest rate**

### Row 4 — Supporting detail

**Insert → Table** with:
- Dimension: `segment`
- Metrics: `Customers`, `Churn Rate`, `Deposits Lost`
- Sort by `Deposits Lost` descending

Under **Style → Table**, enable **Show heatmap** on the Churn Rate column.

### Row 5 — Filter controls (this is what makes it a dashboard)

**Insert → Drop-down list**, three times, one per control field:

- `geography`
- `age_band`
- `engagement`

Drag them into a single row above the charts.

**Test it:** set `geography` to Germany. Every scorecard and chart should
recalculate — churn rate jumps to **32.4%**. That is the payoff for exporting
customer-level data. If the numbers do not move, the charts are bound to the
wrong data source.

---

## Step 5 — Share and link (5 min)

1. **Share → Manage access** → set link sharing to
   **Anyone with the link → Viewer**
2. Copy the link
3. Add it to the top of the repo `README.md`:
   ```markdown
   📊 **[Live dashboard (Looker Studio)](YOUR-LINK)**
   ```
4. Paste it into the repo's **Website** field on GitHub (the ⚙️ next to "About")
   — it renders as a clickable link at the top of the repo
5. Take a screenshot → save as `reports/figures/06_dashboard.png` → embed it in
   the README

---

## What to say about it in an interview

Not "I built a dashboard." Say:

> *"I fed it customer-level rows rather than pre-aggregated summaries, so the
> filters actually recompute — the churn rate is an average of a 0/1 flag, which
> stays correct under any slice. Pre-computed rates would have given an
> average-of-averages as soon as two unequal segments combined."*

That is a real modelling decision with a real failure mode behind it, and it is
the difference between using a BI tool and understanding one.

---

## Resume line this unlocks

Once live, `Looker Studio` can go on your CV honestly, and the project entry
becomes:

> Built an interactive Looker Studio dashboard over customer-level data with
> cross-filtering by market, age band and engagement status.
