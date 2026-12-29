import 'package:turnkey_http/base.dart';

import 'api_key_algorithm.dart';
import 'api_key_signature.dart';
import 'api_key_stamp.dart';
import 'ecdsa.dart';
import 'mldsa.dart';

export 'ecdsa.dart' show SignatureFormat, signWithApiKey;

class ApiKeyStamperConfig {
  final String apiPublicKey;

  /// The private key in hex. For [ApiKeyAlgorithm.mlDsa44], the 32-byte seed.
  final String apiPrivateKey;

  /// Defaults to [ApiKeyAlgorithm.p256].
  final ApiKeyAlgorithm algorithm;

  ApiKeyStamperConfig({
    required this.apiPublicKey,
    required this.apiPrivateKey,
    this.algorithm = ApiKeyAlgorithm.p256,
  });
}

class ApiKeyStamper implements TStamper {
  final String apiPublicKey;
  final String apiPrivateKey;
  final ApiKeyAlgorithm algorithm;

  var stampHeaderName = apiKeyStampHeaderName;

  ApiKeyStamper(ApiKeyStamperConfig config)
    : apiPublicKey = config.apiPublicKey,
      apiPrivateKey = config.apiPrivateKey,
      algorithm = config.algorithm;

  /// Signs [content] and returns the `X-Stamp` header.
  ///
  /// P-256 signs the SHA-256 digest of [content]. ML-DSA-44 signs the raw
  /// [content].
  @override
  Future<TStamp> stamp(String content) async {
    final ApiKeySignature signature = switch (algorithm) {
      ApiKeyAlgorithm.p256 => p256StampSignature(
        publicKey: apiPublicKey,
        privateKey: apiPrivateKey,
        content: content,
      ),
      ApiKeyAlgorithm.mlDsa44 => mlDsaStampSignature(
        publicKey: apiPublicKey,
        privateKey: apiPrivateKey,
        content: content,
      ),
    };

    return TStamp(
      stampHeaderName: stampHeaderName,
      stampHeaderValue: apiKeyStampValue(signature),
    );
  }

  /// Signs [content] with a P-256 API key.
  ///
  /// Only P-256 is supported; ML-DSA-44 keys can only [stamp].
  Future<String> sign(String content, SignatureFormat format) async {
    if (algorithm != ApiKeyAlgorithm.p256) {
      throw Exception(
        'sign only supports P-256 API keys, not ${algorithm.name}. Use stamp().',
      );
    }
    return signWithApiKey(apiPublicKey, apiPrivateKey, content, format: format);
  }
}
