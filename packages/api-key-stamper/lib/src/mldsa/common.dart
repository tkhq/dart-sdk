import 'dart:typed_data';

const int mldsa44PublicKeyBytes = 1312;
const int mldsa44SignatureBytes = 2420;
const int mldsa44SeedBytes = 32;

typedef Mldsa44Signed = ({Uint8List publicKey, Uint8List signature});

class Mldsa44Exception implements Exception {
  Mldsa44Exception(this.message);

  final String message;

  @override
  String toString() => 'Mldsa44Exception: $message';
}
