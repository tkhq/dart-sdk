/*
 * C interface used by lib/src/mldsa/bindings.dart.
 * All functions return 0 on success.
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

#if defined(_WIN32)
#define TK_EXPORT __declspec(dllexport)
#else
#define TK_EXPORT
#endif

TK_EXPORT int tk_mldsa44_public_key_from_seed(uint8_t *pk, const uint8_t *seed);

/* Signs m with an empty context. Also writes the derived public key to pk. */
TK_EXPORT int tk_mldsa44_sign_with_seed(uint8_t *sig, uint8_t *pk, const uint8_t *seed,
                                        const uint8_t *m, size_t mlen, const uint8_t *rnd);

TK_EXPORT int tk_mldsa44_verify(const uint8_t *sig, const uint8_t *pk, const uint8_t *m,
                                size_t mlen);

#endif
