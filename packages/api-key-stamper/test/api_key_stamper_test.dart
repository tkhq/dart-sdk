import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:pqcrypto/pqcrypto.dart' hide sha256;
import 'package:test/test.dart';
import 'package:turnkey_api_key_stamper/turnkey_api_key_stamper.dart';
import 'package:turnkey_crypto/turnkey_crypto.dart';
import 'package:turnkey_encoding/turnkey_encoding.dart';

void main() {
  final keyPair = generateMlDsa44KeyPair();
  final publicKeyBytes = uint8ArrayFromHexString(keyPair.publicKey);
  final keyId = sha256.convert(publicKeyBytes).toString();

  ApiKeyStamper mlDsaStamper({
    String? publicKey,
    String? privateKey,
  }) {
    return ApiKeyStamper(
      ApiKeyStamperConfig(
        apiPublicKey: publicKey ?? keyPair.publicKey,
        apiPrivateKey: privateKey ?? keyPair.privateKey,
        algorithm: ApiKeyAlgorithm.mlDsa44,
      ),
    );
  }

  test('ML-DSA-44 stamps verify and use fresh signatures for the same body',
      () async {
    const message = 'hello from TKHQ!';
    final stamps = [
      await mlDsaStamper().stamp(message),
      await mlDsaStamper().stamp(message),
    ];

    final signatures = stamps.map((stamp) {
      expect(stamp.stampHeaderName, 'X-Stamp');
      final decoded = _decodeStamp(stamp.stampHeaderValue);
      expect(decoded['publicKey'], keyId);
      expect(decoded['scheme'], 'SIGNATURE_SCHEME_TK_API_ML_DSA_44');

      final signature = _base64UrlBytes(decoded['signature'] as String);
      expect(signature.length, 2420);
      expect(
        MlDsa.verify(
          publicKeyBytes,
          utf8.encode(message),
          signature,
          DilithiumParams.mlDsa44,
        ),
        isTrue,
      );
      return decoded['signature'] as String;
    }).toList();

    expect(signatures[0], isNot(signatures[1]));
  });

  test('ML-DSA-44 stamper rejects a mismatched public key', () async {
    final other = generateMlDsa44KeyPair();
    final stamper = mlDsaStamper(publicKey: other.publicKey);

    await expectLater(
      stamper.stamp('hello'),
      throwsA(
        isA<Exception>().having(
          (error) => error.toString(),
          'message',
          contains('Bad API key'),
        ),
      ),
    );
  });

  test('ML-DSA-44 stamper rejects a wrong-length private key', () async {
    final stamper = mlDsaStamper(privateKey: keyPair.privateKey.substring(2));

    await expectLater(
      stamper.stamp('hello'),
      throwsA(
        isA<Exception>().having(
          (error) => error.toString(),
          'message',
          contains('31 bytes'),
        ),
      ),
    );
  });

  test('sign rejects ML-DSA-44 API keys', () async {
    await expectLater(
      mlDsaStamper().sign('hello', SignatureFormat.raw),
      throwsA(
        isA<Exception>().having(
          (error) => error.toString(),
          'message',
          contains('sign only supports P-256 API keys'),
        ),
      ),
    );
  });

  test('a key from generateMlDsa44KeyPair stamps', () async {
    const message = 'hello from TKHQ!';
    final generated = generateMlDsa44KeyPair();
    final stamper = ApiKeyStamper(
      ApiKeyStamperConfig(
        apiPublicKey: generated.publicKey,
        apiPrivateKey: generated.privateKey,
        algorithm: ApiKeyAlgorithm.mlDsa44,
      ),
    );

    final decoded =
        _decodeStamp((await stamper.stamp(message)).stampHeaderValue);
    final generatedPublicKey = uint8ArrayFromHexString(generated.publicKey);
    expect(
      decoded['publicKey'],
      sha256.convert(generatedPublicKey).toString(),
    );
    expect(
      MlDsa.verify(
        generatedPublicKey,
        utf8.encode(message),
        _base64UrlBytes(decoded['signature'] as String),
        DilithiumParams.mlDsa44,
      ),
      isTrue,
    );
  });

  test('P-256 stamp keeps the compressed public key and P-256 scheme',
      () async {
    final p256 = generateP256KeyPair();
    final stamper = ApiKeyStamper(
      ApiKeyStamperConfig(
        apiPublicKey: p256.publicKey,
        apiPrivateKey: p256.privateKey,
      ),
    );

    final decoded =
        _decodeStamp((await stamper.stamp('hello')).stampHeaderValue);
    expect(decoded['publicKey'], p256.publicKey);
    expect(decoded['scheme'], 'SIGNATURE_SCHEME_TK_API_P256');
    expect(decoded['signature'], isA<String>());
    expect((decoded['signature'] as String).isNotEmpty, isTrue);

    final der = await stamper.sign('hello', SignatureFormat.der);
    expect(der, decoded['signature']);
  });
}

Map<String, dynamic> _decodeStamp(String stampHeaderValue) {
  final jsonText = utf8.decode(_base64UrlBytes(stampHeaderValue));
  return jsonDecode(jsonText) as Map<String, dynamic>;
}

Uint8List _base64UrlBytes(String value) {
  final remainder = value.length % 4;
  final padded = remainder == 0
      ? value
      : value.padRight(value.length + 4 - remainder, '=');
  return base64Url.decode(padded);
}
