/// How a patient search reads what was typed, shared by every patient search.
///
/// Mirrors `sql/patient_match_rank.sql`, so a list filtered on the device
/// matches the same patients as one filtered by the server.
/// - "#12" or "ID 12": that ID only.
/// - A number starting with 0 or +: a phone, matched from its start.
/// - Up to 5 other digits: an ID, then phones ending in them (3+ digits).
/// - 6 or more digits: part of a phone.
/// - Letters: name words; every word must match.
/// Both phones are searched, however they were typed (spaces, +20, Arabic
/// digits). Arabic names match whichever way they are spelled (`foldArabic`).
library;

import 'arabic_text.dart';

const String _eastern = '٠١٢٣٤٥٦٧٨٩';
const String _persian = '۰۱۲۳۴۵۶۷۸۹';

final RegExp _nonDigit = RegExp(r'[^0-9]');
final RegExp _spaces = RegExp(r'\s+');
final RegExp _idOnly = RegExp(r'^(#|id) ?[0-9]{1,18}$');
final RegExp _numeric = RegExp(r'^[+0-9() .-]+$');
final RegExp _longDigits = RegExp(r'^[0-9]{3,}$');
final RegExp _leadingZeros = RegExp(r'^0+');

/// [text] with Arabic-Indic and Persian digits read as 0-9.
String westernDigits(String text) {
  final StringBuffer out = StringBuffer();
  for (final int rune in text.runes) {
    final String char = String.fromCharCode(rune);
    final int eastern = _eastern.indexOf(char);
    final int persian = _persian.indexOf(char);
    out.write(eastern >= 0 ? '$eastern' : (persian >= 0 ? '$persian' : char));
  }
  return out.toString();
}

/// Only the digits of [phone].
String phoneDigits(String? phone) => westernDigits(phone ?? '').replaceAll(_nonDigit, '');

/// The comparable part of a phone: no country code 20, no leading 0, so
/// "+20 101 234 5678" and "01012345678" give the same key.
String phoneKey(String? phone) {
  final String raw = westernDigits(phone ?? '').trim();
  String digits = phoneDigits(raw);
  if (digits.startsWith('00')) digits = digits.substring(2);
  final bool international = raw.startsWith('+') || raw.startsWith('00');
  if (digits.startsWith('20') && (international || digits.length >= 12)) {
    digits = digits.substring(2);
  }
  return digits.startsWith('0') ? digits.substring(1) : digits;
}

/// How well a patient matches [query]: lower is better, null for no match.
/// 0 ID, 2 phone exact, 3 phone start, 4 phone part, 5 phone ending,
/// 6 name starts with the query, 7 every word starts a name word, 8 name
/// contains every word. (1 is an old ID, found only by the server.)
int? patientMatchRank({
  required String query,
  required String name,
  required String phone,
  String? phone2,
  int? number,
}) {
  final String raw = foldArabic(westernDigits(query).replaceAll(_spaces, ' ').trim().toLowerCase());
  if (raw.isEmpty) return 0;
  final String digits = phoneDigits(raw);
  final String pk = phoneKey(phone);
  final String pk2 = phoneKey(phone2);
  if (_idOnly.hasMatch(raw)) return number == int.parse(digits) ? 0 : null;
  final bool numeric = _numeric.hasMatch(raw) && digits.isNotEmpty;
  final bool phoneLike = raw.startsWith('+') || raw.startsWith('0');
  if (numeric && !phoneLike && digits.length <= 5) {
    if (number == int.parse(digits)) return 0;
    if (digits.length >= 3 && (pk.endsWith(digits) || (pk2.isNotEmpty && pk2.endsWith(digits)))) {
      return 5;
    }
    return null;
  }
  if (numeric) {
    final String key = phoneKey(raw);
    if (key.isEmpty) return null;
    if (pk == key || pk2 == key) return 2;
    if (phoneLike && key.length >= 2 && (pk.startsWith(key) || pk2.startsWith(key))) return 3;
    if (key.length >= 6 && (pk.contains(key) || pk2.contains(key))) return 4;
    return null;
  }
  final String lowerName = foldArabic(name.replaceAll(_spaces, ' ').trim().toLowerCase());
  final List<String> words = raw.split(' ');
  bool phoneHas(String word) {
    final String part = word.replaceFirst(_leadingZeros, '');
    return pk.contains(part) || (pk2.isNotEmpty && pk2.contains(part));
  }

  for (final String word in words) {
    if (!lowerName.contains(word) && !(_longDigits.hasMatch(word) && phoneHas(word))) return null;
  }
  if (lowerName.startsWith(raw)) return 6;
  final List<String> parts = lowerName.split(_spaces);
  if (words.every((w) => parts.any((p) => p.startsWith(w)))) return 7;
  return 8;
}
