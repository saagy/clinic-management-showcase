import 'dart:convert';
import 'dart:io';

import 'package:clinic_showcase/clinic_showcase.dart';
import 'package:test/test.dart';

void main() {
  group('patientMatchRank', () {
    // The database runs the same file: sql/patient_match_rank.test.mjs.
    final List<Map<String, dynamic>> cases =
        (jsonDecode(File('cases/patient_search.json').readAsStringSync()) as List<dynamic>)
            .cast<Map<String, dynamic>>();

    for (final Map<String, dynamic> c in cases) {
      test('"${c['query']}" against ${c['name']} gives ${c['rank']}', () {
        expect(
          patientMatchRank(
            query: c['query'] as String,
            name: c['name'] as String,
            phone: c['phone'] as String,
            phone2: c['phone2'] as String?,
            number: c['number'] as int?,
          ),
          c['rank'],
        );
      });
    }
  });

  group('phoneKey', () {
    test('reads every way a phone is written as one key', () {
      for (final String phone in [
        '01012345678',
        '010 1234 5678',
        '+20 101 234 5678',
        '00201012345678',
        '٠١٠١٢٣٤٥٦٧٨',
      ]) {
        expect(phoneKey(phone), '1012345678', reason: phone);
      }
      expect(phoneKey(null), '');
    });

    test('a short number starting with 20 keeps its digits', () {
      expect(phoneKey('2012'), '2012');
    });
  });
}
