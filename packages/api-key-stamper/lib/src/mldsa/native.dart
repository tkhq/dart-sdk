/// ML-DSA-44 on platforms with `dart:ffi` (iOS, Android, macOS, Linux,
/// Windows), backed by the vendored mldsa-native C library.
///
/// The expanded secret key never leaves C: every call passes the 32-byte seed
/// and the C side derives, uses and zeroes the secret key.
library;

import 'dart:ffi';
import 'dart:math';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

import 'bindings.dart';
import 'common.dart';

const int _rndBytes = 32;

final Random _random = Random.secure();

/// Derives the ML-DSA-44 public key for a 32-byte [seed].
Uint8List publicKey(Uint8List seed) {
  _requireLength('seed', seed, mlDsa44SeedBytes);
  return using((arena) {
    final seedPtr = _copyIn(arena, seed);
    final pkPtr = arena<Uint8>(mlDsa44PublicKeyBytes);
    try {
      final rc = tkMldsa44PublicKeyFromSeed(pkPtr, seedPtr);
      if (rc != 0) {
        throw MlDsa44Exception('public key derivation failed ($rc)');
      }
      return _copyOut(pkPtr, mlDsa44PublicKeyBytes);
    } finally {
      _zero(seedPtr, mlDsa44SeedBytes);
    }
  });
}

/// Signs [message] (pure ML-DSA, empty context) with the key for [seed].
///
/// Signing is hedged: fresh randomness from [Random.secure] is mixed in, so
/// signing the same message twice gives different, equally valid signatures.
MlDsa44Signed sign(Uint8List message, Uint8List seed) {
  final rnd = Uint8List(_rndBytes);
  for (var i = 0; i < _rndBytes; i++) {
    rnd[i] = _random.nextInt(256);
  }
  try {
    return signWithRnd(message, seed, rnd);
  } finally {
    rnd.fillRange(0, _rndBytes, 0);
  }
}

/// Like [sign], but with caller-supplied randomness. For tests only: real
/// callers must use [sign] so every signature gets fresh randomness.
MlDsa44Signed signWithRnd(Uint8List message, Uint8List seed, Uint8List rnd) {
  _requireLength('seed', seed, mlDsa44SeedBytes);
  _requireLength('rnd', rnd, _rndBytes);
  return using((arena) {
    final seedPtr = _copyIn(arena, seed);
    final rndPtr = _copyIn(arena, rnd);
    final msgPtr = _copyIn(arena, message);
    final sigPtr = arena<Uint8>(mlDsa44SignatureBytes);
    final pkPtr = arena<Uint8>(mlDsa44PublicKeyBytes);
    try {
      final rc = tkMldsa44SignWithSeed(
        sigPtr,
        pkPtr,
        seedPtr,
        msgPtr,
        message.length,
        rndPtr,
      );
      if (rc != 0) {
        throw MlDsa44Exception('signing failed ($rc)');
      }
      return (
        publicKey: _copyOut(pkPtr, mlDsa44PublicKeyBytes),
        signature: _copyOut(sigPtr, mlDsa44SignatureBytes),
      );
    } finally {
      _zero(seedPtr, mlDsa44SeedBytes);
      _zero(rndPtr, _rndBytes);
    }
  });
}

/// Returns true only if [signature] is a valid ML-DSA-44 signature over
/// [message] (empty context) for [publicKey]. Wrong lengths return false.
bool verify(
  Uint8List signature, {
  required Uint8List message,
  required Uint8List publicKey,
}) {
  if (signature.length != mlDsa44SignatureBytes ||
      publicKey.length != mlDsa44PublicKeyBytes) {
    return false;
  }
  return using((arena) {
    final sigPtr = _copyIn(arena, signature);
    final pkPtr = _copyIn(arena, publicKey);
    final msgPtr = _copyIn(arena, message);
    return tkMldsa44Verify(sigPtr, pkPtr, msgPtr, message.length) == 0;
  });
}

void _requireLength(String name, Uint8List bytes, int expected) {
  if (bytes.length != expected) {
    throw ArgumentError.value(
      bytes.length,
      name,
      'must be $expected bytes, got ${bytes.length}',
    );
  }
}

/// Copies [bytes] into arena-owned native memory. Allocates at least one byte
/// so an empty message still gets a valid pointer.
Pointer<Uint8> _copyIn(Arena arena, Uint8List bytes) {
  final ptr = arena<Uint8>(max(bytes.length, 1));
  ptr.asTypedList(bytes.length).setAll(0, bytes);
  return ptr;
}

Uint8List _copyOut(Pointer<Uint8> ptr, int length) =>
    Uint8List.fromList(ptr.asTypedList(length));

void _zero(Pointer<Uint8> ptr, int length) =>
    ptr.asTypedList(length).fillRange(0, length, 0);
