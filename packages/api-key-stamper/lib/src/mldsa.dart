import 'dart:convert';
import 'dart:typed_data';

import 'package:turnkey_encoding/turnkey_encoding.dart';

import 'api_key_signature.dart';
import 'mldsa/mldsa44.dart' as mldsa44;

/// Signs the raw request body [content] with an ML-DSA-44 API key.
///
/// [privateKey] is the 32-byte seed in hex. [publicKey] is the expected
/// 1312-byte public key in hex and must match the seed (case-insensitive).
/// Each signature mixes in fresh randomness, so two stamps of the same body
/// differ. Throws on web, where ML-DSA-44 is not supported.
MlDsaSignature mlDsaStampSignature({
  required String publicKey,
  required String privateKey,
  required String content,
}) {
  if (privateKey.length != mldsa44.mlDsa44SeedBytes * 2) {
    throw Exception(
      'Bad API key. Expected a ${mldsa44.mlDsa44SeedBytes}-byte ML-DSA-44 private key (${mldsa44.mlDsa44SeedBytes * 2} hex characters), got ${privateKey.length} characters',
    );
  }
  final Uint8List seed;
  try {
    seed = uint8ArrayFromHexString(privateKey);
  } on ArgumentError {
    throw Exception('Bad API key. Private key is not hex');
  }

  // One C call derives the key, signs, and zeroes the expanded secret key.
  // The signature is discarded below if the derived public key doesn't match.
  final mldsa44.MlDsa44Signed result;
  try {
    result = mldsa44.sign(Uint8List.fromList(utf8.encode(content)), seed);
  } finally {
    seed.fillRange(0, seed.length, 0);
  }

  final derivedPublicKey = uint8ArrayToHexString(result.publicKey);
  if (derivedPublicKey != publicKey.toLowerCase()) {
    throw Exception(
      'Bad API key. Expected to get public key $publicKey, got $derivedPublicKey',
    );
  }
  return MlDsaSignature(publicKey: result.publicKey, bytes: result.signature);
}
