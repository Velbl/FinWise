import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../services/google_drive_service.dart';
import '../services/tax/tax_profile.dart';

/// Asks for the taxpayer data and remembers it. Null when cancelled.
Future<TaxProfile?> askTaxProfile(BuildContext context) async {
  final store = TaxProfileStore();
  final current = await store.load();
  if (!context.mounted) return null;
  final profile = await showDialog<TaxProfile>(
    context: context,
    builder: (_) => _ProfileDialog(initial: current),
  );
  if (profile == null) return null;
  try {
    await store.save(profile);
  } catch (e) {
    // Without secure storage the data has to be typed next time.
    debugPrint('askTaxProfile: profile not saved: ${e.runtimeType}');
  }
  return profile;
}

class _ProfileDialog extends StatefulWidget {
  final TaxProfile initial;
  const _ProfileDialog({required this.initial});

  @override
  State<_ProfileDialog> createState() => _ProfileDialogState();
}

class _ProfileDialogState extends State<_ProfileDialog> {
  late final _jmbg = TextEditingController(text: widget.initial.jmbg);
  late final _name = TextEditingController(text: widget.initial.name);
  late final _address = TextEditingController(text: widget.initial.address);
  late final _city =
      TextEditingController(text: widget.initial.municipalityCode);
  late final _phone = TextEditingController(text: widget.initial.phone);
  late final _email = TextEditingController(text: widget.initial.email);
  late final _account = TextEditingController(text: widget.initial.ibkrAccount);
  bool _incomplete = false;

  @override
  void dispose() {
    for (final field in [
      _jmbg,
      _name,
      _address,
      _city,
      _phone,
      _email,
      _account,
    ]) {
      field.dispose();
    }
    super.dispose();
  }

  void _submit() {
    final profile = TaxProfile(
      jmbg: _jmbg.text.trim(),
      name: _name.text.trim(),
      address: _address.text.trim(),
      municipalityCode: _city.text.trim(),
      phone: _phone.text.trim(),
      email: _email.text.trim(),
      ibkrAccount: _account.text.trim().toUpperCase(),
    );
    if (!profile.isComplete) {
      setState(() => _incomplete = true);
      return;
    }
    Navigator.pop(context, profile);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    Widget field(TextEditingController controller, String label) => TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            labelText: label,
            labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
          ),
        );
    return AlertDialog(
      backgroundColor: const Color(0xFF1E2432),
      title: Text(t.taxProfile, style: const TextStyle(color: Colors.white)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              t.taxProfileNote(GoogleDriveService.taxFolder),
              style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 12),
            ),
            field(_jmbg, 'JMBG'),
            field(_name, t.taxName),
            field(_address, t.taxAddress),
            field(_city, t.taxCity),
            field(_phone, t.taxPhone),
            field(_account, t.taxIbkrAccount),
            field(_email, 'Email'),
            if (_incomplete)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  t.taxProfileIncomplete,
                  style:
                      const TextStyle(color: Color(0xFFFF6B6B), fontSize: 12),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(t.commonCancel),
        ),
        TextButton(onPressed: _submit, child: Text(t.commonContinue)),
      ],
    );
  }
}
