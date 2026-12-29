import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:test/test.dart';
import 'package:turnkey_api_key_stamper/src/mldsa/mldsa44.dart' as mldsa;
import 'package:turnkey_api_key_stamper/turnkey_api_key_stamper.dart';
import 'package:turnkey_crypto/turnkey_crypto.dart' show generateP256KeyPair;
import 'package:turnkey_encoding/turnkey_encoding.dart';

// Same vector as the Kotlin and Swift SDKs (see mldsa44_test.dart).
const _seedHex =
    '000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f';
const _keyId =
    '9f107644c1084526af3bc8098680b05499a2325a644e388fb4f970e058d19d46';
const _body = '{"organizationId":"local"}';

final _seed = uint8ArrayFromHexString(_seedHex);
final _publicKeyHex = uint8ArrayToHexString(mldsa.publicKey(_seed));

ApiKeyStamper _mlDsaStamper({String? publicKey, String? privateKey}) =>
    ApiKeyStamper(
      ApiKeyStamperConfig(
        apiPublicKey: publicKey ?? _publicKeyHex,
        apiPrivateKey: privateKey ?? _seedHex,
        algorithm: ApiKeyAlgorithm.mlDsa44,
      ),
    );

/// Decodes the base64url `X-Stamp` value into its JSON fields.
Map<String, dynamic> _decodeStamp(String value) =>
    jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(value))))
        as Map<String, dynamic>;

/// Decodes the stamp's base64url `signature` field into raw bytes.
Uint8List _signatureBytes(Map<String, dynamic> stamp) {
  final encoded = stamp['signature'] as String;
  return base64Url.decode(base64Url.normalize(encoded));
}

void main() {
  group('ML-DSA-44 stamping', () {
    test('stamp uses the SHA-256 key id for the fixed seed', () async {
      final result = await _mlDsaStamper().stamp(_body);
      final stamp = _decodeStamp(result.stampHeaderValue);

      expect(result.stampHeaderName, 'X-Stamp');
      expect(stamp['publicKey'], _keyId);
      expect(stamp['scheme'], 'SIGNATURE_SCHEME_TK_API_ML_DSA_44');

      final signature = _signatureBytes(stamp);
      expect(signature.length, mldsa.mlDsa44SignatureBytes);
      expect(
        mldsa.verify(
          signature,
          message: Uint8List.fromList(utf8.encode(_body)),
          publicKey: uint8ArrayFromHexString(_publicKeyHex),
        ),
        isTrue,
      );
    });

    test('signature is unpadded base64url', () async {
      final result = await _mlDsaStamper().stamp(_body);
      final encoded = _decodeStamp(result.stampHeaderValue)['signature'];
      expect(encoded, isNot(contains('=')));
      expect(encoded, isNot(contains('+')));
      expect(encoded, isNot(contains('/')));
    });

    test('stamp signs the raw body, not its digest', () async {
      final result = await _mlDsaStamper().stamp(_body);
      final signature = _signatureBytes(_decodeStamp(result.stampHeaderValue));
      final digest = Uint8List.fromList(
        sha256.convert(utf8.encode(_body)).bytes,
      );
      expect(
        mldsa.verify(
          signature,
          message: digest,
          publicKey: uint8ArrayFromHexString(_publicKeyHex),
        ),
        isFalse,
      );
    });

    test('uppercase public key is accepted', () async {
      final stamper = _mlDsaStamper(publicKey: _publicKeyHex.toUpperCase());
      final result = await stamper.stamp(_body);
      expect(_decodeStamp(result.stampHeaderValue)['publicKey'], _keyId);
    });

    test('stamps differ each time', () async {
      final stamper = _mlDsaStamper();
      final a = _decodeStamp((await stamper.stamp(_body)).stampHeaderValue);
      final b = _decodeStamp((await stamper.stamp(_body)).stampHeaderValue);
      expect(a['signature'], isNot(b['signature']));
    });

    test('mismatched public key throws', () async {
      final other = uint8ArrayToHexString(
        mldsa.publicKey(Uint8List(32)..fillRange(0, 32, 7)),
      );
      expect(
        () => _mlDsaStamper(publicKey: other).stamp(_body),
        throwsA(isA<Exception>()),
      );
    });

    test('bad seed throws', () async {
      final badSeeds = [
        _seedHex.substring(0, _seedHex.length - 2), // 31 bytes
        '${_seedHex}0', // odd length
        'zz${_seedHex.substring(2)}', // not hex
        '', // empty
      ];
      for (final seed in badSeeds) {
        expect(
          () => _mlDsaStamper(privateKey: seed).stamp(_body),
          throwsA(isA<Exception>()),
          reason: 'seed "$seed" should be rejected',
        );
      }
    });

    test('sign is rejected for ML-DSA-44', () async {
      expect(
        () => _mlDsaStamper().sign('hello', SignatureFormat.der),
        throwsA(isA<Exception>()),
      );
    });
  });

  group('P-256 stamping', () {
    test('P-256 remains the default', () async {
      final pair = generateP256KeyPair();
      final config = ApiKeyStamperConfig(
        apiPublicKey: pair.publicKey,
        apiPrivateKey: pair.privateKey,
      );
      expect(config.algorithm, ApiKeyAlgorithm.p256);

      final result = await ApiKeyStamper(config).stamp(_body);
      final stamp = _decodeStamp(result.stampHeaderValue);
      expect(result.stampHeaderName, 'X-Stamp');
      expect(stamp['scheme'], 'SIGNATURE_SCHEME_TK_API_P256');
      expect(stamp['publicKey'], pair.publicKey);
    });

    test('stamp signature is the same as signWithApiKey', () async {
      // P-256 signing is deterministic, so the stamp must carry exactly what
      // signWithApiKey produced before this change.
      final pair = generateP256KeyPair();
      final stamper = ApiKeyStamper(
        ApiKeyStamperConfig(
          apiPublicKey: pair.publicKey,
          apiPrivateKey: pair.privateKey,
        ),
      );
      final stamp = _decodeStamp((await stamper.stamp(_body)).stampHeaderValue);
      expect(
        stamp['signature'],
        signWithApiKey(pair.publicKey, pair.privateKey, _body),
      );
      expect(stamp.keys.toList(), ['publicKey', 'scheme', 'signature']);
    });

    test('sign still works for P-256', () async {
      final pair = generateP256KeyPair();
      final stamper = ApiKeyStamper(
        ApiKeyStamperConfig(
          apiPublicKey: pair.publicKey,
          apiPrivateKey: pair.privateKey,
        ),
      );
      expect(
        await stamper.sign(_body, SignatureFormat.raw),
        signWithApiKey(
          pair.publicKey,
          pair.privateKey,
          _body,
          format: SignatureFormat.raw,
        ),
      );
    });

    test('mismatched P-256 public key throws', () async {
      final a = generateP256KeyPair();
      final b = generateP256KeyPair();
      final stamper = ApiKeyStamper(
        ApiKeyStamperConfig(
          apiPublicKey: b.publicKey,
          apiPrivateKey: a.privateKey,
        ),
      );
      expect(() => stamper.stamp(_body), throwsA(isA<Exception>()));
    });
  });
}
