---
title: "Add ML-DSA-44 API key stamping"
date: "2026-12-16"
packages:
  turnkey_crypto: "minor"
  turnkey_api_key_stamper: "minor"
---

Stamp Turnkey API requests with an ML-DSA-44 API key. `generateMlDsa44KeyPair` returns a 32-byte seed and the public key to register. `ApiKeyStamper` takes an optional `algorithm` that defaults to P-256.
