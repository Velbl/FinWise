import 'package:flutter/material.dart';
import '../widgets/settings_button.dart';

/// Implemented by the [State] of an embedded segment page so its page-specific
/// actions (sort, loan calculator, income editor, …) can be hoisted into the
/// shared [SegmentedDomainPage] header instead of floating in the body.
///
/// Return only *static* actions (ones that don't need to appear/disappear
/// reactively). Conditional controls like a "Save" button belong in the
/// page body (e.g. an unsaved-changes banner), not here.
abstract class SegmentActionHost {
  List<Widget> buildSegmentActions(BuildContext context);
}

/// A domain tab that hosts two co-equal peer views behind a Material 3
/// segmented toggle (e.g. Goals | Loans, Portfolio | Projection).
///
/// The two children are pages rendered in `embedded` mode: they keep their
/// own Scaffold (so FABs and SnackBars still work) but render no AppBar of
/// their own. This container owns the single header — the segmented control,
/// the active segment's actions, and the settings button — so there is
/// exactly one top bar and no floating in-body toolbars.
///
/// [leftKey]/[rightKey] must be the same [GlobalKey] set as the `key` of the
/// [left]/[right] page, so the container can resolve the active page's
/// [SegmentActionHost] for its header actions.
class SegmentedDomainPage extends StatefulWidget {
  final String leftLabel;
  final IconData leftIcon;
  final Widget left;
  final GlobalKey? leftKey;
  final String rightLabel;
  final IconData rightIcon;
  final Widget right;
  final GlobalKey? rightKey;

  /// Optional third segment, shown after [right] (e.g. Variable | Fixed | Loans).
  final String? thirdLabel;
  final IconData? thirdIcon;
  final Widget? third;
  final GlobalKey? thirdKey;
  final int initialIndex;

  /// Optional external control of the selected segment (see AppNav).
  final ValueNotifier<int>? segment;

  const SegmentedDomainPage({
    super.key,
    required this.leftLabel,
    required this.leftIcon,
    required this.left,
    this.leftKey,
    required this.rightLabel,
    required this.rightIcon,
    required this.right,
    this.rightKey,
    this.thirdLabel,
    this.thirdIcon,
    this.third,
    this.thirdKey,
    this.initialIndex = 0,
    this.segment,
  });

  @override
  State<SegmentedDomainPage> createState() => _SegmentedDomainPageState();
}

class _SegmentedDomainPageState extends State<SegmentedDomainPage> {
  late int _index = widget.segment?.value ?? widget.initialIndex;

  void _onExternalSegment() {
    final v = widget.segment!.value;
    if (v != _index && mounted) setState(() => _index = v);
  }

  @override
  void dispose() {
    widget.segment?.removeListener(_onExternalSegment);
    super.dispose();
  }

  static const _mint = Color(0xFF4ECDC4);
  static const _bar = Color(0xFF1E2432);
  static const _bg = Color(0xFF14161F);

  @override
  void initState() {
    super.initState();
    widget.segment?.addListener(_onExternalSegment);
    // The embedded children mount after this widget's first build, so their
    // SegmentActionHost states aren't resolvable yet — rebuild once they are
    // so the header actions appear.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  List<Widget> _activeActions() {
    final key = _index == 0
        ? widget.leftKey
        : _index == 1
            ? widget.rightKey
            : widget.thirdKey;
    final Object? host = key?.currentState;
    if (host is SegmentActionHost) {
      return host.buildSegmentActions(context);
    }
    return const [];
  }

  /// One fixed size for every segment, so the labels look equal; they never wrap.
  Widget _label(String text) => Text(
        text,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.fade,
        style: const TextStyle(fontSize: 13),
      );

  @override
  Widget build(BuildContext context) {
    final actions = _activeActions();
    // Icons would leave no room for the labels on a phone.
    final showIcons = actions.length < 2 && widget.third == null ||
        MediaQuery.of(context).size.width >= 480;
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
              icon: showIcons ? Icon(widget.leftIcon, size: 18) : null,
              label: _label(widget.leftLabel),
            ),
            ButtonSegment(
              value: 1,
              icon: showIcons ? Icon(widget.rightIcon, size: 18) : null,
              label: _label(widget.rightLabel),
            ),
            if (widget.third != null)
              ButtonSegment(
                value: 2,
                icon: showIcons && widget.thirdIcon != null
                    ? Icon(widget.thirdIcon, size: 18)
                    : null,
                label: _label(widget.thirdLabel ?? ''),
              ),
          ],
          selected: {_index},
          onSelectionChanged: (selection) {
            setState(() => _index = selection.first);
            widget.segment?.value = _index;
          },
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
        actions: [
          ...actions,
          const SettingsButton(),
        ],
      ),
      body: IndexedStack(
        index: _index,
        children: [
          widget.left,
          widget.right,
          if (widget.third != null) widget.third!
        ],
      ),
    );
  }
}
