import 'dart:typed_data';

const int mlDsa44PublicKeyBytes = 1312;
const int mlDsa44SignatureBytes = 2420;
const int mlDsa44SeedBytes = 32;

typedef MlDsa44Signed = ({Uint8List publicKey, Uint8List signature});

class MlDsa44Exception implements Exception {
  MlDsa44Exception(this.message);

  final String message;

  @override
  String toString() => 'MlDsa44Exception: $message';
}
