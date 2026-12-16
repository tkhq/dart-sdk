import 'dart:typed_data';

/// Test if a specific bit is set in a BigInt
bool testBit(BigInt n, int i) {
  final m = BigInt.one << i;
  return (n & m) != BigInt.zero;
}

/// Computes the modular square root using the Tonelli-Shanks algorithm.
///
/// Parameters:
/// - [x]: The value to compute the modular square root for.
/// - [p]: The prime modulus.
///
/// Returns:
/// - The modular square root of `x` modulo `p` as a [BigInt].
///
/// Throws:
/// - [ArgumentError]: If `p` is not positive or if a modular square root
///   cannot be found.
/// - [UnsupportedError]: If `p` does not satisfy the condition `p % 4 == 3`.
BigInt modSqrt(BigInt x, BigInt p) {
  if (p <= BigInt.zero) {
    throw ArgumentError("p must be positive");
  }
  final base = x % p;

  // Check if p % 4 == 3 (applies to NIST curves P-256, P-384, and P-521)
  if (testBit(p, 0) && testBit(p, 1)) {
    final q = (p + BigInt.one) >> 2;
    final squareRoot = modPow(base, q, p);
    if ((squareRoot * squareRoot) % p != base) {
      throw ArgumentError("could not find a modular square root");
    }
    return squareRoot;
  }

  // Other elliptic curve types not supported
  throw UnsupportedError("unsupported modulus value");
}

/// Computes modular exponentiation.
///
/// Parameters:
/// - [b]: The base as a [BigInt].
/// - [exp]: The exponent as a [BigInt].
/// - [p]: The modulus as a [BigInt].
///
/// Returns:
/// - The result of `(b^exp) % p` as a [BigInt].
BigInt modPow(BigInt b, BigInt exp, BigInt p) {
  if (exp == BigInt.zero) {
    return BigInt.one;
  }

  BigInt result = b % p;
  final exponentBitString = exp.toRadixString(2);
  for (int i = 1; i < exponentBitString.length; ++i) {
    result = (result * result) % p;
    if (exponentBitString[i] == '1') {
      result = (result * b) % p;
    }
  }
  return result;
}

/// Converts a [BigInt] to a hexadecimal string of a specified length.
///
/// Parameters:
/// - [num]: The [BigInt] value to convert to hexadecimal.
/// - [length]: The desired length of the resulting hexadecimal string.
///
/// Returns:
/// - A zero-padded hexadecimal string representation of [num] with the specified [length].
///
/// Throws:
/// - [ArgumentError]: If the hexadecimal representation of [num] exceeds the specified [length].
String bigIntToHex(BigInt num, int length) {
  final hexString = num.toRadixString(16);
  if (hexString.length > length) {
    throw ArgumentError(
        'Number cannot fit in a hex string of $length characters');
  }
  return hexString.padLeft(length, '0');
}

/// Converts a [BigInt] to a fixed-length [Uint8List].
///
/// Parameters:
/// - [value]: The [BigInt] to convert.
/// - [length]: The desired length of the resulting [Uint8List], in bytes.
///
/// Returns:
/// - A [Uint8List] of the specified length representing the [BigInt] value.
///
/// Throws:
/// - [ArgumentError]: If the [value] cannot be represented within the specified [length].
Uint8List bigIntToFixedLength(BigInt value, int length) {
  final bytes =
      value.toUnsigned(8 * length).toRadixString(16).padLeft(length * 2, '0');
  final result = Uint8List(length);
  for (int i = 0; i < length; i++) {
    result[i] = int.parse(bytes.substring(i * 2, i * 2 + 2), radix: 16);
  }
  return result;
}
