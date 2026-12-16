import 'dart:typed_data';
import 'package:turnkey_encoding/turnkey_encoding.dart';

import 'constant.dart';
import 'p256.dart';
import 'package:pointycastle/export.dart';
import 'dart:convert';

// Encrypts data using AES-GCM.
///
/// - [plainTextData]: The plaintext data to encrypt.
/// - [key]: The encryption key (16, 24, or 32 bytes).
/// - [iv]: The 12-byte initialization vector for AES-GCM.
/// - [aad]: Additional authenticated data (optional).
///
/// Returns the ciphertext + 16-byte tag as a single Uint8List.
Uint8List aesGcmEncrypt(
  Uint8List plainTextData,
  Uint8List key,
  Uint8List iv, [
  Uint8List? aad,
]) {
  final cipher = GCMBlockCipher(AESEngine());
  final aeadParams = AEADParameters(
    KeyParameter(key),
    128,
    iv,
    aad ?? Uint8List(0),
  );

  cipher.init(true, aeadParams);
  return cipher.process(plainTextData);
}

/// Decrypts data using AES-GCM.
///
/// - [encryptedData]: The ciphertext + 16-byte tag as a single Uint8List.
/// - [key]: The encryption key (16, 24, or 32 bytes).
/// - [iv]: The 12-byte initialization vector for AES-GCM.
/// - [aad]: Additional authenticated data (optional).
///
/// Returns:
/// - The decrypted plaintext as a `Uint8List`.
Uint8List aesGcmDecrypt(
  Uint8List encryptedData,
  Uint8List key,
  Uint8List iv, [
  Uint8List? aad,
]) {
  final cipher = GCMBlockCipher(AESEngine());
  final aeadParams = AEADParameters(
    KeyParameter(key),
    128,
    iv,
    aad ?? Uint8List(0),
  );

  cipher.init(false, aeadParams);

  try {
    return cipher.process(encryptedData);
  } catch (e) {
    throw Exception('AES-GCM decryption failed: $e');
  }
}

/// Build labeled info for HKDF operations.
///
/// - [label]: The label to use as a `Uint8List`.
/// - [info]: Additional information as a `Uint8List`.
/// - [suiteId]: The suite identifier as a `Uint8List`.
/// - [len]: The output length.
///
/// Returns a `Uint8List` containing the labeled info.
Uint8List buildLabeledInfo(
  Uint8List label,
  Uint8List info,
  Uint8List suiteId,
  int len,
) {
  const suiteIdStartIndex =
      9; // first two are reserved for length bytes (unused in this case), the next 7 are for the HPKE_VERSION, then the suiteId starts at 9
  final result = Uint8List(
      suiteIdStartIndex + suiteId.length + label.length + info.length);

  // this isn’t an error, we’re starting at index 2 because the first two bytes should be 0. See <https://github.com/dajiaji/hpke-js/blob/1e7fb1372fbcdb6d06bf2f4fa27ff676329d633e/src/kdfs/hkdf.ts#L41> for reference.
  result[0] = 0;
  result[1] = len;

  result.setRange(2, suiteIdStartIndex, HPKE_VERSION);

  result.setRange(
      suiteIdStartIndex, suiteIdStartIndex + suiteId.length, suiteId);

  final labelStartIndex = suiteIdStartIndex + suiteId.length;
  result.setRange(labelStartIndex, labelStartIndex + label.length, label);

  final infoStartIndex = labelStartIndex + label.length;
  result.setRange(infoStartIndex, infoStartIndex + info.length, info);

  return result;
}

/// Build labeled Initial Key Material (IKM).
///
/// - [label]: The label to use.
/// - [ikm]: The input key material.
/// - [suiteId]: The suite identifier.
///
/// Returns a `Uint8List` representing the labeled IKM.
Uint8List buildLabeledIkm(Uint8List label, Uint8List ikm, Uint8List suiteId) {
  final combinedLength =
      HPKE_VERSION.length + suiteId.length + label.length + ikm.length;
  final ret = Uint8List(combinedLength);
  var offset = 0;

  ret.setRange(offset, offset + HPKE_VERSION.length, HPKE_VERSION);
  offset += HPKE_VERSION.length;

  ret.setRange(offset, offset + suiteId.length, suiteId);
  offset += suiteId.length;

  ret.setRange(offset, offset + label.length, label);
  offset += label.length;

  ret.setRange(offset, offset + ikm.length, ikm);

  return ret;
}

/// Creates additional associated data (AAD) for AES-GCM decryption.
///
/// - [senderPubBuf]: A `Uint8List` representing the sender's public key.
/// - [receiverPubBuf]: A `Uint8List` representing the receiver's public key.
///
/// Returns:
/// - A `Uint8List` containing the concatenation of the sender and receiver public keys.
Uint8List buildAdditionalAssociatedData(
    Uint8List senderPubBuf, Uint8List receiverPubBuf) {
  return Uint8List.fromList([...senderPubBuf, ...receiverPubBuf]);
}

/// Generate a Key Encapsulation Mechanism (KEM) context.
///
/// - [encappedKeyBuf]: The encapsulated key buffer as a `Uint8List`.
/// - [publicKey]: The public key as a hexadecimal string.
///
/// Returns a `Uint8List` representing the KEM context.
Uint8List getKemContext(Uint8List encappedKeyBuf, String publicKey) {
  final publicKeyArray = uint8ArrayFromHexString(publicKey);

  final kemContext = Uint8List(encappedKeyBuf.length + publicKeyArray.length);
  kemContext.setRange(0, encappedKeyBuf.length, encappedKeyBuf);
  kemContext.setRange(encappedKeyBuf.length, kemContext.length, publicKeyArray);

  return kemContext;
}

Uint8List hmacSha256(Uint8List key, Uint8List data) {
  final hmac = HMac(SHA256Digest(), 64);
  hmac.init(KeyParameter(key));
  return hmac.process(data);
}

/// HKDF-extract (JS: `extract(sha256, ikm, salt)`).
/// If [salt] is null, uses a zeroed array of length 32 (SHA-256 digest size).
Uint8List hkdfExtract(Uint8List ikm, [Uint8List? salt]) {
  const hashLen = 32; // for SHA-256
  final usedSalt = salt ?? Uint8List(hashLen);
  return hmacSha256(usedSalt, ikm);
}

/// HKDF-expand (JS: `expand(sha256, prk, info, len)`).
/// Produces [length] bytes of output key material.
/// If [info] is null, uses an empty array.
Uint8List hkdfExpand(Uint8List prk, [Uint8List? info, int length = 32]) {
  const hashLen = 32; // for SHA-256
  if (length > 255 * hashLen) {
    throw ArgumentError('length cannot exceed 255 * hashLen');
  }
  final usedInfo = info ?? Uint8List(0);
  final blocks = (length + hashLen - 1) ~/ hashLen;

  final okm = Uint8List(blocks * hashLen);
  Uint8List tBlock = Uint8List(0);

  for (int i = 0; i < blocks; i++) {
    // T(i) = HMAC-Hash(prk, T(i-1) || info || counter)
    final buffer = Uint8List(tBlock.length + usedInfo.length + 1);
    buffer.setAll(0, tBlock);
    buffer.setAll(tBlock.length, usedInfo);
    buffer[buffer.length - 1] = i + 1; // counter
    tBlock = hmacSha256(prk, buffer);
    okm.setAll(i * hashLen, tBlock);
  }
  return okm.sublist(0, length);
}

/// Perform HKDF extract and expand operations.
///
/// - [sharedSecret]: The shared secret used as the salt for the extract phase.
/// - [ikm]: Input key material.
/// - [info]: Context and application-specific information.
/// - [len]: The desired output length in bytes.
///
/// Returns a `Uint8List` containing the derived key of the specified length.
Uint8List extractAndExpand(
  Uint8List sharedSecret,
  Uint8List ikm,
  Uint8List info,
  int len,
) {
  final prk = hkdfExtract(ikm, sharedSecret);
  final okm = hkdfExpand(prk, info, len);
  return okm;
}

/// Formats an HPKE buffer into a JSON string with the encapsulated public key and ciphertext.
///
/// - [encryptedBuf]: The result of `hpkeAuthEncrypt` or `hpkeEncrypt` as a `Uint8List`.
///
/// Returns:
/// - A JSON string with "encappedPublic" and "ciphertext".
String formatHpkeBuf(Uint8List encryptedBuf) {
  final compressedSenderBuf = encryptedBuf.sublist(0, 33);
  final encryptedData = encryptedBuf.sublist(33);

  final encappedKeyBufHex = uint8ArrayToHexString(
    uncompressRawPublicKey(compressedSenderBuf),
  );

  final ciphertextHex = uint8ArrayToHexString(encryptedData);

  return jsonEncode({
    'encappedPublic': encappedKeyBufHex,
    'ciphertext': ciphertextHex,
  });
}

/// Encrypts data using Authenticated Hybrid Public Key Encryption (HPKE) standard.
///
/// - [plainTextBuf]: The plaintext data as a `Uint8List`.
/// - [targetKeyBuf]: The target public key as a `Uint8List`.
/// - [senderPriv]: The sender's private key as a hex string.
///
/// Returns:
/// - The encrypted data as a `Uint8List`.
Uint8List hpkeAuthEncrypt({
  required Uint8List plainTextBuf,
  required Uint8List targetKeyBuf,
  required String senderPriv,
}) {
  try {
    // Authenticated HPKE Mode
    final senderPrivBuf = uint8ArrayFromHexString(senderPriv);
    final senderPubBuf = getPublicKey(senderPrivBuf, isCompressed: false);

    final aad = buildAdditionalAssociatedData(senderPubBuf, targetKeyBuf);

    // Step 1: Generate Shared Secret
    final ss = deriveSS(targetKeyBuf, senderPriv);

    // Step 2: Generate the KEM context
    final kemContext =
        getKemContext(senderPubBuf, uint8ArrayToHexString(targetKeyBuf));

    // Step 3: Build the HKDF inputs for key derivation
    var ikm = buildLabeledIkm(LABEL_EAE_PRK, ss, SUITE_ID_1);
    var info =
        buildLabeledInfo(LABEL_SHARED_SECRET, kemContext, SUITE_ID_1, 32);
    final sharedSecret = extractAndExpand(Uint8List(0), ikm, info, 32);

    // Step 4: Derive the AES key
    ikm = buildLabeledIkm(LABEL_SECRET, Uint8List(0), SUITE_ID_2);
    info = AES_KEY_INFO;
    final key = extractAndExpand(sharedSecret, ikm, info, 32);

    // Step 5: Derive the initialization vector
    info = IV_INFO;
    final iv = extractAndExpand(sharedSecret, ikm, info, 12);

    // Step 6: Encrypt the data using AES-GCM
    final encryptedData = aesGcmEncrypt(plainTextBuf, key, iv, aad);

    // Step 7: Concatenate the encapsulated key and the encrypted data for output
    final compressedSenderBuf = compressRawPublicKey(senderPubBuf);
    final result = Uint8List(compressedSenderBuf.length + encryptedData.length)
      ..setAll(0, compressedSenderBuf)
      ..setAll(compressedSenderBuf.length, encryptedData);

    return result;
  } catch (error) {
    throw ArgumentError('Unable to perform hpkeAuthEncrypt: $error');
  }
}

/// HPKE Encrypt Function
/// Encrypts data using the Hybrid Public Key Encryption (HPKE) standard (RFC 9180).
///
/// - [plainTextBuf]: The plaintext data to encrypt as a `Uint8List`.
/// - [targetKeyBuf]: The recipient's public key as an uncompressed `Uint8List` (in the form `0x04 || x || y`).
///
/// Returns:
/// - The encrypted data as a `Uint8List`, including the encapsulated public key and ciphertext.
///
/// Throws:
/// - [ArgumentError] if encryption fails.
Uint8List hpkeEncrypt({
  required Uint8List plainTextBuf,
  required Uint8List targetKeyBuf,
}) {
  try {
    // Standard HPKE Mode (Ephemeral Key Pair)
    final ephemeralKeyPair = generateP256KeyPair();
    final senderPrivBuf = uint8ArrayFromHexString(ephemeralKeyPair.privateKey);
    final senderPubBuf =
        uint8ArrayFromHexString(ephemeralKeyPair.publicKeyUncompressed);

    final aad = buildAdditionalAssociatedData(senderPubBuf, targetKeyBuf);

    // Step 1: Generate Shared Secret
    final ss = deriveSS(targetKeyBuf, uint8ArrayToHexString(senderPrivBuf));

    // Step 2: Generate the KEM context
    final kemContext =
        getKemContext(senderPubBuf, uint8ArrayToHexString(targetKeyBuf));

    // Step 3: Build the HKDF inputs for key derivation
    var ikm = buildLabeledIkm(LABEL_EAE_PRK, ss, SUITE_ID_1);
    var info =
        buildLabeledInfo(LABEL_SHARED_SECRET, kemContext, SUITE_ID_1, 32);
    final sharedSecret = extractAndExpand(Uint8List(0), ikm, info, 32);

    // Step 4: Derive the AES key
    ikm = buildLabeledIkm(LABEL_SECRET, Uint8List(0), SUITE_ID_2);
    info = AES_KEY_INFO;
    final key = extractAndExpand(sharedSecret, ikm, info, 32);

    // Step 5: Derive the initialization vector
    info = IV_INFO;
    final iv = extractAndExpand(sharedSecret, ikm, info, 12);

    // Step 6: Encrypt the data using AES-GCM
    final encryptedData = aesGcmEncrypt(plainTextBuf, key, iv, aad);

    // Step 7: Concatenate the encapsulated key and the encrypted data for output
    final compressedSenderBuf = compressRawPublicKey(senderPubBuf);
    final result = Uint8List(compressedSenderBuf.length + encryptedData.length)
      ..setAll(0, compressedSenderBuf)
      ..setAll(compressedSenderBuf.length, encryptedData);

    return result;
  } catch (error) {
    throw ArgumentError('Unable to perform hpkeEncrypt: $error');
  }
}

/// HPKE Decrypt Function
/// Decrypts data using the Hybrid Public Key Encryption (HPKE) standard (RFC 9180).
///
/// - [ciphertextBuf]: The ciphertext as a `Uint8List`.
/// - [encappedKeyBuf]: The encapsulated key as a `Uint8List`.
/// - [receiverPriv]: The receiver's private key as a hexadecimal string.
///
/// Returns:
/// - The decrypted data as a `Uint8List`.
Uint8List hpkeDecrypt({
  required Uint8List ciphertextBuf,
  required Uint8List encappedKeyBuf,
  required String receiverPriv,
}) {
  try {
    final receiverPubBuf = getPublicKey(
      uint8ArrayFromHexString(receiverPriv),
      isCompressed: false,
    );

    final aad = buildAdditionalAssociatedData(encappedKeyBuf,
        receiverPubBuf); // Eventually we want users to be able to pass in aad as optional

    // Step 1: Generate the Shared Secret
    final ss = deriveSS(encappedKeyBuf, receiverPriv);

    // Step 2: Generate the KEM context
    final kemContext = getKemContext(
      encappedKeyBuf,
      receiverPubBuf
          .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
          .join(),
    );

    // Step 3: Build the HKDF inputs for key derivation
    final ikmEaePrk = buildLabeledIkm(LABEL_EAE_PRK, ss, SUITE_ID_1);
    final infoSharedSecret =
        buildLabeledInfo(LABEL_SHARED_SECRET, kemContext, SUITE_ID_1, 32);
    final sharedSecret =
        extractAndExpand(Uint8List(0), ikmEaePrk, infoSharedSecret, 32);

    // Step 4: Derive the AES key
    final ikmSecret = buildLabeledIkm(LABEL_SECRET, Uint8List(0), SUITE_ID_2);
    final key = extractAndExpand(sharedSecret, ikmSecret, AES_KEY_INFO, 32);

    // Step 5: Derive the initialization vector
    final iv = extractAndExpand(sharedSecret, ikmSecret, IV_INFO, 12);

    // Step 6: Decrypt the data using AES-GCM
    final decryptedData = aesGcmDecrypt(ciphertextBuf, key, iv, aad);
    return decryptedData;
  } catch (error) {
    throw Exception('Unable to perform hpkeDecrypt: $error');
  }
}
