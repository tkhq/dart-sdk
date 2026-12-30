---
title: "Add ML-DSA-44 API key stamping"
date: "2026-12-29"
packages:
  turnkey_api_key_stamper: "minor"
---

Add ML-DSA-44 API key stamping. Pass `algorithm: ApiKeyAlgorithm.mlDsa44` to `ApiKeyStamperConfig`; the default is still P-256. Not supported on web. Requires Dart 3.10 / Flutter 3.38.
