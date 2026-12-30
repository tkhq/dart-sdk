/* mldsa-native build config, selected by MLD_CONFIG_FILE in hook/build.dart. */
#ifndef MLD_CONFIG_H
#define MLD_CONFIG_H

#define MLD_CONFIG_PARAMETER_SET 44
#define MLD_CONFIG_NAMESPACE_PREFIX turnkey_mldsa44
#define MLD_CONFIG_INTERNAL_API_QUALIFIER static

/* Randomness is passed in from Dart, so randombytes() isn't needed. */
#define MLD_CONFIG_NO_RANDOMIZED_API

#endif
