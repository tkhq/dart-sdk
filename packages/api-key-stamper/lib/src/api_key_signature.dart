import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import 'api_key_algorithm.dart';

/// A signature produced by an API key, plus how it is written into the
/// `X-Stamp` JSON.
sealed class ApiKeySignature {
  const ApiKeySignature();

  ApiKeyAlgorithm get algorithm;

  /// The value of the stamp's `publicKey` field.
  String stampPublicKey();

  /// The value of the stamp's `signature` field.
  String stampSignature();
}

/// A DER-encoded ECDSA signature over the SHA-256 digest of the request body.
///
/// The stamp carries the compressed public key and the DER signature, both in
/// hex.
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

/// A raw ML-DSA-44 signature over the request body.
///
/// The stamp carries the hex SHA-256 of the raw public key and the unpadded
/// base64url signature.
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
