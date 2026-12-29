/// Signature algorithm of a Turnkey API key, used by `ApiKeyStamper`.
///
/// [p256] is the default. [mlDsa44] signs the raw request body and is
/// supported on iOS, Android, macOS, Linux and Windows, but not on web.
enum ApiKeyAlgorithm {
  p256('SIGNATURE_SCHEME_TK_API_P256'),
  mlDsa44('SIGNATURE_SCHEME_TK_API_ML_DSA_44');

  const ApiKeyAlgorithm(this.scheme);

  /// Signature scheme written into the `X-Stamp` header for this algorithm.
  final String scheme;
}
