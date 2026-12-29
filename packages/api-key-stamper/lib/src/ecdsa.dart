import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:elliptic/elliptic.dart';
import 'package:ecdsa/ecdsa.dart';
import 'package:turnkey_encoding/turnkey_encoding.dart';
import 'package:turnkey_crypto/turnkey_crypto.dart';

import 'api_key_signature.dart';

enum SignatureFormat { der, raw }

String signWithApiKey(
  String publicKey,
  String privateKey,
  String content, {
  SignatureFormat format = SignatureFormat.der,
}) {
  var ec = getP256();

  var ecPrivateKey = PrivateKey.fromHex(ec, privateKey);

  var publicKeyString = ec.privateToPublicKey(ecPrivateKey).toCompressedHex();

  if (publicKeyString != publicKey) {
    throw Exception(
      'Bad API key. Expected to get public key $publicKey, got $publicKeyString',
    );
  }

  var bytes = utf8.encode(content);
  var hash = sha256.convert(bytes);

  var sig = deterministicSign(ecPrivateKey, hash.bytes);

  // Enforce low S value. Parity with the JS implementation.
  var curveOrder = ec.n;
  var sBigInt = sig.S;

  sBigInt = curveOrder - sBigInt;
  sig.S = sBigInt;

  if (format == SignatureFormat.raw) {
    final rawBytes = fromDerSignature(sig.toDERHex());
    return uint8ArrayToHexString(rawBytes);
  } else if (format == SignatureFormat.der) {
    return (sig.toDERHex());
  } else {
    throw Exception('Unsupported signature format: $format');
  }
}

/// Signs [content] with a P-256 API key for an `X-Stamp` header.
P256Signature p256StampSignature({
  required String publicKey,
  required String privateKey,
  required String content,
}) => P256Signature(
  publicKeyHex: publicKey,
  derHex: signWithApiKey(publicKey, privateKey, content),
);
