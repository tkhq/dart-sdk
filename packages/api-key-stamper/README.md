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

## ML-DSA-44 keys

Pass `algorithm` to stamp with an ML-DSA-44 key. The private key is the 32-byte
seed in hex.

```dart
final stamper = ApiKeyStamper(
  ApiKeyStamperConfig(
    apiPublicKey: '...',
    apiPrivateKey: '...',
    algorithm: ApiKeyAlgorithm.mlDsa44,
  ),
);
```

ML-DSA-44 keys support `stamp` but not `sign`. They use the
[mldsa-native](https://github.com/pq-code-package/mldsa-native) C library,
built by this package's build hook, and aren't supported on web.
