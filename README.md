# ShopLab | Mobile checkout and the purchase funnel

**Suraj Deshmukh**  
Portfolio case study using synthetic September 2026 data. Analysis and code developed with AI assistance. This is a simulation, with no client data or realized business impact.

[Dashboard PDF](docs/ShopLab_Premium.pdf) · [Excel workbook](excel/ShopLab_complete.xlsx) · [SQL analysis](sql/02_analysis.sql) · [Python notebook](python/ShopLab.ipynb)

![ShopLab dashboard with the September trend, devices, channels and mobile test](docs/ShopLab_Premium.png)

## Decision

Test a shorter checkout on mobile in phases. Of every 100 checkout starts, about 55 converted on mobile and 74 on desktop. The device gap is descriptive. A separate randomized comparison isolates the shorter flow within mobile.

| Metric | Current A | Shorter B |
|---|---:|---:|
| Assigned at checkout | 2,817 | 2,852 |
| Purchases | 1,479 | 1,615 |
| Completion | 52.50% | 56.63% |

The estimated difference is **+4.12 percentage points** (95% interval +1.53 to +6.71), a **7.86% relative gain**. Compute from counts before rounding. For 1,000 similar checkout starts, the estimate corresponds to about 41 additional completions. The result applies only to the simulated eligible population. Before any real rollout, measure payment failures, cancellations, refunds and margin.

## Open the project

- Read [the case study](docs/ShopLab_Case_Study.pdf) or download [the standalone dashboard](index.html) and open it locally. Its filters change the funnel. The full experiment stays fixed.
- Open [Excel](excel/ShopLab_complete.xlsx). Select Dashboard C5 and F5. On AB Testing, change D27 to see how confidence affects interval width. Journey feeds the formula summaries. Raw, Visits, Events and Journey are fixed snapshots. This workbook uses formulas and tables without native Power Query connections or PivotTables.
- Use an unused MySQL 8 schema named shoplab_sep26. If you already ran the earlier setup, skip 01 and check the table counts first. Run [setup](sql/01_setup.sql) only once in a fresh schema, then [analysis](sql/02_analysis.sql). The analysis replaces only the project views shop_events and shop_funnel. [Optional procedure](sql/03_optional_procedure.sql) requires routine permissions. The SQL outputs use 0–100 percentages. The exported CSV rates use 0–1 fractions.
- From this directory run the commands below to rebuild the results from raw inputs. The notebook version runs from the python directory. Excel, the embedded Power BI data, PDF and HTML are snapshots of the published case and are not rewritten by Python.
- See [Power BI instructions](powerbi/README.md).

```sh
python -m pip install -r python/requirements.txt
python python/analyse.py
```

## Counting rules

The source files are [events](data/events_raw.csv) and [visits](data/visits.csv). There is one independent simulated shopper per visit. Event IDs identify actions. A visit ID links several actions to one visit. All times are UTC. A dash in variant means unassigned.

1. Remove 120 exact replay rows from 55,242 events. Reject conflicting IDs, missing keys, invalid stages or out-of-sequence timestamps. After cleaning each visit has at most one event per stage.
2. Reconstruct view, cart, checkout and purchase in time order. Keep a visit even when it ends after one event. Use the resulting 30,000 rows for visit-level analysis. Do not sum visits across stages.
3. Divide each stage by the previous stage for step conversion. Purchases divided by views give 16.60% overall. Cart abandonment is 1 minus purchases divided by carts. Checkout abandonment uses checkouts as its denominator.
4. Email had the highest purchase rate (20.84%). Social brought the most visits (7,580) but had the lowest rate (10.33%). Social add-to-cart was 25.18%, versus Email at 49.93%. Test ad and landing page consistency. Acquisition costs are unknown, so these rates cannot establish channel profitability.

## Experiment and limitations

All mobile checkouts were randomized 50/50 to A or B. The primary outcome was purchase within that visit. An exact binomial check of the split gives p = 0.652. The two-sided pooled z-test of equal completion probabilities gives z = 3.118, p = 0.00182. The normal confidence interval uses separate group rates. No interim stopping rule or extra subgroup tests are used. Synthetic conversion probabilities vary by channel and device and deliberately favor B. This is a methods exercise. The data cannot identify the reason a shopper left or predict commercial results. See [generation code](python/simulate.py).

## Verification

Python was executed on the supplied data. The SQL logic was cross-checked in SQLite with syntax adjustments for the database, views and time function. All 30,000 flags and attributes matched the reference export. MySQL-specific syntax, the optional procedure and Power BI Desktop were not run in their native applications. The offline dashboard needs no account or external services.
