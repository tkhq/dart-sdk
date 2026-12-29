/*
 * Turnkey build configuration for the vendored mldsa-native library
 * (see third_party/mldsa-native/VENDORED.md).
 * Selected via -DMLD_CONFIG_FILE in hook/build.dart; replaces mldsa/mldsa_native_config.h.
 * Upstream files under third_party/mldsa-native/mldsa/ are unmodified.
 */
#ifndef MLD_CONFIG_H
#define MLD_CONFIG_H

/* ML-DSA-44 only. */
#define MLD_CONFIG_PARAMETER_SET 44

/* Public C symbols become turnkey_mldsa44_* so they cannot clash with other copies. */
#define MLD_CONFIG_NAMESPACE_PREFIX turnkey_mldsa44

/* Internal functions are static: only the public API is exported. */
#define MLD_CONFIG_INTERNAL_API_QUALIFIER static

/* Portable C only: MLD_CONFIG_USE_NATIVE_BACKEND_* are deliberately not defined. */

/*
 * No randomized API (keypair, signature, signature_extmu), since randomness 
 * comes from the dart caller. See mldsa/src/randombytes.h for more details.
 */
#define MLD_CONFIG_NO_RANDOMIZED_API

#endif /* MLD_CONFIG_H */
