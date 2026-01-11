# Page Refactoring Checklist

For each page that needs refactoring:

1. **Remove bottom navigation**:
   - Remove `bottomNavigationBar` from Scaffold
   - Remove `_onNavBarTap` method
   - Change `Scaffold` to `Container` with proper background color

2. **Add Provider support**:
   - Import: `import 'package:provider/provider.dart';`
   - Import: `import '../providers/finance_data_provider.dart';`
   - Remove: Direct `GoogleSheetsService` usage
   - Use: `context.read<FinanceDataProvider>()` for one-time reads
   - Use: `context.watch<FinanceDataProvider>()` for reactive updates

3. **Remove redundant data loading**:
   - Remove `_loadData()` calls in `initState()`
   - Data is already loaded by MainNavigation
   - Use cached data from Provider

4. **Simplify navigation**:
   - Remove all `Navigator.push/pop` for main tabs
   - MainNavigation handles all tab switching

## Pages Status:
- [x] AnalyticsPage - DONE
- [ ] IncomesPage
- [ ] ExpensesPage
- [ ] LifeExpensesPage
- [ ] GoalsPage
- [ ] PortfolioPage
