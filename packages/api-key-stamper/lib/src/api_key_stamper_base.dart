import 'dart:convert';

import 'package:turnkey_encoding/turnkey_encoding.dart';
import 'package:turnkey_http/base.dart';

import 'api_key_algorithm.dart';
import 'ecdsa.dart';
import 'mldsa.dart';

export 'ecdsa.dart' show SignatureFormat, signWithApiKey;

class ApiKeyStamperConfig {
  final String apiPublicKey;

  final String apiPrivateKey;

  /// Defaults to [ApiKeyAlgorithm.p256]. Pass [ApiKeyAlgorithm.mlDsa44] for a
  /// post-quantum key.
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

  var stampHeaderName = "X-Stamp";

  ApiKeyStamper(ApiKeyStamperConfig config)
      : apiPublicKey = config.apiPublicKey,
        apiPrivateKey = config.apiPrivateKey,
        algorithm = config.algorithm;

  @override
  Future<TStamp> stamp(String content) async {
    final stamp = algorithm == ApiKeyAlgorithm.p256
        ? {
            "publicKey": apiPublicKey,
            "scheme": algorithm.scheme,
            "signature": signWithApiKey(apiPublicKey, apiPrivateKey, content),
          }
        : mlDsaStampFields(
            algorithm: algorithm,
            publicKey: apiPublicKey,
            privateKey: apiPrivateKey,
            content: content,
          );

    return TStamp(
      stampHeaderName: stampHeaderName,
      stampHeaderValue: stringToBase64urlString(jsonEncode(stamp)),
    );
  }

  /// Signs [content] for a P-256 client signature.
  ///
  /// ML-DSA keys stamp API requests through [stamp]. The API does not accept
  /// an ML-DSA client signature yet.
  Future<String> sign(String content, SignatureFormat format) async {
    if (algorithm != ApiKeyAlgorithm.p256) {
      throw Exception('sign only supports P-256 API keys');
    }
    return signWithApiKey(apiPublicKey, apiPrivateKey, content, format: format);
  }
}
