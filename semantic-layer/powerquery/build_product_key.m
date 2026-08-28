// ============================================================
// DimProduct — build_product_key.m
// Resolves the ID-format mismatch between Revenue.xlsx and
// Product.xlsx (see star_schema.md, "Known source-data quirk").
// ============================================================
let
    Source = Excel.Workbook(File.Contents("Product.xlsx"), null, true),
    Product_Table = Source{[Item="Product",Kind="Sheet"]}[Data],
    Promoted = Table.PromoteHeaders(Product_Table, [PromoteAllScalars=true]),
    Typed = Table.TransformColumnTypes(Promoted, {
        {"Product ID", type text}, {"Product", type text},
        {"Group", type text}, {"Category", type text},
        {"Supplier", type text}, {"Unit Cost", type number}
    }),
    // Extract the numeric suffix ("PS 111" -> 111) to build the true join key.
    // The leading letters (PK / PS) are retained as a separate flag column
    // in case a future report needs to trace the legacy code.
    AddLegacyFlag = Table.AddColumn(Typed, "Legacy Code Prefix",
        each Text.Trim(Text.Select([#"Product ID"], {"A".."Z"})), type text),
    AddProductKey = Table.AddColumn(AddLegacyFlag, "Product Key",
        each Number.FromText(Text.Select([#"Product ID"], {"0".."9"})), Int64.Type),
    RemovedDupes = Table.Distinct(AddProductKey, {"Product Key"}),
    Reordered = Table.ReorderColumns(RemovedDupes,
        {"Product Key", "Product ID", "Legacy Code Prefix", "Product", "Group", "Category", "Supplier", "Unit Cost"})
in
    Reordered
