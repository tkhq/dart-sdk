import 'dart:convert';

import 'package:pqcrypto/pqcrypto.dart';
import 'package:test/test.dart';
import 'package:turnkey_crypto/src/mldsa.dart';
import 'package:turnkey_encoding/turnkey_encoding.dart';

void main() {
  test(
      'generateMlDsa44KeyPair returns a seed and the public key derived from it',
      () {
    final keyPair = generateMlDsa44KeyPair();
    final seed = uint8ArrayFromHexString(keyPair.privateKey);
    final publicKey = uint8ArrayFromHexString(keyPair.publicKey);

    expect(seed.length, 32);
    expect(publicKey.length, 1312);

    final (derivedPublicKey, secretKey) =
        MlDsa.generateKeyPairSeeded(DilithiumParams.mlDsa44, seed);
    expect(uint8ArrayToHexString(derivedPublicKey), keyPair.publicKey);

    final message = utf8.encode('hello from TKHQ!');
    final signature = MlDsa.sign(secretKey, message, DilithiumParams.mlDsa44);
    expect(
      MlDsa.verify(publicKey, message, signature, DilithiumParams.mlDsa44),
      isTrue,
    );
  });

  test('generateMlDsa44KeyPair returns a new key each time', () {
    final first = generateMlDsa44KeyPair();
    final second = generateMlDsa44KeyPair();

    expect(first.privateKey, isNot(second.privateKey));
    expect(first.publicKey, isNot(second.publicKey));
  });

  test('generateMlDsaKeyPair rejects an unsupported algorithm', () {
    expect(
      () => generateMlDsaKeyPair('API_KEY_CURVE_ML_DSA_65'),
      throwsArgumentError,
    );
  });
}
