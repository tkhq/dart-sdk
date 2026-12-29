/*
 * Turnkey C interface to the vendored mldsa-native library
 * (see third_party/mldsa-native/VENDORED.md).
 * The Dart @Native bindings are written against this header. All functions
 * return 0 on success and nonzero on failure; callers must check the result.
 */
#ifndef TURNKEY_MLDSA_H
#define TURNKEY_MLDSA_H

#include <stddef.h>
#include <stdint.h>

#define TK_MLDSA44_PUBLICKEYBYTES 1312
#define TK_MLDSA44_SECRETKEYBYTES 2560
#define TK_MLDSA44_SIGBYTES 2420
#define TK_MLDSA44_SEEDBYTES 32
#define TK_MLDSA44_RNDBYTES 32

/* Windows DLLs only export symbols marked dllexport; Dart looks these up by name. */
#if defined(_WIN32)
#define TK_EXPORT __declspec(dllexport)
#else
#define TK_EXPORT
#endif

/*
 * The expanded secret key never leaves this library: each function derives it
 * from the 32-byte seed (FIPS 204 ML-DSA.KeyGen_internal) into a local buffer
 * and zeroes that buffer before returning.
 */

/* Derives the public key from a 32-byte seed. */
TK_EXPORT int tk_mldsa44_public_key_from_seed(uint8_t *pk, const uint8_t *seed);

/*
 * Hedged signing with an empty context, using the key derived from seed.
 * rnd is 32 bytes of fresh randomness from the caller (Random.secure() in Dart).
 * Also writes the derived public key to pk so the caller can check it.
 * On failure, sig is zeroed.
 */
TK_EXPORT int tk_mldsa44_sign_with_seed(uint8_t *sig, uint8_t *pk, const uint8_t *seed,
                                        const uint8_t *m, size_t mlen, const uint8_t *rnd);

/* Returns 0 only if sig is a valid signature over m under pk (empty context). */
TK_EXPORT int tk_mldsa44_verify(const uint8_t *sig, const uint8_t *pk, const uint8_t *m,
                                size_t mlen);

#endif /* TURNKEY_MLDSA_H */
