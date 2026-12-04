import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../theme/fw_theme.dart';

/// On-screen numeric keypad with a fixed height, so the layout is the same on
/// every device and no system keyboard opens. Reports keys as accepted by
/// `applyAmountKey` ('0'-'9', '00', '.', 'back'); [onNext] is the big action
/// key.
class AmountNumpad extends StatelessWidget {
  static const double keyHeight = 52;
  static const double gap = 8;
  static const double height = keyHeight * 4 + gap * 3;

  final ValueChanged<String> onKey;
  final VoidCallback onNext;
  final bool nextEnabled;
  final String decimalSeparator;

  const AmountNumpad({
    super.key,
    required this.onKey,
    required this.onNext,
    this.nextEnabled = true,
    this.decimalSeparator = '.',
  });

  Widget _key(String label, String key, {String? semantics}) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: gap / 2),
        child: Semantics(
          label: semantics ?? label,
          button: true,
          excludeSemantics: true,
          child: Material(
            color: FwColors.surfaceHigh,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              key: ValueKey('numpad-$key'),
              borderRadius: BorderRadius.circular(12),
              onTap: () => onKey(key),
              child: Center(
                child: key == 'back'
                    ? const Icon(Icons.backspace_outlined, color: Colors.white)
                    : Text(label,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w500)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(List<Widget> children) => SizedBox(
        height: keyHeight,
        child: Row(children: children),
      );

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return SizedBox(
      height: height,
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Column(
              children: [
                _row([_key('1', '1'), _key('2', '2'), _key('3', '3')]),
                const SizedBox(height: gap),
                _row([_key('4', '4'), _key('5', '5'), _key('6', '6')]),
                const SizedBox(height: gap),
                _row([_key('7', '7'), _key('8', '8'), _key('9', '9')]),
                const SizedBox(height: gap),
                _row([
                  _key(decimalSeparator, '.'),
                  _key('0', '0'),
                  _key('00', '00'),
                ]),
              ],
            ),
          ),
          Expanded(
            child: Column(
              children: [
                _row([
                  _key('', 'back', semantics: t.addSpendingBackspace),
                ]),
                const SizedBox(height: gap),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: gap / 2),
                    child: SizedBox.expand(
                      child: FilledButton(
                        key: const ValueKey('numpad-next'),
                        onPressed: nextEnabled ? onNext : null,
                        style: FilledButton.styleFrom(
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          padding: EdgeInsets.zero,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.arrow_forward),
                            Text(t.addSpendingNext,
                                style: const TextStyle(fontSize: 12)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
