// ============================================================
// FactExpenses — build_fact_expenses.m
// Unpivots the wide monthly columns in Expenses.xlsx into a long,
// additive fact table and drops formula-derived subtotal rows so
// subtotals are always computed live via DimAccount, never hard-coded.
// ============================================================
let
    Source = Excel.Workbook(File.Contents("Expenses.xlsx"), null, true),
    Expenses_Table = Source{[Item="Expenses",Kind="Sheet"]}[Data],
    RemovedTop = Table.Skip(Expenses_Table, 7),
    Promoted = Table.PromoteHeaders(RemovedTop, [PromoteAllScalars=true]),
    RemovedTotalCol = Table.RemoveColumns(Promoted, {"Total"}),
    // Keep only detail-level accounts (3-segment IDs like 2.03.01);
    // the 2-segment rows (2.03, 2.04, 2.05) are pre-computed subtotals
    // in the source file and would double-count if summed alongside detail rows.
    DetailOnly = Table.SelectRows(RemovedTotalCol,
        each [Account ID] <> null and List.Count(Text.Split(Text.From([Account ID]), ".")) = 3),
    Unpivoted = Table.UnpivotOtherColumns(DetailOnly, {"Account ID", "Account"}, "MonthLabel", "Amount"),
    AddPeriod = Table.AddColumn(Unpivoted, "Period",
        each Date.FromText("01-" & Text.Replace([MonthLabel], "/", "-20")), type date),
    Typed = Table.TransformColumnTypes(AddPeriod, {{"Amount", type number}}),
    Reordered = Table.ReorderColumns(Typed, {"Period", "Account ID", "Account", "Amount"})
in
    Reordered
