// ============================================================
// DimAccount — build_dim_account.m
// Flattens Accounts.xlsx's two sheets (Accounts + Header) into one
// denormalized, hierarchy-ready dimension with a sign convention
// so revenue and expense accounts can net together in one measure.
// ============================================================
let
    Source = Excel.Workbook(File.Contents("Accounts.xlsx"), null, true),
    Accounts = Source{[Item="Accounts",Kind="Sheet"]}[Data],
    AccountsP = Table.PromoteHeaders(Accounts, [PromoteAllScalars=true]),
    Header = Source{[Item="Header",Kind="Sheet"]}[Data],
    HeaderP = Table.PromoteHeaders(Header, [PromoteAllScalars=true]),
    Merged = Table.NestedJoin(AccountsP, {"HeaderID"}, HeaderP, {"HeaderID"}, "HeaderInfo", JoinKind.LeftOuter),
    Expanded = Table.ExpandTableColumn(Merged, "HeaderInfo", {"Header Account"}, {"Header Account"}),
    // Revenue-side headers (0.001 GROSS REVENUE) carry a positive sign;
    // discount and expense headers (0.002, 0.004, 0.006, 0.008) carry a
    // negative sign, matching the account's role in the income statement.
    AddSign = Table.AddColumn(Expanded, "Sign", each
        if [HeaderID] = "0.001" then 1 else -1, Int64.Type),
    Renamed = Table.RenameColumns(AddSign, {{"AccountID", "Account ID"}})
in
    Renamed
