# RetailFin Analytics
### Revenue, Income Statement & Scenario Intelligence for Retail Finance — built in Power BI

[![Power BI](https://img.shields.io/badge/Power%20BI-Report-F2C811?logo=powerbi&logoColor=black)](pbix/financial-pl-dashboard.pbix)
[![Rows Modeled](https://img.shields.io/badge/rows%20modeled-146K%2B-2FD3C8)](data/raw)
[![Semantic Layer](https://img.shields.io/badge/semantic%20layer-documented-6C7BFF)](semantic-layer/star_schema.md)
[![License](https://img.shields.io/badge/license-MIT-lightgrey)](LICENSE)

A full-year (FY2019) retail P&L and revenue intelligence platform: six
report pages covering revenue trends, gross margin, a formal income
statement, price-elasticity what-if scenarios, and expense
decomposition — backed by a documented star-schema semantic layer, not
just a pretty file.

This repo is the source-controlled version of the `.pbix`: raw data,
Power Query transformation scripts, DAX measures, and the semantic
model documentation all live here so the report can be rebuilt,
audited, or extended without opening Power BI Desktop first.

---

## Contents

- [What's in the report](#whats-in-the-report)
- [Screenshots](#screenshots)
- [Key FY2019 results](#key-fy2019-results)
- [Semantic layer](#semantic-layer)
- [Repository structure](#repository-structure)
- [Getting started](#getting-started)
- [Data model quirk you should know about](#data-model-quirk-you-should-know-about)
- [Tech stack](#tech-stack)
- [License](#license)

---

## What's in the report

| Page | Purpose |
|---|---|
| **Home** | Navigation landing page |
| **Revenue & Gross Margin** | Monthly revenue trend, gross margin, channel and product-group breakdowns |
| **Income Statement** | Formal P&L from Gross Revenue down to Operating Income, with an expense waterfall |
| **What-If** | Price-elasticity slider that recalculates Operating Income live across the full model |
| **Drill for Op(erating expenses)** | Decomposition tree for exploring revenue by category → group → product |
| **Tooltip** | Supporting report-page tooltip used on hover across other visuals |

A screen-recorded walkthrough of the live report is in
[`media/dashboard-walkthrough.mp4`](media/dashboard-walkthrough.mp4).

## Screenshots

> The four images below are analytics previews rendered directly from
> the same modeled data as the `.pbix` (see `/data/raw`), reproducing
> each report page's chart set and layout. Open the `.pbix` in Power
> BI Desktop for the live, interactive version — cross-filtering,
> drill-through, and the What-If slicer only work there.

**Revenue & Gross Margin**
![Revenue & Gross Margin](assets/screenshots/01-revenue-gross-margin.png)

**Income Statement**
![Income Statement](assets/screenshots/02-income-statement.png)

**Product Mix & Decomposition**
![Product Mix & Decomposition](assets/screenshots/03-product-decomposition.png)

**What-If Scenario & Sales Performance**
![What-If Scenario & Sales Performance](assets/screenshots/04-whatif-sales-performance.png)

## Key FY2019 results

Computed directly from the raw source files in `/data/raw` — these are
the same numbers the semantic layer's measures return.

| Metric | Value |
|---|---|
| Gross Revenue | $9.68M |
| Gross Margin | 41.5% ($4.02M) |
| Operating Expenses | $1.85M |
| Operating Income | $2.17M (22.4% margin) |
| Orders | 30,847 |
| Average Order Value | $314 |
| Active SKUs | 667 across 23 product groups |
| Channel mix | Retail 47% · Wholesale 33% · Online 21% |

## Semantic layer

The `.pbix` alone hides the data model behind a compressed binary
format. `/semantic-layer` is the human- and version-control-readable
source of truth for it:

- **[`star_schema.md`](semantic-layer/star_schema.md)** — grain
  statements, an entity-relationship diagram, and the reasoning behind
  every table's design, including a source-data ID mismatch that will
  break a naive rebuild if you don't know about it.
- **[`powerquery/`](semantic-layer/powerquery)** — the actual M scripts
  used to shape each fact and dimension table (unpivoting the wide
  monthly expense sheet, building the calendar table, deriving the
  product join key, flattening the chart of accounts).
- **[`measures.dax`](semantic-layer/measures.dax)** — every DAX measure
  in the model, organized into display folders (Revenue, Cost & Margin,
  Operating Expenses, Income Statement, What-If, Sales Performance).
- **[`semantic_model.yml`](semantic-layer/semantic_model.yml)** — a
  tool-agnostic metrics-as-code definition of every entity, dimension,
  and metric, written in a dbt/MetricFlow-style schema. This is the
  canonical business-logic spec; `measures.dax` is its Power BI
  implementation. Validated against the actual FY2019 totals above.

```mermaid
erDiagram
    DimDate ||--o{ FactRevenue : "Order Date"
    DimDate ||--o{ FactExpenses : "Period"
    DimProduct ||--o{ FactRevenue : "Product Key"
    DimSalesTeam ||--o{ FactRevenue : "Salesperson ID"
    DimAccount ||--o{ FactExpenses : "Account ID"
```
*(Full diagram with all columns in [`star_schema.md`](semantic-layer/star_schema.md).)*

## Repository structure

```
.
├── pbix/
│   └── financial-pl-dashboard.pbix     # the Power BI report
├── data/
│   └── raw/                            # source workbooks (Revenue, Product, Accounts, Expenses)
├── semantic-layer/
│   ├── star_schema.md                  # dimensional model + ER diagram
│   ├── measures.dax                    # all DAX measures, by folder
│   ├── semantic_model.yml              # tool-agnostic metrics spec
│   └── powerquery/                     # M transformation scripts per table
├── assets/
│   └── screenshots/                    # dashboard previews used in this README
├── media/
│   └── dashboard-walkthrough.mp4       # screen-recorded demo
└── docs/
    └── data_dictionary.md              # column-by-column source documentation
```

## Getting started

1. **Open the report as-is:** open `pbix/financial-pl-dashboard.pbix`
   in Power BI Desktop. The data is embedded, so it works with no
   further setup.
2. **Rebuild the model from source:** point new Power Query queries at
   the files in `data/raw/` and apply the transformations in
   `semantic-layer/powerquery/` in this order — `build_dim_date.m`,
   `build_dim_account.m`, `build_product_key.m` (as `DimProduct`),
   `build_fact_revenue.m`, `build_fact_expenses.m` — then wire up the
   relationships described in `star_schema.md` and paste in
   `measures.dax`.
3. **Read the business logic without opening Power BI at all:**
   `semantic-layer/semantic_model.yml` documents every metric
   definition in plain, engine-agnostic terms.

## Data model quirk you should know about

`Revenue.xlsx` stores `Product ID` as a bare integer; `Product.xlsx`
stores it as an alphanumeric SKU code (`"PS 111"`). A direct merge on
`Product ID` returns zero matches. The fix — extracting the numeric
suffix as a shared `Product Key` — is implemented in
[`build_product_key.m`](semantic-layer/powerquery/build_product_key.m)
and documented in full in
[`star_schema.md`](semantic-layer/star_schema.md#known-source-data-quirk-that-the-model-must-handle).
If you're rebuilding this model, that section is the one part worth
reading before anything else.

## Tech stack

- **Power BI Desktop** — report, data model, DAX
- **Power Query (M)** — source transformation and shaping
- **Excel workbooks** — source system of record for FY2019 actuals

## License

Released under the [MIT License](LICENSE). The underlying FY2019
sales and expense data is illustrative/sample data, not a real
company's financials.
