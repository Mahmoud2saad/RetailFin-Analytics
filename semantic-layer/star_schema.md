# Semantic Model — Star Schema Documentation

This document defines the dimensional model that powers the report. It is the
contract between the raw source files and every visual, measure, and
what-if parameter in the `.pbix`. If you rebuild this model from scratch,
this is the spec to follow.

## Grain statement

| Table | Grain (one row = ...) | Source rows |
|---|---|---|
| `FactRevenue` | one sales order line | 146,151 |
| `FactExpenses` | one operating-expense account, for one month, in FY2019 | 204 (17 accounts × 12 months) |
| `DimProduct` | one SKU | 667 |
| `DimAccount` | one account in the chart of accounts (3-level hierarchy) | 17 |
| `DimSalesTeam` | one salesperson | 40 (derived, distinct) |
| `DimDate` | one calendar day | 365 (calculated table) |

## Entity-relationship diagram

```mermaid
erDiagram
    DimDate ||--o{ FactRevenue : "Order Date"
    DimDate ||--o{ FactExpenses : "Period"
    DimProduct ||--o{ FactRevenue : "Product Key"
    DimSalesTeam ||--o{ FactRevenue : "Salesperson ID"
    DimAccount ||--o{ FactExpenses : "Account ID"

    FactRevenue {
        date Order_Date FK
        date Due_Date
        int Order_Number
        int Product_ID FK
        int Salesperson_ID FK
        string Salesperson
        string Supervisor
        string Team
        int Qty_Items
        decimal Unit_Price
        decimal Sales_Amount
    }
    FactExpenses {
        date Period FK
        string Account_ID FK
        string Account
        decimal Amount
    }
    DimProduct {
        string Product_Key PK
        string Product_ID_Text
        string Product
        string Group
        string Category
        string Supplier
        decimal Unit_Cost
    }
    DimAccount {
        string Account_ID PK
        string Detailed_Account
        string Subheader_ID
        string Subheader_Account
        string Header_ID
        string Header_Account
        int Sign
    }
    DimSalesTeam {
        int Salesperson_ID PK
        string Salesperson
        string Supervisor
        string Team
    }
    DimDate {
        date Date PK
        int Year
        int MonthNumber
        string MonthName
        string YearMonth
        int Quarter
    }
```

## Known source-data quirk that the model must handle

`Revenue.xlsx[Product ID]` is stored as a **bare integer** (e.g. `1019`),
while `Product.xlsx[Product ID]` is stored as an **alphanumeric SKU code**
(e.g. `"PS 111"`) where the trailing digits are the true join key and the
leading letters encode a legacy category flag (`PK` / `PS`). A naive merge
on `Product ID` silently returns zero matches. The model resolves this with
an explicit `Product Key` column, extracted from the numeric suffix, on
both sides — see `powerquery/build_product_key.m`. This is documented here
because it is the single most important fix required to make the model
work, and it is invisible unless you inspect both tables.

## Table roles

- **`FactRevenue`** — transactional grain, one row per order line. Never
  aggregated at load time; all rollups happen through DAX measures so the
  model supports drill-through to the order-line level (used by the
  decomposition tree page).
- **`FactExpenses`** — the source `Expenses.xlsx` stores 12 months as wide
  columns (`Jan/19` … `Dec/19`) with subtotal formula rows mixed into the
  detail rows. The model unpivots this into a long, additive fact table and
  drops the formula-derived subtotal rows (`2.03`, `2.04`, `2.05`), since
  those subtotals are recomputed by the `DimAccount` hierarchy at query
  time instead of being hard-coded.
- **`DimAccount`** — flattens the two-sheet chart of accounts
  (`Accounts` + `Header`) from `Accounts.xlsx` into a single denormalized
  dimension with a 3-level hierarchy: *Header → Subheader → Detailed
  Account*. A `Sign` column (+1 / −1) is derived from the account's
  position in the income statement so that expense and discount accounts
  net correctly against revenue in a single `[Net Income]` measure.
- **`DimSalesTeam`** — `Salesperson`, `Supervisor`, and `Team` are
  currently degenerate dimensions living inside `FactRevenue`. The model
  extracts them into a conformed dimension so that the same salesperson
  hierarchy can be reused across the Revenue, What-If, and drill-through
  pages without repeating string columns inside the fact table.
- **`DimDate`** — a standard calculated date table (`CALENDAR` in DAX),
  required for the time-intelligence measures (MoM growth, YTD) and to
  mark it as the model's official Date Table.

## Relationship cardinality & direction

All relationships are **one-to-many, single-direction** (dimension →
fact), which is the default and lowest-risk configuration in Power BI —
it avoids ambiguous filter paths and keeps every measure's filter context
predictable. No bidirectional or many-to-many relationships are used.
