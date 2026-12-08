import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../utils/category_label.dart';
import '../models/spending_entry.dart';
import '../services/app_settings_service.dart';
import '../widgets/settings_button.dart';
import '../widgets/spending_entry_tile.dart';

/// Sort options for the per-category drill-down. Mirrors the root pages'
/// options (name → description, value → amount, date orders).
enum _EntrySort { newest, oldest, amountDesc, amountAsc, nameAsc, nameDesc }

/// Lists every actual expense in one category for the current month, with the
/// same sort options as the root Spending/Fixed pages. Reached by tapping a
/// category in the "By category" breakdown (F3).
class CategoryEntriesPage extends StatefulWidget {
  final String category;
  final Color accent;
  final List<SpendingEntry> entries;

  /// Optional per-entry delete. When null, rows are read-only.
  final Future<void> Function(SpendingEntry entry)? onDelete;

  /// Optional category change; returns true when the entry left this category.
  final Future<bool> Function(SpendingEntry entry)? onChangeCategory;

  const CategoryEntriesPage({
    super.key,
    required this.category,
    required this.accent,
    required this.entries,
    this.onDelete,
    this.onChangeCategory,
  });

  @override
  State<CategoryEntriesPage> createState() => _CategoryEntriesPageState();
}

class _CategoryEntriesPageState extends State<CategoryEntriesPage> {
  late List<SpendingEntry> _entries = List.of(widget.entries);
  _EntrySort _sort = _EntrySort.newest;

  List<SpendingEntry> get _sorted {
    final list = List<SpendingEntry>.from(_entries);
    switch (_sort) {
      case _EntrySort.newest:
        list.sort(compareNewestFirst);
        break;
      case _EntrySort.oldest:
        list.sort(compareOldestFirst);
        break;
      case _EntrySort.amountDesc:
        list.sort((a, b) => b.amount.compareTo(a.amount));
        break;
      case _EntrySort.amountAsc:
        list.sort((a, b) => a.amount.compareTo(b.amount));
        break;
      case _EntrySort.nameAsc:
        list.sort((a, b) =>
            a.description.toLowerCase().compareTo(b.description.toLowerCase()));
        break;
      case _EntrySort.nameDesc:
        list.sort((a, b) =>
            b.description.toLowerCase().compareTo(a.description.toLowerCase()));
        break;
    }
    return list;
  }

  double get _total => _entries.fold<double>(0, (sum, e) => sum + e.amount);

  Future<void> _delete(SpendingEntry entry) async {
    final onDelete = widget.onDelete;
    if (onDelete == null) return;
    setState(() => _entries = List.of(_entries)..remove(entry));
    await onDelete(entry);
  }

  Future<void> _changeCategory(SpendingEntry entry) async {
    final onChange = widget.onChangeCategory;
    if (onChange == null) return;
    final moved = await onChange(entry);
    if (moved && mounted) {
      setState(() => _entries = List.of(_entries)..remove(entry));
    }
  }

  void _showSortSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF1E2432),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _sortTile(
                AppLocalizations.of(context).sortNewest, _EntrySort.newest),
            _sortTile(
                AppLocalizations.of(context).sortOldest, _EntrySort.oldest),
            _sortTile(AppLocalizations.of(context).sortAmountDesc,
                _EntrySort.amountDesc),
            _sortTile(AppLocalizations.of(context).sortAmountAsc,
                _EntrySort.amountAsc),
            _sortTile(
                AppLocalizations.of(context).sortDescAsc, _EntrySort.nameAsc),
            _sortTile(
                AppLocalizations.of(context).sortDescDesc, _EntrySort.nameDesc),
          ],
        ),
      ),
    );
  }

  Widget _sortTile(String label, _EntrySort value) {
    final selected = _sort == value;
    return ListTile(
      title: Text(label,
          style: TextStyle(color: selected ? widget.accent : Colors.white)),
      trailing: selected ? Icon(Icons.check, color: widget.accent) : null,
      onTap: () {
        setState(() => _sort = value);
        Navigator.pop(context);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppSettingsService(),
      builder: (context, _) {
        final items = _sorted;
        return Scaffold(
          backgroundColor: const Color(0xFF14161F),
          appBar: AppBar(
            backgroundColor: const Color(0xFF1E2432),
            elevation: 0,
            title: Text(
                categoryLabel(AppLocalizations.of(context), widget.category),
                style: const TextStyle(color: Colors.white)),
            iconTheme: const IconThemeData(color: Colors.white),
            actions: [
              IconButton(
                icon: const Icon(Icons.sort),
                tooltip: AppLocalizations.of(context).commonSort,
                onPressed: _showSortSheet,
              ),
              const SettingsButton(),
            ],
          ),
          body: Column(
            children: [
              Container(
                margin: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E2432),
                  borderRadius: BorderRadius.circular(12),
                  border:
                      Border.all(color: widget.accent.withValues(alpha: 0.35)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                        AppLocalizations.of(context)
                            .catEntryCount(items.length),
                        style: const TextStyle(
                            color: Color(0xFF9CA3AF), fontSize: 13)),
                    Text(
                      AppSettingsService().formatCurrency(_total),
                      style: TextStyle(
                        color: widget.accent,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: items.isEmpty
                    ? Center(
                        child: Text(AppLocalizations.of(context).catNoEntries,
                            style: const TextStyle(color: Color(0xFF9CA3AF))),
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        children: [
                          for (final entry in items)
                            SpendingEntryTile(
                              entry: entry,
                              accent: widget.accent,
                              showCategory: false,
                              onTap: widget.onChangeCategory == null
                                  ? null
                                  : () => _changeCategory(entry),
                              onDelete: widget.onDelete == null
                                  ? null
                                  : () => _delete(entry),
                            ),
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
