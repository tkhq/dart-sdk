import 'dart:convert';

import 'package:turnkey_encoding/turnkey_encoding.dart';

import 'api_key_signature.dart';
import 'mldsa/mldsa44.dart' as mldsa44;

const String apiKeyStampHeaderName = 'X-Stamp';

final RegExp _hex = RegExp(r'^[0-9a-fA-F]+$');

String apiKeyStampValue(ApiKeySignature signature) {
  _validate(signature);
  final stamp = {
    'publicKey': signature.stampPublicKey(),
    'scheme': signature.algorithm.scheme,
    'signature': signature.stampSignature(),
  };
  return stringToBase64urlString(jsonEncode(stamp));
}

void _validate(ApiKeySignature signature) {
  switch (signature) {
    case P256Signature(:final publicKeyHex, :final derHex):
      if (!_isCompressedP256(publicKeyHex)) {
        throw Exception(
          'Bad API key. Expected a compressed P-256 public key, got $publicKeyHex',
        );
      }
      if (derHex.isEmpty) {
        throw Exception('P-256 signing produced an empty signature');
      }
    case MldsaSignature(:final publicKey, :final bytes):
      if (publicKey.length != mldsa44.mldsa44PublicKeyBytes) {
        throw Exception(
          'Bad API key. Expected a ${mldsa44.mldsa44PublicKeyBytes}-byte ML-DSA-44 public key, got ${publicKey.length} bytes',
        );
      }
      if (bytes.length != mldsa44.mldsa44SignatureBytes) {
        throw Exception(
          'ML-DSA-44 signing produced ${bytes.length} bytes, expected ${mldsa44.mldsa44SignatureBytes}',
        );
      }
  }
}

bool _isCompressedP256(String hex) =>
    hex.length == 66 &&
    (hex.startsWith('02') || hex.startsWith('03')) &&
    _hex.hasMatch(hex);
