# App redesign proposal (issue #37)

Status: **discussion draft**. Nothing here is implemented. The interactive MVP is
[`mvp.html`](mvp.html) (open it in a browser; it has no dependencies and no real data).

## 1. What the app looks like today

| Tab | Content | Nature |
|---|---|---|
| Home | control-room tiles | overview |
| Spending | Spending Log \| Fixed Expenses | **outflow** (daily + config) |
| Budget | Plan \| Trends | **configuration** + analytics |
| Goals | Goals \| Loans | planning + **debt** |
| Invest | Portfolio \| Projection | investing |

Findings:

1. **Assets have no UI.** `Net Worth.Assets` (col E) is a single typed number with no editor, so net worth can't reflect a flat, car or cash holdings.
2. **Income has no tab.** It is one number (`Settings_MonthlyIncome`) plus the `incomes_page` pushed from elsewhere. Several incomes (salary, freelance, rent, dividends) are not modeled.
3. **A rarely used page owns a tab.** Budget (percent split) is configuration, as the issue says, yet it takes a primary tab. Fixed Expenses is also configuration, but it sits beside the daily Spending Log.
4. **Debt is hidden inside "Goals"**, and Loans have no interest rate (removed in template 2026.7.0), so the real cost of a mortgage can't be computed.
5. **Tabs are grouped by sheet, not by user intent.** The user's questions are: what came in, what went out, what do I own, what do I owe, what is growing.

## 2. Proposed information architecture

Tabs follow the money flow, with Home in the middle as the issue suggests.

```mermaid
flowchart LR
    subgraph Tabs
      I[Income]:::in --> O[Outcome]:::out --> H((Home)):::home --> A[Assets & Debts]:::ast --> V[Investments]:::inv
    end
    classDef in fill:#1f6f54,color:#fff
    classDef out fill:#8a2c2c,color:#fff
    classDef home fill:#2a3142,color:#fff
    classDef ast fill:#2c5a8a,color:#fff
    classDef inv fill:#6a4a8a,color:#fff
```

| Tab | Segments | Moves here from |
|---|---|---|
| **Income** | Sources \| History | `incomes_page`, `Settings_MonthlyIncome` |
| **Outcome** | Log \| Fixed \| Categories | Spending tab, Categories page |
| **Home** | net worth, month status, alerts, goals | Home (unchanged idea) |
| **Assets** | Assets \| Debts (\| Goals) | new Assets UI, Loans, Goals |
| **Invest** | Portfolio \| Projection \| Tax | Invest tab (kept as is) |

Budget (savings %, investments %) and Trends move out of the tab bar: **Plan** becomes a Home card ("Plan this month") and a Settings page, Trends become a Home drill-down. Both stay reachable, but stop costing a tab.

```mermaid
flowchart TD
    Home --> NW[Net worth breakdown]
    Home --> Plan[Plan / Budget settings]
    Home --> Trends
    Home --> Close[Close month]
    Assets --> AssetDetail[Asset detail + value history]
    Debts --> LoanDetail[Debt detail + P&L]
    LoanDetail --> Link[Linked asset]
    AssetDetail --> Link
```

### Decision 1: five tabs, which five?

| Option | Tabs | Pros | Cons |
|---|---|---|---|
| **A (recommended)** | Income, Outcome, **Home**, Assets, Invest | matches the issue; one meaning per tab; Home in the middle | Goals move under Assets or Home |
| B | Home, Cash flow (income+outcome), Assets, Invest, More | fewer tabs, income/outcome seen together | "Cash flow" is abstract; More is a junk drawer |
| C | keep today's tabs, add Assets in Goals | smallest change | doesn't fix the structure problem |

Question: should Goals live under Assets (they are savings targets) or on Home (they are a progress view)? Recommended: **Home card + detail under Assets**.

## 3. Multiple incomes

Today: one monthly number. Proposal: an **Income sources** table.

| Column | Meaning |
|---|---|
| Name | Salary, Freelance, Rent... |
| Type | Recurring \| One-off |
| Amount | EUR |
| Day / month | when it arrives (recurring), or date (one-off) |
| Active from / to | stop dates without losing history |

Sheet side: new `Income` sheet with `Income_Table` (and a `Settings_MonthlyIncome` that becomes a formula = sum of active recurring sources, so the live open month, the Budget and the month close keep working unchanged). This is a **template change** (new template version, in-place upgrade in `SheetUpgradeService`, schema doc update); `Net Worth.Income` stays a single number per month.

Decision 2, how are one-off or irregular incomes recorded?

| Option | Description | Notes |
|---|---|---|
| **A (recommended)** | Income log like Spending Log (dated entries) plus recurring sources that auto-post at month close | symmetrical with spending; supports bonuses |
| B | Only recurring sources | simple, but freelance income is irregular |
| C | Only a monthly total per source, edited by hand | simplest, no history per payment |

## 4. Assets (the missing feature)

New `Assets` table: Name, Type (cash, property, vehicle, other), Current value, Value date, Linked debt (optional), plus a value history (one row per update) so net worth history can be rebuilt. `Net Worth.Assets` of the open month becomes the sum of current values (a live formula like Savings), and month close freezes it.

Decision 3: should the app edit Savings as an asset too?
- **A (recommended):** no. Savings stays derived from cash flow (current engine); Assets are "everything else".
- B: Savings becomes an asset row, which is more uniform but breaks the cash-flow derivation the current schema relies on.

## 5. Mortgage: asset, liability or both?

**Recommended: both, as two linked records.** The apartment is an *asset* at market value; the mortgage is a *debt* at outstanding principal. Neither is netted away, because they change independently (price moves, principal falls).

```mermaid
flowchart LR
    Apt[Asset: Apartment\nmarket value] -- linked --> Mort[Debt: Mortgage\noutstanding principal]
    Apt --> Equity[Equity = value - principal]
    Mort --> Equity
    Equity --> NW[Net worth]
```

Net worth question. Today (template 2026.6.1) Net Worth = Savings + Portfolio + Assets and Loans are only listed. With a property asset, **not subtracting the mortgage would overstate net worth by the whole debt**. So this redesign needs the choice below.

Decision 4:

| Option | Net worth | Notes |
|---|---|---|
| **A (recommended)** | Assets − Debts, with debts always subtracted | correct accounting; reverses the 2026.6.1 choice, which only made sense while there were no real assets |
| B | Subtract only debts that are linked to an asset (net asset = equity) | unlinked consumer loans stay informational |
| C | Keep as is, show equity separately | net worth overstated; not recommended |

### "How much am I actually in profit or loss on the mortgage right now?"

Two different numbers, both useful:

1. **Equity now** = market value − outstanding principal. (What I'd own on paper.)
2. **Real profit/loss if I sold today** = what I'd receive − everything I paid in:

```
Proceeds      = market value − selling costs (agent, tax) − outstanding principal
Cash paid in  = down payment + purchase costs + all installments paid (principal + interest)
P/L           = Proceeds − (cash paid in − principal repaid)   ... equivalent form below
P/L           = (market value − purchase price) − interest paid − purchase costs − selling costs
```

So interest is the "cost of holding" and appreciation is the gain. The app also shows **break-even value** (the market price at which P/L = 0) and **monthly carry** (installment vs. rent you'd otherwise pay, optional).

Needed inputs per debt: interest rate (we removed it in 2026.7.0; this brings it back as an **optional** field on a *mortgage* type), purchase price and costs, down payment, start date, and a payment history (installments are already tracked as `totalPaymentsMade`; interest paid is derived from rate and amortization with the existing `LoanCalculator`, or typed from the bank statement for accuracy).

Decision 5, how precise should interest be?
| Option | Description |
|---|---|
| **A (recommended)** | Computed from rate with the amortization engine, user can override "interest paid so far" |
| B | Typed only from bank statements |
| C | Ignore interest, show equity only |

Decision 6, variable rates: record rate changes as dated rows (accurate), or one current rate (simple, MVP)?

## 6. Proposed sheet changes (summary, for later)

| Change | Template impact |
|---|---|
| New `Income` sheet (+ `Income_Table`, log) | new sheet, in-place upgrade |
| New `Assets` sheet (+ value history) | new sheet, in-place upgrade |
| `Loans`: type, rate, linked asset, purchase price/costs | new columns; `Loans!G2:G21` hardcode in Net Worth to be revisited |
| `Net Worth`: Assets live formula, Loans subtracted | template + `LiveMonth` + migration of closed months (re-derive or leave frozen) |
| Budget / Fixed Expenses | unchanged (moved in the UI only) |

Per CLAUDE.md: bump `templateVersion`, raise `minTemplateVersion`, extend `buildUpgradePlan`, update `sheet_schema.dart` and the schema doc in the same commit. None of this is done yet.

## 7. Suggested phases

1. **UI regrouping only** (no schema change): new tab bar, Budget/Trends to Home drill-downs. Low risk.
2. **Assets** sheet + UI, Net Worth Assets becomes live.
3. **Multiple incomes** sheet + UI.
4. **Debt P&L** (mortgage type, linked asset, rate), net worth now subtracts debts.
5. Polish: onboarding for the new tabs, EN/SR strings.

## 8. Open questions for you

1. Tab set A, B or C (section 2)? Where should Goals live?
2. Income: one-offs as a log (option A) or recurring only?
3. Net worth: always subtract debts (option A)?
4. Is interest typed, computed, or both? Variable-rate history needed in v1?
5. Selling costs: a flat percent setting per asset, or typed per sale scenario?
6. Other asset types to special-case: vehicles (depreciation), foreign currency cash, crypto (belongs in Invest?)?
7. Should the existing Fixed Expenses "Loan payments (auto)" row keep working when a mortgage becomes a first-class debt?
