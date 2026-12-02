import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Personal data a tax return needs. Kept in the device's secure storage only;
/// never written to the sheet or sent anywhere by this class.
class TaxProfile {
  final String jmbg;
  final String name;
  final String address;
  final String municipalityCode;
  final String phone;
  final String email;

  /// IBKR account ID (e.g. U1234567); names the statements a PPDG-3R return
  /// cites. Optional, so dividend returns don't need it.
  final String ibkrAccount;

  const TaxProfile({
    this.jmbg = '',
    this.name = '',
    this.address = '',
    this.municipalityCode = '',
    this.phone = '',
    this.email = '',
    this.ibkrAccount = '',
  });

  bool get isComplete =>
      RegExp(r'^\d{13}$').hasMatch(jmbg) &&
      RegExp(r'^\d{3}$').hasMatch(municipalityCode) &&
      [name, address, phone, email].every((value) => value.isNotEmpty);

  Map<String, String> toJson() => {
        'jmbg': jmbg,
        'name': name,
        'address': address,
        'municipalityCode': municipalityCode,
        'phone': phone,
        'email': email,
        'ibkrAccount': ibkrAccount,
      };

  factory TaxProfile.fromJson(Map<String, dynamic> json) {
    String value(String key) => json[key]?.toString() ?? '';
    return TaxProfile(
      jmbg: value('jmbg'),
      name: value('name'),
      address: value('address'),
      municipalityCode: value('municipalityCode'),
      phone: value('phone'),
      email: value('email'),
      ibkrAccount: value('ibkrAccount'),
    );
  }
}

class TaxProfileStore {
  static const _key = 'taxProfile';
  static const _storage = FlutterSecureStorage();

  /// An unreadable profile (e.g. restored from another device) counts as
  /// empty; it can be typed again.
  Future<TaxProfile> load() async {
    try {
      final text = await _storage.read(key: _key);
      if (text == null) return const TaxProfile();
      return TaxProfile.fromJson(jsonDecode(text) as Map<String, dynamic>);
    } catch (e) {
      debugPrint('TaxProfileStore: load failed: ${e.runtimeType}');
      return const TaxProfile();
    }
  }

  Future<void> save(TaxProfile profile) =>
      _storage.write(key: _key, value: jsonEncode(profile.toJson()));

  Future<void> clear() async {
    try {
      await _storage.delete(key: _key);
    } catch (e) {
      // Must not block signing out; nothing is stored without the plugin.
      debugPrint('TaxProfileStore: clear failed: ${e.runtimeType}');
    }
  }
}
