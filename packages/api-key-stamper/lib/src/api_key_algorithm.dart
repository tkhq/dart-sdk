/// [mlDsa44] is not supported on web.
enum ApiKeyAlgorithm {
  p256('SIGNATURE_SCHEME_TK_API_P256'),
  mlDsa44('SIGNATURE_SCHEME_TK_API_ML_DSA_44');

  const ApiKeyAlgorithm(this.scheme);

  final String scheme;
}
