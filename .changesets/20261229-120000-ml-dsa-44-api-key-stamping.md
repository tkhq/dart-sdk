---
title: "Add ML-DSA-44 API key stamping"
date: "2026-12-29"
packages:
  turnkey_api_key_stamper: "minor"
---

Stamp Turnkey API requests with an ML-DSA-44 API key. `ApiKeyStamperConfig` takes an optional `algorithm` that defaults to `ApiKeyAlgorithm.p256`, so existing P-256 users are unaffected. ML-DSA-44 uses the vendored mldsa-native C library and works on iOS, Android, macOS, Linux and Windows; it throws `UnsupportedError` on web. Requires Dart 3.10 / Flutter 3.38 or later.
