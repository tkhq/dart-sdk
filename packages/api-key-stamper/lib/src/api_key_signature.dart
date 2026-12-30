import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import 'api_key_algorithm.dart';

sealed class ApiKeySignature {
  const ApiKeySignature();

  ApiKeyAlgorithm get algorithm;

  String stampPublicKey();

  String stampSignature();
}

/// Stamp fields: compressed public key (hex), DER signature (hex).
final class P256Signature extends ApiKeySignature {
  const P256Signature({required this.publicKeyHex, required this.derHex});

  final String publicKeyHex;
  final String derHex;

  @override
  ApiKeyAlgorithm get algorithm => ApiKeyAlgorithm.p256;

  @override
  String stampPublicKey() => publicKeyHex;

  @override
  String stampSignature() => derHex;
}

/// Stamp fields: SHA-256 of the public key (hex), signature (base64url, no
/// padding).
final class MlDsaSignature extends ApiKeySignature {
  const MlDsaSignature({required this.publicKey, required this.bytes});

  final Uint8List publicKey;
  final Uint8List bytes;

  @override
  ApiKeyAlgorithm get algorithm => ApiKeyAlgorithm.mlDsa44;

  @override
  String stampPublicKey() => sha256.convert(publicKey).toString();

  @override
  String stampSignature() => base64Url.encode(bytes).replaceAll('=', '');
}
