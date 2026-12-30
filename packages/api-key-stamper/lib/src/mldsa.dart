import 'dart:convert';
import 'dart:typed_data';

import 'package:turnkey_encoding/turnkey_encoding.dart';

import 'api_key_signature.dart';
import 'mldsa/mldsa44.dart' as mldsa44;

/// [privateKey] is the 32-byte seed in hex. Signs the raw [content], not a
/// digest.
MldsaSignature mldsaStampSignature({
  required String publicKey,
  required String privateKey,
  required String content,
}) {
  if (privateKey.length != mldsa44.mldsa44SeedBytes * 2) {
    throw Exception(
      'Bad API key. Expected a ${mldsa44.mldsa44SeedBytes}-byte ML-DSA-44 private key (${mldsa44.mldsa44SeedBytes * 2} hex characters), got ${privateKey.length} characters',
    );
  }
  final Uint8List seed;
  try {
    seed = uint8ArrayFromHexString(privateKey);
  } on ArgumentError {
    throw Exception('Bad API key. Private key is not hex');
  }

  final mldsa44.Mldsa44Signed result;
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
  return MldsaSignature(publicKey: result.publicKey, bytes: result.signature);
}
