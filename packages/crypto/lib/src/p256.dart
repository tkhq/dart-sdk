import 'dart:math';
import 'dart:typed_data';

import 'package:pointycastle/export.dart';
import 'package:turnkey_encoding/turnkey_encoding.dart';

import 'constant.dart';
import 'math.dart';
import 'type.dart';

/// Accepts a public key `Uint8List` and returns a `Uint8List` with the compressed version of the public key.
///
/// - [rawPublicKey]: The uncompressed public key as a `Uint8List` in the form `0x04 || x || y`.
///
/// Returns:
/// - The compressed public key as a `Uint8List` in the form `0x02/0x03 || x`.
Uint8List compressRawPublicKey(Uint8List rawPublicKey) {
  if (rawPublicKey.isEmpty || rawPublicKey[0] != 0x04) {
    throw ArgumentError('Invalid uncompressed public key format.');
  }

  final len = rawPublicKey.length;

  // Drop the y-coordinate
  // Uncompressed key is in the form 0x04 || x || y
  // `(len + 1) ~/ 2` calculates the length of the compressed key (x-coordinate only)
  final xBytes = rawPublicKey.sublist(1, (len + 1) ~/ 2);

  // Encode the parity of `y` in the first byte
  // `rawPublicKey[len - 1] & 0x01` tests for the parity of the y-coordinate
  // It returns 0x00 for even or 0x01 for odd
  // Then `0x02 | <parity test result>` results in either 0x02 (even) or 0x03 (odd)
  final yParity = rawPublicKey[len - 1] & 0x01;

  final compressedKey = Uint8List(xBytes.length + 1);
  compressedKey[0] = 0x02 | yParity;
  compressedKey.setAll(1, xBytes);

  return compressedKey;
}

/// Uncompresses a raw elliptic curve public key.
///
/// Parameters:
/// - [rawPublicKey]: A [Uint8List] containing the compressed public key in SEC1 format.
///
/// Returns:
/// - A [Uint8List] containing the uncompressed public key in SEC1 format.
///
/// Throws:
/// - [ArgumentError]: If the x or y coordinate of the public key is out of range.
Uint8List uncompressRawPublicKey(Uint8List rawPublicKey) {
  // point[0] must be 2 (false) or 3 (true).
  // this maps to the initial "02" or "03" prefix
  final lsb = rawPublicKey[0] == 3;
  final x =
      BigInt.parse(uint8ArrayToHexString(rawPublicKey.sublist(1)), radix: 16);

  // https://nvlpubs.nist.gov/nistpubs/FIPS/NIST.FIPS.186-4.pdf (Appendix D).
  final p = BigInt.parse(
      "115792089210356248762697446949407573530086143415290314195533631308867097853951");
  final b = BigInt.parse(
      "5ac635d8aa3a93e7b3ebbd55769886bc651d06b0cc53b0f63bce3c3e27d2604b",
      radix: 16);
  final a = p - BigInt.from(3);

  // Now compute y based on x
  final rhs = ((x * x + a) * x + b) % p;
  BigInt y = modSqrt(rhs, p);
  if (lsb != testBit(y, 0)) {
    y = (p - y) % p;
  }

  if (x < BigInt.zero || x >= p) {
    throw ArgumentError("x is out of range");
  }
  if (y < BigInt.zero || y >= p) {
    throw ArgumentError("y is out of range");
  }

  final uncompressedHexString = "04" + bigIntToHex(x, 64) + bigIntToHex(y, 64);
  return uint8ArrayFromHexString(uncompressedHexString);
}

/// Generates a P-256 key pair.
///
/// Returns a [P256KeyPair]. [P256KeyPair.publicKey] is compressed.
/// [P256KeyPair.publicKeyUncompressed] is the SEC1 `04 || x || y` form.
P256KeyPair generateP256KeyPair() {
  final random = Random.secure();
  final privateKey = Uint8List(32);
  for (int i = 0; i < 32; i++) {
    privateKey[i] = random.nextInt(256);
  }

  final publicKey = getPublicKey(privateKey, isCompressed: true);
  final publicKeyUncompressed =
      uint8ArrayToHexString(uncompressRawPublicKey(publicKey));

  return P256KeyPair(
    privateKey: uint8ArrayToHexString(privateKey),
    publicKey: uint8ArrayToHexString(publicKey),
    publicKeyUncompressed: publicKeyUncompressed,
  );
}

/// Derives the public key from a private key using the P-256 curve.
///
/// - [privateKey]: The private key as a `Uint8List` or a hexadecimal string.
/// - [isCompressed]: Specifies whether to return a compressed or uncompressed public key. Defaults to true.
///
/// Returns:
/// - The public key as a `Uint8List` in the specified format.
Uint8List getPublicKey(dynamic privateKey, {bool isCompressed = true}) {
  Uint8List privKeyBytes;
  if (privateKey is String) {
    if (privateKey.length != 64) {
      throw ArgumentError('Private key must be a 32-byte hexadecimal string.');
    }
    privKeyBytes = Uint8List.fromList(List<int>.generate(privateKey.length ~/ 2,
        (i) => int.parse(privateKey.substring(i * 2, i * 2 + 2), radix: 16)));
  } else if (privateKey is Uint8List) {
    if (privateKey.length != 32) {
      throw ArgumentError('Private key must be exactly 32 bytes.');
    }
    privKeyBytes = privateKey;
  } else {
    throw ArgumentError(
        'Private key must be a Uint8List or a hexadecimal string.');
  }

  final domain = ECDomainParameters('secp256r1');

  final privateKeyValue = BigInt.parse(
      privKeyBytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join(),
      radix: 16);
  final privateKeyParam = ECPrivateKey(privateKeyValue, domain);
  final publicKeyPoint = domain.G * privateKeyParam.d;

  if (publicKeyPoint == null) {
    throw StateError('Failed to compute public key.');
  }

  if (isCompressed) {
    return Uint8List.fromList(publicKeyPoint.getEncoded(true));
  } else {
    return Uint8List.fromList(publicKeyPoint.getEncoded(false));
  }
}

/// Loads an ECDSA public key from a raw format for signature verification.
///
/// - [publicKeyBytes]: The raw public key bytes as a `Uint8List`.
///
/// Returns:
/// - An `ECPublicKey` object representing the decoded public key on the P-256 curve.
///
/// Throws:
/// - [ArgumentError] if the provided public key bytes are invalid.
ECPublicKey loadPublicKey(Uint8List publicKeyBytes) {
  final domain = ECDomainParameters('prime256v1');
  final ecPoint = domain.curve.decodePoint(publicKeyBytes);
  if (ecPoint == null) {
    throw ArgumentError('Invalid public key bytes.');
  }
  return ECPublicKey(ecPoint, domain);
}

/// Derive the Diffie-Hellman shared secret (ECDH) using the P-256 curve.
///
/// - [encappedKeyBuf]: The ephemeral public key as a `Uint8List` (compressed or uncompressed).
/// - [priv]: The private key as a 32-byte hexadecimal string.
///
/// Returns the shared secret as a `Uint8List` (32 bytes X-coordinate).
Uint8List deriveSS(Uint8List encappedKeyBuf, String priv) {
  // Validate that the private key is exactly 32 bytes (64 hex characters)
  // We do this to be consistent with the javascript implementation
  if (priv.length != 64) {
    throw ArgumentError('Private key must be exactly 32 bytes.');
  }

  final domain = ECDomainParameters('secp256r1');
  final privateKeyValue = BigInt.parse(priv, radix: 16);

  if (privateKeyValue <= BigInt.zero || privateKeyValue >= domain.n) {
    throw ArgumentError(
        'Private key is invalid or out of range for the curve.');
  }

  final privateKey = ECPrivateKey(privateKeyValue, domain);

  final pubPoint = domain.curve.decodePoint(encappedKeyBuf);
  if (pubPoint == null) {
    throw ArgumentError('Invalid public key bytes.');
  }

  final sharedPoint = pubPoint * privateKey.d!;
  if (sharedPoint == null || sharedPoint.x == null) {
    throw ArgumentError('Failed to compute the shared point.');
  }

  final xBytes = bigIntToFixedLength(sharedPoint.x!.toBigInteger()!, 32);

  if (xBytes.length != 32) {
    throw StateError('Invalid shared secret length.');
  }

  // Return only the X-coordinate as the shared secret
  return Uint8List.fromList(xBytes);
}

/// Converts a DER-encoded ECDSA signature into a normalized `Uint8List` format
/// with 32-byte r and s components concatenated.
///
/// - [derSignature]: The DER-encoded ECDSA signature as a hexadecimal string.
///
/// Returns:
/// - A `Uint8List` containing the normalized 32-byte r and s components concatenated.
///
/// Throws:
/// - [ArgumentError] if the DER signature format is invalid or improperly tagged.
Uint8List fromDerSignature(String derSignature) {
  final derSignatureBuf = uint8ArrayFromHexString(derSignature);

  // Check and skip the sequence tag (0x30)
  int index = 2;

  // Parse 'r' and check for integer tag (0x02)
  if (derSignatureBuf[index] != 0x02) {
    throw ArgumentError('Invalid tag for r');
  }
  index++; // Move past the INTEGER tag
  final rLength = derSignatureBuf[index];
  index++; // Move past the length byte
  final r = derSignatureBuf.sublist(index, index + rLength);
  index += rLength; // Move to the start of s

  // Parse 's' and check for integer tag (0x02)
  if (derSignatureBuf[index] != 0x02) {
    throw ArgumentError('Invalid tag for s');
  }
  index++; // Move past the INTEGER tag
  final sLength = derSignatureBuf[index];
  index++; // Move past the length byte
  final s = derSignatureBuf.sublist(index, index + sLength);

  // Normalize 'r' and 's' to 32 bytes each
  final rPadded = normalizePadding(r, 32);
  final sPadded = normalizePadding(s, 32);

  return Uint8List.fromList([...rPadded, ...sPadded]);
}

/// Verifies a signature from a Turnkey enclave using ECDSA and SHA-256.
///
/// - [enclaveQuorumPublic]: The public key of the enclave signer as a hexadecimal string.
/// - [publicSignature]: The ECDSA signature in DER format as a hexadecimal string.
/// - [signedData]: The data that was signed as a hexadecimal string.
/// - [dangerouslyOverrideSignerPublicKey]: (Optional) The public key to verify against, overriding the default signer enclave key.
///
/// Returns:
/// - `true` if the signature is valid; otherwise, throws an error.
///
/// Throws:
/// - [ArgumentError] if the public key does not match the expected signer public key.
/// - [Exception] if the signature verification fails.
bool verifyEnclaveSignature({
  required String enclaveQuorumPublic,
  required String publicSignature,
  required String signedData,
  String? dangerouslyOverrideSignerPublicKey,
}) {
  final expectedSignerPublicKey =
      dangerouslyOverrideSignerPublicKey ?? PRODUCTION_SIGNER_PUBLIC_KEY;

  if (enclaveQuorumPublic != expectedSignerPublicKey) {
    throw ArgumentError(
      'Expected signer key ${dangerouslyOverrideSignerPublicKey ?? PRODUCTION_SIGNER_PUBLIC_KEY} '
      'does not match signer key from bundle: $enclaveQuorumPublic',
    );
  }

  final encryptionQuorumPublicBuf =
      uint8ArrayFromHexString(enclaveQuorumPublic);
  final quorumKey = loadPublicKey(encryptionQuorumPublicBuf);

  // The ECDSA signature is ASN.1 DER encoded but WebCrypto uses raw format
  final publicSignatureBuf = fromDerSignature(publicSignature);
  final signedDataBuf = uint8ArrayFromHexString(signedData);
  final verifier = Signer('SHA-256/ECDSA')
    ..init(false, PublicKeyParameter<ECPublicKey>(quorumKey));

  final signature = ECSignature(
    BigInt.parse(
      publicSignatureBuf
          .sublist(0, 32)
          .map((b) => b.toRadixString(16).padLeft(2, '0'))
          .join(),
      radix: 16,
    ),
    BigInt.parse(
      publicSignatureBuf
          .sublist(32)
          .map((b) => b.toRadixString(16).padLeft(2, '0'))
          .join(),
      radix: 16,
    ),
  );

  return verifier.verifySignature(signedDataBuf, signature);
}
