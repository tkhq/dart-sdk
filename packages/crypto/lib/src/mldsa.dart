import 'dart:math';
import 'dart:typed_data';

import 'package:pqcrypto/pqcrypto.dart';
import 'package:turnkey_encoding/turnkey_encoding.dart';

import 'type.dart';

const int _mlDsaSeedLength = 32;

/// ML-DSA parameter sets this package can generate.
///
/// The API accepts ML-DSA-44 today. Another set is a new entry here and a
/// matching [generateMlDsa44KeyPair]-style wrapper.
const Map<String, DilithiumParams> _mlDsaParams = {
  'API_KEY_CURVE_ML_DSA_44': DilithiumParams.mlDsa44,
};

/// Generates an ML-DSA-44 API key pair.
///
/// [KeyPair.privateKey] is the 32-byte seed in hex. Pass it to `ApiKeyStamper`
/// as `apiPrivateKey`. [KeyPair.publicKey] is the 1312-byte public key in hex.
/// Register it with Turnkey as an `API_KEY_CURVE_ML_DSA_44` key.
KeyPair generateMlDsa44KeyPair() {
  return generateMlDsaKeyPair('API_KEY_CURVE_ML_DSA_44');
}

/// Generates a key pair for one of the ML-DSA parameter sets this package supports.
KeyPair generateMlDsaKeyPair(String algorithm) {
  final params = _mlDsaParams[algorithm];
  if (params == null) {
    throw ArgumentError('Unsupported API key algorithm: $algorithm');
  }

  final random = Random.secure();
  final seed = Uint8List(_mlDsaSeedLength);
  for (var i = 0; i < _mlDsaSeedLength; i++) {
    seed[i] = random.nextInt(256);
  }

  // The stored private key is the seed. pqcrypto's expanded secret key is
  // derived from it at stamp time.
  final (publicKey, _) = MlDsa.generateKeyPairSeeded(params, seed);

  return KeyPair(
    privateKey: uint8ArrayToHexString(seed),
    publicKey: uint8ArrayToHexString(publicKey),
  );
}
