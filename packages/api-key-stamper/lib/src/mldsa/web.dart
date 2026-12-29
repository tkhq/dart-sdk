/// ML-DSA-44 on web, where `dart:ffi` does not exist. Same API as
/// `native.dart`; every call throws so P-256 keeps working on web.
library;

import 'dart:typed_data';

import 'common.dart';

Never _unsupported() =>
    throw UnsupportedError('ML-DSA-44 is not supported on web.');

Uint8List publicKey(Uint8List seed) => _unsupported();

MlDsa44Signed sign(Uint8List message, Uint8List seed) => _unsupported();

bool verify(
  Uint8List signature, {
  required Uint8List message,
  required Uint8List publicKey,
}) => _unsupported();
