import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:turnkey_api_key_stamper/src/mldsa/mldsa44.dart' as mldsa;

// Third-party ML-DSA-44 verify vectors, copied unchanged from mono's
// src/rust/user/src/fixtures (sources in test/fixtures/README.md). Cases with
// a non-empty context are skipped because verify always uses an empty context.

dynamic _load(String name) =>
    jsonDecode(File('test/fixtures/$name.json').readAsStringSync());

Uint8List _hex(String s) {
  if (s.length.isOdd) throw FormatException('odd-length hex', s);
  final out = Uint8List(s.length ~/ 2);
  for (var i = 0; i < out.length; i++) {
    out[i] = int.parse(s.substring(i * 2, i * 2 + 2), radix: 16);
  }
  return out;
}

void main() {
  test('NIST ACVP vectors', () {
    final cases = (_load('ml_dsa_44_nist_vectors') as List).cast<Map>();
    var checked = 0;
    for (final c in cases.where((c) => (c['context'] as String).isEmpty)) {
      final ok = mldsa.verify(
        _hex(c['signature']),
        message: _hex(c['message']),
        publicKey: _hex(c['pk']),
      );
      expect(ok, c['testPassed'], reason: 'NIST tcId ${c['tcId']}');
      checked++;
    }
    expect(checked, 8);
  });

  test('Wycheproof vectors', () {
    final file = _load('ml_dsa_44_wycheproof_verify') as Map;
    var checked = 0;
    for (final group in (file['testGroups'] as List).cast<Map>()) {
      final pk = _hex(group['publicKey']);
      for (final t in (group['tests'] as List).cast<Map>()) {
        if (((t['ctx'] as String?) ?? '').isNotEmpty) continue;
        final ok = mldsa.verify(
          _hex(t['sig']),
          message: _hex(t['msg']),
          publicKey: pk,
        );
        expect(
          ok,
          t['result'] == 'valid',
          reason: 'Wycheproof tcId ${t['tcId']}: ${t['comment']}',
        );
        checked++;
      }
    }
    expect(checked, 173);
  });
}
