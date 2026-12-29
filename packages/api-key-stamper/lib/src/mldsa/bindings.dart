/// Raw FFI declarations for the C functions in `src/turnkey_mldsa.h`.
///
/// The native library is built by `hook/build.dart`, whose `assetName` must
/// match this file's path (`src/mldsa/bindings.dart`). Do not call these
/// directly; use `native.dart`, which checks lengths and manages memory.
library;

import 'dart:ffi';

@Native<Int Function(Pointer<Uint8>, Pointer<Uint8>)>(
  symbol: 'tk_mldsa44_public_key_from_seed',
)
external int tkMldsa44PublicKeyFromSeed(Pointer<Uint8> pk, Pointer<Uint8> seed);

@Native<
  Int Function(
    Pointer<Uint8>,
    Pointer<Uint8>,
    Pointer<Uint8>,
    Pointer<Uint8>,
    Size,
    Pointer<Uint8>,
  )
>(symbol: 'tk_mldsa44_sign_with_seed')
external int tkMldsa44SignWithSeed(
  Pointer<Uint8> sig,
  Pointer<Uint8> pk,
  Pointer<Uint8> seed,
  Pointer<Uint8> m,
  int mlen,
  Pointer<Uint8> rnd,
);

@Native<Int Function(Pointer<Uint8>, Pointer<Uint8>, Pointer<Uint8>, Size)>(
  symbol: 'tk_mldsa44_verify',
)
external int tkMldsa44Verify(
  Pointer<Uint8> sig,
  Pointer<Uint8> pk,
  Pointer<Uint8> m,
  int mlen,
);
