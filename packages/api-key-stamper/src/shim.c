/*
 * Thin wrapper over mldsa-native (third_party/mldsa-native). The expanded
 * secret key is derived from the seed on the stack and zeroed before return.
 */
#if defined(_WIN32)
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#endif
#include <string.h>

#include "mldsa/mldsa_native.h"
#include "turnkey_mldsa.h"

/* Compile-time size checks. Avoids _Static_assert, which MSVC needs /std:c11 for. */
#define TK_CHECK(name, cond) typedef char tk_check_##name[(cond) ? 1 : -1]
TK_CHECK(pk, TK_MLDSA44_PUBLICKEYBYTES == MLDSA44_PUBLICKEYBYTES);
TK_CHECK(sk, TK_MLDSA44_SECRETKEYBYTES == MLDSA44_SECRETKEYBYTES);
TK_CHECK(sig, TK_MLDSA44_SIGBYTES == MLDSA44_BYTES);
TK_CHECK(seed, TK_MLDSA44_SEEDBYTES == MLDSA44_SEEDBYTES);
TK_CHECK(rnd, TK_MLDSA44_RNDBYTES == MLDSA_RNDBYTES);

static const uint8_t kEmptyCtx[1] = {0};

/* FIPS 204 pure ML-DSA prefix for an empty context: 0x00, then ctxlen 0. */
static const uint8_t kPurePrefixEmptyCtx[2] = {0x00, 0x00};

/* Same approach as mld_zeroize in mldsa/src/ct.h. */
static void tk_zeroize(void *ptr, size_t len)
{
#if defined(_WIN32)
  SecureZeroMemory(ptr, len);
#else
  memset(ptr, 0, len);
  __asm__ __volatile__("" : : "r"(ptr) : "memory");
#endif
}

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
