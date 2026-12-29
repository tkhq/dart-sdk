/*
 * Turnkey shim over the vendored mldsa-native library
 * (see third_party/mldsa-native/VENDORED.md).
 * Each function forwards to the library's API with an empty context.
 * The expanded secret key stays in this file: it is derived from the seed into a
 * stack buffer and zeroed before returning. No cryptography is implemented here.
 */
#if defined(_WIN32)
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#endif
#include <string.h>

#include "mldsa/mldsa_native.h"
#include "turnkey_mldsa.h"

_Static_assert(TK_MLDSA44_PUBLICKEYBYTES == MLDSA44_PUBLICKEYBYTES, "public key size mismatch");
_Static_assert(TK_MLDSA44_SECRETKEYBYTES == MLDSA44_SECRETKEYBYTES, "secret key size mismatch");
_Static_assert(TK_MLDSA44_SIGBYTES == MLDSA44_BYTES, "signature size mismatch");
_Static_assert(TK_MLDSA44_SEEDBYTES == MLDSA44_SEEDBYTES, "seed size mismatch");
_Static_assert(TK_MLDSA44_RNDBYTES == MLDSA_RNDBYTES, "rnd size mismatch");

static const uint8_t kEmptyCtx[1] = {0};

/*
 * FIPS 204 prefix for pure ML-DSA with an empty context: domain separator 0x00,
 * then the context length (0). This is the prefix the library's own signature()
 * builds before calling signature_internal; that helper is internal, so it is
 * spelled out here.
 */
static const uint8_t kPurePrefixEmptyCtx[2] = {0x00, 0x00};

/*
 * Zeroes a buffer in a way the compiler may not optimize away. Same approach as
 * the library's mld_zeroize (mldsa/src/ct.h), which is internal and not callable
 * from here: SecureZeroMemory on Windows; elsewhere memset followed by a compiler
 * barrier that makes the buffer's contents observable.
 */
static void tk_zeroize(void *ptr, size_t len)
{
#if defined(_WIN32)
  SecureZeroMemory(ptr, len);
#else
  memset(ptr, 0, len);
  __asm__ __volatile__("" : : "r"(ptr) : "memory");
#endif
}

/*
 * Library symbols are <MLD_CONFIG_NAMESPACE_PREFIX>_<name>; the prefix is set to
 * turnkey_mldsa44 in turnkey_mldsa_config.h. (mldsa_native.h #undefs its
 * namespace helper after declaring the API, so the names are spelled out here.)
 */

int tk_mldsa44_public_key_from_seed(uint8_t *pk, const uint8_t *seed)
{
  uint8_t sk[TK_MLDSA44_SECRETKEYBYTES];
  int rc = turnkey_mldsa44_keypair_internal(pk, sk, seed);
  tk_zeroize(sk, sizeof(sk));
  return rc;
}

int tk_mldsa44_sign_with_seed(uint8_t *sig, uint8_t *pk, const uint8_t *seed,
                              const uint8_t *m, size_t mlen, const uint8_t *rnd)
{
  uint8_t sk[TK_MLDSA44_SECRETKEYBYTES];
  int rc = turnkey_mldsa44_keypair_internal(pk, sk, seed);
  if (rc == 0)
  {
    /* externalmu = 0: m is the raw message. On failure the library zeroes sig. */
    rc = turnkey_mldsa44_signature_internal(sig, m, mlen, kPurePrefixEmptyCtx,
                                            sizeof(kPurePrefixEmptyCtx), rnd, sk, 0);
  }
  else
  {
    tk_zeroize(sig, TK_MLDSA44_SIGBYTES);
  }
  tk_zeroize(sk, sizeof(sk));
  return rc;
}

int tk_mldsa44_verify(const uint8_t *sig, const uint8_t *pk, const uint8_t *m, size_t mlen)
{
  return turnkey_mldsa44_verify(sig, m, mlen, kEmptyCtx, 0, pk);
}
