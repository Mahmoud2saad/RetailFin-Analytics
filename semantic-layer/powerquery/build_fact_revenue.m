// ============================================================
// FactRevenue — build_fact_revenue.m
// Loads Revenue.xlsx and derives the matching integer Product Key
// so it can relate 1:* to DimProduct[Product Key].
// ============================================================
let
    Source = Excel.Workbook(File.Contents("Revenue.xlsx"), null, true),
    Revenue_Table = Source{[Item="Revenue",Kind="Sheet"]}[Data],
    // First 4 rows are a report title / blank rows in the source workbook
    RemovedTop = Table.Skip(Revenue_Table, 4),
    Promoted = Table.PromoteHeaders(RemovedTop, [PromoteAllScalars=true]),
    Typed = Table.TransformColumnTypes(Promoted, {
        {"Order Date", type date}, {"Due Date", type date},
        {"Order Number", Int64.Type}, {"Product ID", Int64.Type},
        {"Salesperson ID", Int64.Type}, {"Salesperson", type text},
        {"Supervisor", type text}, {"Team", type text},
        {"Qty Items", Int64.Type}, {"Unit Price", type number},
        {"Sales Amount", type number}
    }),
    RemovedBlankRows = Table.SelectRows(Typed, each [Order Date] <> null),
    RenamedKey = Table.RenameColumns(RemovedBlankRows, {{"Product ID", "Product Key"}})
in
    RenamedKey
