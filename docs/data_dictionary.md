# Data Dictionary

Source files live in `/data/raw`. All are FY2019, single-currency, single-legal-entity.

## Revenue.xlsx — sheet `Revenue`

Transactional sales register. Grain: one row per order line. 146,151 rows.
Report header occupies rows 1–4; real data starts at row 5.

| Column | Type | Description |
|---|---|---|
| `Order Date` | date | Date the order was placed |
| `Due Date` | date | Payment/fulfillment due date |
| `Order Number` | integer | Order identifier. One order can span multiple lines |
| `Product ID` | integer | **Numeric join key**, not the SKU code — see the note below |
| `Salesperson ID` | integer | Internal rep ID |
| `Salesperson` | text | Rep name |
| `Supervisor` | text | Rep's direct manager |
| `Team` | text | `Retail`, `Wholesales`, or `Online` |
| `Qty Items` | integer | Units sold on this line |
| `Unit Price` | decimal | Price per unit on this line |
| `Sales Amount` | decimal | `Qty Items × Unit Price`, pre-computed in-sheet |

## Product.xlsx — sheet `Product`

Product master. Grain: one row per SKU. 667 rows.

| Column | Type | Description |
|---|---|---|
| `Product ID` | text | SKU code, e.g. `"PS 111"`. The leading letters (`PK`/`PS`) are a legacy category flag; the trailing digits are the same integer used in `Revenue.xlsx[Product ID]` |
| `Product` | text | Display name, e.g. `"Product 111"` |
| `Group` | text | Product group (23 distinct values, e.g. `Wheat Flours`, `Oils`) |
| `Category` | text | Top-level category: `Food` or `Drinks` |
| `Supplier` | text | One of 5 suppliers |
| `Unit Cost` | decimal | Standard unit cost, used to derive COGS |

> **Join note:** `Revenue.xlsx[Product ID]` (integer) and
> `Product.xlsx[Product ID]` (text SKU) do not match directly. The
> semantic layer resolves this with a derived `Product Key` — see
> `semantic-layer/star_schema.md` and `powerquery/build_product_key.m`.

## Accounts.xlsx — sheets `Accounts` and `Header`

Chart of accounts for the income statement. 17 detail accounts rolling
into 9 header lines.

**`Accounts` sheet**

| Column | Type | Description |
|---|---|---|
| `AccountID` | text | Detail account code, e.g. `2.03.01` |
| `Detailed Account` | text | Account name, e.g. `Pro labore` |
| `SubheaderID` | text | Mid-level rollup code, e.g. `2.03` |
| `Subheader Account` | text | Mid-level rollup name, e.g. `LABOR EXPENSES` |
| `HeaderID` | text | Top-level rollup code, e.g. `0.006` |

**`Header` sheet**

| Column | Type | Description |
|---|---|---|
| `HeaderID` | text | Top-level rollup code |
| `Header Account` | text | e.g. `GROSS REVENUE`, `(-) Operating Expenses`, `NET INCOME` |
| `Subtotal` | 0/1 flag | Marks lines that are subtotal rows in the P&L layout |

## Expenses.xlsx — sheet `Expenses`

Monthly operating-expense actuals for FY2019, wide format. Report
header/title occupies rows 1–7; real data starts at row 8.

| Column | Type | Description |
|---|---|---|
| `Account ID` | text | Matches `Accounts.xlsx[AccountID]` (detail rows) or `SubheaderID` (subtotal rows) |
| `Account` | text | Account name |
| `Jan/19` … `Dec/19` | decimal | Monthly actuals. **Subtotal rows contain Excel `SUM()` formulas over the detail rows directly below them** — flattening this file with a naive read tool will pull in formula strings, not values |
| `Total` | decimal/formula | Row total, also formula-derived |

The semantic layer keeps only the 3-segment (`X.XX.XX`) detail rows and
recomputes every subtotal live via `DimAccount`, so the model never
depends on Excel-side formulas.

## media/dashboard-walkthrough.mp4

Screen-recorded walkthrough of the live `.pbix` report — cross-filtering,
drill-through, and the What-If slicer in action.
