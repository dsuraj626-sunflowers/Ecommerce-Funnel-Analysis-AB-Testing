# ShopLab Power BI project

Extract the complete ZIP. Keep the two folders beside ShopLab.pbip. Open ShopLab.pbip in Power BI Desktop with project and enhanced report support, then choose Refresh to load the embedded snapshot. The snapshot is a compressed copy of results/visit_funnel.csv. No hardcoded local paths or passwords are used.

The first page compares conversion by channel and checkout completion by device. The second compares assigned A/B visits. Cards use unrounded measures. The full statistical test is in Excel. This is a PBIP source project. It has not been opened in Power BI Desktop in this environment.

For a manual rebuild, import results/visit_funnel.csv with Get Data, name the table Journey and make visit_id, cart, checkout and purchase whole numbers. Set device, channel and variant to text. Add the measures from Measures.dax one at a time in order. Keep Lift pp numeric and format rates as percentages.

1. Funnel page. Place Visits, Purchases, Conversion and Completion on cards. Build a bar chart with channel and Conversion, a device chart with Add to cart and Completion, and a matrix with device and channel plus the four counts.
2. Experiment page. Create cards for Current rate, Short rate, Lift pp and Relative uplift. Plot Test rate by variant. Add variant, Test visits, Test buyers and Test rate to a table. The test measures exclude unassigned visits. Avoid applying a single-variant page filter when comparing A and B.
3. Reconcile 30,000 visits, 4,981 purchases and a 4.12 percentage-point lift. To change the data in Desktop, replace the Journey query with an import of a refreshed CSV using the same schema.

Project references
- [Report folder](https://learn.microsoft.com/power-bi/developer/projects/projects-report)
- [Semantic model folder](https://learn.microsoft.com/power-bi/developer/projects/projects-dataset)
