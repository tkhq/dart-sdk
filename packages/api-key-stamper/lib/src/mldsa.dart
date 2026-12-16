import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:pqcrypto/pqcrypto.dart' hide sha256;
import 'package:turnkey_encoding/turnkey_encoding.dart';

import 'api_key_algorithm.dart';

const int _mlDsaSeedLength = 32;

/// ML-DSA parameter sets [ApiKeyStamper] can stamp with.
///
/// ML-DSA-44 is the set the API accepts. Another set is a new
/// [ApiKeyAlgorithm] value and a row here.
const Map<ApiKeyAlgorithm, DilithiumParams> _mlDsaParams = {
  ApiKeyAlgorithm.mlDsa44: DilithiumParams.mlDsa44,
};

/// Signs [content] with an ML-DSA API key and returns the `X-Stamp` fields.
///
/// [publicKey] in the stamp is the hex SHA-256 of the raw public key.
/// [signature] is the unpadded base64url encoding of the raw signature.
Map<String, String> mlDsaStampFields({
  required ApiKeyAlgorithm algorithm,
  required String publicKey,
  required String privateKey,
  required String content,
}) {
  final params = _paramsFor(algorithm);
  final seed = _seedFromHex(privateKey, algorithm);
  final (derivedPublicKey, secretKey) =
      MlDsa.generateKeyPairSeeded(params, seed);
  final derivedPublicKeyHex = uint8ArrayToHexString(derivedPublicKey);

  if (derivedPublicKeyHex != publicKey.toLowerCase()) {
    throw Exception(
      'Bad API key. Expected to get public key $publicKey, got $derivedPublicKeyHex',
    );
  }

  // Hedged by default: pqcrypto mixes fresh randomness into each signature.
  final signature = MlDsa.sign(secretKey, utf8.encode(content), params);

  return {
    'publicKey': sha256.convert(derivedPublicKey).toString(),
    'scheme': algorithm.scheme,
    'signature': base64Url.encode(signature).replaceAll('=', ''),
  };
}

DilithiumParams _paramsFor(ApiKeyAlgorithm algorithm) {
  final params = _mlDsaParams[algorithm];
  if (params == null) {
    throw Exception('Unsupported API key algorithm: ${algorithm.curve}');
  }
  return params;
}

Uint8List _seedFromHex(String privateKey, ApiKeyAlgorithm algorithm) {
  final Uint8List seed;
  try {
    seed = uint8ArrayFromHexString(privateKey);
  } on ArgumentError {
    throw Exception('Bad API key. Private key is not hex');
  }

  if (seed.length != _mlDsaSeedLength) {
    throw Exception(
      'Bad API key. Expected a $_mlDsaSeedLength-byte ${algorithm.curve} private key, got ${seed.length} bytes',
    );
  }
  return seed;
}
