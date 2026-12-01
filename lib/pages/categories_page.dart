import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../providers/finance_data_provider.dart';
import '../services/app_settings_service.dart';
import '../services/domain/categories_service.dart';
import '../services/finance_repository.dart';

/// Add, rename and delete spending and fixed-expense categories.
class CategoriesPage extends StatefulWidget {
  final CategoryKind initialKind;

  const CategoriesPage({super.key, required this.initialKind});

  @override
  State<CategoriesPage> createState() => _CategoriesPageState();
}

class _CategoriesPageState extends State<CategoriesPage> {
  static const _bg = Color(0xFF14161F);
  static const _card = Color(0xFF1E2432);
  static const _mint = Color(0xFF4ECDC4);
  static const _red = Color(0xFFFF6B6B);
  static const _muted = Color(0xFF9CA3AF);

  final FinanceRepository _repository = FinanceRepository();

  late CategoryKind _kind = widget.initialKind;
  List<String>? _categories;
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final kind = _kind;
    setState(() => _loading = true);
    final categories = await _repository.fetchCategories(kind);
    if (!mounted || kind != _kind) return;
    setState(() {
      _categories = categories;
      _loading = false;
    });
  }

  String _problemText(CategoryProblem problem) {
    final t = AppLocalizations.of(context);
    switch (problem) {
      case CategoryProblem.empty:
      case CategoryProblem.invalid:
        return t.categoryInvalid;
      case CategoryProblem.duplicate:
        return t.categoryDuplicate;
      case CategoryProblem.full:
        return t.categoryFull;
      case CategoryProblem.missing:
        return t.categoryMissing;
      case CategoryProblem.failed:
        return t.categoryFailed;
    }
  }

  Future<void> _run(Future<CategoryProblem?> Function() change) async {
    final messenger = ScaffoldMessenger.of(context);
    final provider = context.read<FinanceDataProvider>();
    final kind = _kind;
    setState(() => _busy = true);
    final problem = await change();
    if (problem == null) {
      if (kind == CategoryKind.spending) {
        provider.invalidateLifeExpenses();
        provider.loadLifeExpensesTable(forceRefresh: true);
      } else {
        provider.invalidateFixedExpenses();
        provider.loadFixedExpenses(forceRefresh: true);
      }
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (problem != null) {
      messenger.showSnackBar(SnackBar(
        content: Text(_problemText(problem)),
        backgroundColor: _red,
      ));
    }
    await _load();
  }

  Future<void> _add() async {
    final name = await _askName(AppLocalizations.of(context).categoryAdd, '');
    if (name == null) return;
    await _run(() => _repository.addCategory(_kind, name));
  }

  Future<void> _rename(String category) async {
    final name =
        await _askName(AppLocalizations.of(context).categoryRename, category);
    if (name == null || name == category) return;
    await _run(() => _repository.renameCategory(_kind, category, name));
  }

  Future<String?> _askName(String title, String initial) => showDialog<String>(
        context: context,
        builder: (_) => _NameDialog(title: title, initial: initial),
      );

  Future<void> _delete(String category) async {
    final kind = _kind;
    setState(() => _busy = true);
    final usage = await _repository.categoryUsage(kind, category);
    if (!mounted) return;
    setState(() => _busy = false);
    final t = AppLocalizations.of(context);
    if (usage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.categoryFailed), backgroundColor: _red),
      );
      return;
    }
    final choice = await showDialog<_DeleteChoice>(
      context: context,
      builder: (_) => _DeleteDialog(
        kind: kind,
        category: category,
        usage: usage,
        others: [
          for (final c in _categories ?? const <String>[])
            if (!sameCategory(c, category)) c,
        ],
      ),
    );
    if (choice == null) return;
    await _run(() =>
        _repository.deleteCategory(kind, category, moveTo: choice.moveTo));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final categories = _categories;
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _card,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          t.categoriesTitle,
          style: const TextStyle(color: Colors.white, fontSize: 20),
        ),
      ),
      floatingActionButton: categories == null || _loading || _busy
          ? null
          : FloatingActionButton(
              backgroundColor: _mint,
              foregroundColor: _bg,
              tooltip: t.categoryAdd,
              onPressed: _add,
              child: const Icon(Icons.add),
            ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: SegmentedButton<CategoryKind>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: CategoryKind.spending,
                  label: Text(t.categoriesSpending),
                ),
                ButtonSegment(
                  value: CategoryKind.fixed,
                  label: Text(t.categoriesFixed),
                ),
              ],
              selected: {_kind},
              onSelectionChanged: _busy
                  ? null
                  : (selection) {
                      _kind = selection.first;
                      _load();
                    },
              style: ButtonStyle(
                foregroundColor: WidgetStateProperty.resolveWith(
                  (states) => states.contains(WidgetState.selected)
                      ? _mint
                      : _muted,
                ),
                backgroundColor: WidgetStateProperty.resolveWith(
                  (states) => states.contains(WidgetState.selected)
                      ? _mint.withValues(alpha: 0.18)
                      : Colors.transparent,
                ),
              ),
            ),
          ),
          if (_busy) const LinearProgressIndicator(color: _mint),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: _mint))
                : categories == null
                    ? _buildError(t)
                    : _buildList(t, categories),
          ),
        ],
      ),
    );
  }

  Widget _buildError(AppLocalizations t) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(t.categoryFailed, style: const TextStyle(color: _red)),
            TextButton(onPressed: _load, child: Text(t.commonRetry)),
          ],
        ),
      );

  Widget _buildList(AppLocalizations t, List<String> categories) {
    if (categories.isEmpty) {
      return Center(
        child: Text(t.categoriesEmpty, style: const TextStyle(color: _muted)),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
      itemCount: categories.length,
      itemBuilder: (context, index) {
        final category = categories[index];
        return Card(
          color: _card,
          child: ListTile(
            title: Text(category, style: const TextStyle(color: Colors.white)),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit, color: _mint, size: 20),
                  tooltip: t.categoryRename,
                  onPressed: _busy ? null : () => _rename(category),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline,
                      color: _red, size: 20),
                  tooltip: t.commonDelete,
                  onPressed: _busy ? null : () => _delete(category),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _NameDialog extends StatefulWidget {
  final String title;
  final String initial;
  const _NameDialog({required this.title, required this.initial});

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isNotEmpty) Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return AlertDialog(
      backgroundColor: const Color(0xFF1E2432),
      title: Text(widget.title, style: const TextStyle(color: Colors.white)),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 40,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          labelText: t.categoryName,
          labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
          counterStyle: const TextStyle(color: Color(0xFF9CA3AF)),
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(t.commonCancel),
        ),
        TextButton(onPressed: _submit, child: Text(t.commonSave)),
      ],
    );
  }
}

class _DeleteChoice {
  final String? moveTo;
  const _DeleteChoice(this.moveTo);
}

class _DeleteDialog extends StatefulWidget {
  final CategoryKind kind;
  final String category;
  final CategoryUsage usage;
  final List<String> others;
  const _DeleteDialog({
    required this.kind,
    required this.category,
    required this.usage,
    required this.others,
  });

  @override
  State<_DeleteDialog> createState() => _DeleteDialogState();
}

class _DeleteDialogState extends State<_DeleteDialog> {
  String? _moveTo;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final usage = widget.usage;
    final amount = AppSettingsService().formatCurrency(usage.amount);
    final spending = widget.kind == CategoryKind.spending;
    final String body;
    if (usage.rows == 0) {
      body = t.categoryDeleteUnused;
    } else if (spending) {
      body = t.categoryDeleteEntries(usage.rows, amount);
    } else {
      body = t.categoryDeleteFixed(amount);
    }
    return AlertDialog(
      backgroundColor: const Color(0xFF1E2432),
      title: Text(
        t.categoryDeleteTitle(widget.category),
        style: const TextStyle(color: Colors.white, fontSize: 18),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(body, style: const TextStyle(color: Colors.white70)),
          if (spending && usage.rows > 0) ...[
            const SizedBox(height: 16),
            DropdownButtonFormField<String?>(
              initialValue: _moveTo,
              isExpanded: true,
              dropdownColor: const Color(0xFF1E2432),
              style: const TextStyle(color: Colors.white),
              items: [
                DropdownMenuItem<String?>(
                  value: null,
                  child: Text(t.categoryKeepName),
                ),
                for (final other in widget.others)
                  DropdownMenuItem<String?>(
                    value: other,
                    child: Text(t.categoryMoveTo(other)),
                  ),
              ],
              onChanged: (value) => setState(() => _moveTo = value),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(t.commonCancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _DeleteChoice(_moveTo)),
          child: Text(
            t.commonDelete,
            style: const TextStyle(color: Color(0xFFFF6B6B)),
          ),
        ),
      ],
    );
  }
}
