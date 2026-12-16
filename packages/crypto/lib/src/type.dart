/// A hex-encoded key pair.
///
/// [privateKey] is the key material to keep: a scalar for P-256, or a 32-byte
/// seed for ML-DSA. [publicKey] is the key to register with Turnkey.
class KeyPair {
  final String privateKey;
  final String publicKey;

  const KeyPair({
    required this.privateKey,
    required this.publicKey,
  });
}

/// A P-256 key pair.
///
/// [publicKey] is the compressed SEC1 point. [publicKeyUncompressed] is the
/// `04 || x || y` form used by HPKE and embedded keys.
class P256KeyPair extends KeyPair {
  final String publicKeyUncompressed;

  const P256KeyPair({
    required super.privateKey,
    required super.publicKey,
    required this.publicKeyUncompressed,
  });
}
