# Turnkey Api Stamper

This package contains functions to stamp a Turnkey request. It is meant to be used with Turnkey's [http package](/packages/http).

Example usage:

```dart
import 'package:turnkey_api_key_stamper/turnkey_api_key_stamper.dart';
import 'package:turnkey_http/turnkey_client.dart';

// This stamper produces signatures using the API key pair passed in.
final stamper = ApiKeyStamper(
  ApiKeyStamperConfig(
    apiPublicKey: '...',
    apiPrivateKey: '...',
  ),
);

// The Turnkey client uses the passed in stamper to produce signed requests
// and sends them to Turnkey
final client = TurnkeyClient(
  config: THttpConfig(baseUrl: 'https://api.turnkey.com'),
  stamper: stamper,
);

// Now you can make authenticated requests!
final data = await client.getWhoami(
  input: TGetWhoamiRequest(organizationId: '<Your organization id>'),
);
```

## ML-DSA-44 API keys

API keys default to P-256. To stamp with a post-quantum ML-DSA-44 key, pass
`algorithm`:

```dart
final stamper = ApiKeyStamper(
  ApiKeyStamperConfig(
    apiPublicKey: '<1312-byte public key, hex>',
    apiPrivateKey: '<32-byte seed, hex>',
    algorithm: ApiKeyAlgorithm.mlDsa44,
  ),
);
```

ML-DSA-44 keys can only `stamp`; `sign` supports P-256 keys only.

### Platform support

ML-DSA-44 uses the [mldsa-native](https://github.com/pq-code-package/mldsa-native)
C library, compiled by this package's build hook. It works on iOS, Android,
macOS, Linux and Windows. On web, stamping with an ML-DSA-44 key throws
`UnsupportedError`. P-256 keys work on every platform.
