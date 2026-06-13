import 'package:flutter/material.dart';
import '../widgets/settings_button.dart';

/// A domain tab that hosts two co-equal peer views behind a Material 3
/// segmented toggle (e.g. Goals | Loans, Portfolio | Projection).
///
/// The two children are pages rendered in `embedded` mode: they keep their
/// own Scaffold (so FABs and SnackBars still work) but render no AppBar of
/// their own. This container owns the single header — the segmented control
/// plus the settings button — so there is exactly one top bar.
class SegmentedDomainPage extends StatefulWidget {
  final String leftLabel;
  final IconData leftIcon;
  final Widget left;
  final String rightLabel;
  final IconData rightIcon;
  final Widget right;
  final int initialIndex;

  const SegmentedDomainPage({
    super.key,
    required this.leftLabel,
    required this.leftIcon,
    required this.left,
    required this.rightLabel,
    required this.rightIcon,
    required this.right,
    this.initialIndex = 0,
  });

  @override
  State<SegmentedDomainPage> createState() => _SegmentedDomainPageState();
}

class _SegmentedDomainPageState extends State<SegmentedDomainPage> {
  late int _index = widget.initialIndex;

  static const _mint = Color(0xFF4ECDC4);
  static const _bar = Color(0xFF1E2432);
  static const _bg = Color(0xFF14161F);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bar,
        elevation: 0,
        titleSpacing: 12,
        title: SegmentedButton<int>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(
              value: 0,
              icon: Icon(widget.leftIcon, size: 18),
              label: Text(widget.leftLabel),
            ),
            ButtonSegment(
              value: 1,
              icon: Icon(widget.rightIcon, size: 18),
              label: Text(widget.rightLabel),
            ),
          ],
          selected: {_index},
          onSelectionChanged: (selection) =>
              setState(() => _index = selection.first),
          style: ButtonStyle(
            visualDensity: VisualDensity.compact,
            backgroundColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.selected)
                  ? _mint.withValues(alpha: 0.18)
                  : Colors.transparent,
            ),
            foregroundColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.selected)
                  ? _mint
                  : Colors.grey.shade400,
            ),
            side: WidgetStateProperty.all(
              const BorderSide(color: Color(0xFF3A3F50)),
            ),
          ),
        ),
        actions: const [SettingsButton()],
      ),
      body: IndexedStack(
        index: _index,
        children: [widget.left, widget.right],
      ),
    );
  }
}
