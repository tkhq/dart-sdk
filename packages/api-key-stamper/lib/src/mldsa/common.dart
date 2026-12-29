import 'dart:typed_data';

/// FIPS 204 ML-DSA-44 sizes, in bytes.
const int mlDsa44PublicKeyBytes = 1312;
const int mlDsa44SignatureBytes = 2420;
const int mlDsa44SeedBytes = 32;

/// Result of signing: the public key derived from the seed, and the signature.
typedef MlDsa44Signed = ({Uint8List publicKey, Uint8List signature});

/// Thrown when the native ML-DSA-44 library reports a failure.
class MlDsa44Exception implements Exception {
  MlDsa44Exception(this.message);

  final String message;

  @override
  String toString() => 'MlDsa44Exception: $message';
}
