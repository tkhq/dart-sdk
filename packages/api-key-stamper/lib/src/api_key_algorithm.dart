/// Signature algorithm of a Turnkey API key.
///
/// [curve] is the `API_KEY_CURVE_*` name the API expects when the key is
/// registered. [scheme] is the `SIGNATURE_SCHEME_*` name written into `X-Stamp`.
enum ApiKeyAlgorithm {
  p256(
    'API_KEY_CURVE_P256',
    'SIGNATURE_SCHEME_TK_API_P256',
  ),
  mlDsa44(
    'API_KEY_CURVE_ML_DSA_44',
    'SIGNATURE_SCHEME_TK_API_ML_DSA_44',
  );

  final String curve;
  final String scheme;

  const ApiKeyAlgorithm(this.curve, this.scheme);
}
