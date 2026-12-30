import 'dart:convert';
import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:turnkey_api_key_stamper/src/mldsa/mldsa44.dart' as mldsa;
import 'package:turnkey_api_key_stamper/src/mldsa/native.dart' show signWithRnd;

// Same vector as the Kotlin and Swift SDKs.
const _seedHex =
    '000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f';
const _publicKeyHex =
    'd7b2b47254aae0db45e7930d4a98d2c97d8f1397d1789dafa17024b316e9bec94fc9946d42f19b79a7413bbaa33e7149cb42ed5115693ac041facb988adeb5fe0e1d8631184995b592c397d2294e2e14f90aa414ba3826899ac43f4cccacbc26e9a832b95118d5cb433cbef9660b00138e0817f61e762ca274c36ad554eb22aac1162e4ab01acba1e38c4efd8f80b65b333d0f72e55dfe71ce9c1ebb9889e7c56106c0fd73803a2aecfeafded7aa3cb2ceda54d12bd8cd36a78cf975943b47abd25e880ac452e5742ed1e8d1a82afa86e590c758c15ae4d2840d92bca1a5090f40496597fca7d8b9513f1a1bda6e950aaa98de467507d4a4f5a4f0599216582c3572f62eda8905ab3581670c4a02777a33e0ca7295fd8f4ff6d1a0a3a7683d65f5f5f7fc60da023e826c5f92144c02f7d1ba1075987553ea9367fcd76d990b7fa99cd45afdb8836d43e459f5187df058479709a01ea6835935fa70460990cd3dc1ba401ba94bab1dde41ac67ab3319dcaca06048d4c4eef27ee13a9c17d0538f430f2d642dc2415660de78877d8d8abc72523978c042e4285f4319846c44126242976844c10e556ba215b5a719e59d0c6b2a96d39859071fdcc2cde7524a7bedae54e85b318e854e8fe2b2f3edfac9719128270aafd1e5044c3a4fdafd9ff31f90784b8e8e4596144a0daf586511d3d9962b9ea95af197b4e5fc60f2b1ed15de3a5bef5f89bdc79d91051d9b2816e74fa54531efdc1cbe74d448857f476bcd58f21c0b653b3b76a4e076a6559a302718555cc63f74859aabab925f023861ca8cd0f7badb2871f67d55326d7451135ad45f4a1ba69118fbb2c8a30eec9392ef3f977066c9add5c710cc647b1514d217d958c7017c3e90fd20c04e674b90486e9370a31a001d32f473979e4906749e7e477fa0b74508f8a5f2378312b83c25bd388ca0b0fff7478baf42b71667edaac97c46b129643e586e5b055a0c211946d4f36e675bed5860fa042a315d9826164d6a9237c35a5fbf495490a5bd4df248b95c4aae7784b605673166ac4245b5b4b082a09e9323e62f2078c5b76783446defd736ad3a3702d49b089844900a61833397bc4419b30d7a97a0b387c1911474c4d41b53e32a977acb6f0ea75db65bb39e59e701e76957def6f2d44559c31a77122b5204e3b5c219f1688b14ed0bc0b801b3e6e82dcd43e9c0e9f41744cd9815bd1bc8820d8bb123f04facd1b1b685dd5a2b1b8dbbf3ed933670f095a180b4f192d08b10b8fabbdfcc2b24518e32eea0a5e0c904ca844780083f3b0cd2d0b8b6af67bc355b9494025dc7b0a78fa80e3a2dbfeb51328851d6078198e9493651ae787ec0251f922ba30e9f51df62a6d72784cf3dd205393176dfa324a512bd94970a36dd34a514a86791f0eb36f0145b09ab64651b4a0313b299611a2a1c48891627598768a3114060ba4443486df51522a1ce88b30985c216f8e6ed178dd567b304a0d4cafba882a28342f17a9aa26ae58db630083d2c358fdf566c3f5d62a428567bc9ea8ce95caa0f35474b0bfa8f339a250ab4dfcf2083be8eefbc1055e18fe15370eecb260566d83ff06b211aaec43ca29b54ccd00f8815a2465ef0b46515cc7e41f3124f09efff739309ab58b29a1459a00bce5038e938c9678f72eb0e4ee5fdaae66d9f8573fc97fc42b4959f4bf8b61d78433e86b0335d6e9191c4d8bf487b3905c108cfd6ac24b0ceb7dcb7cf51f84d0ed687b95eaeb1c533c06f0d97023d92a70825837b59ba6cb7d4e56b0a87c203862ae8f315ba5925e8edefa679369a2202766151f16a965f9f81ece76cc070b55869e4db9784cf05c830b3242c8312';

Uint8List _hex(String s) => Uint8List.fromList([
  for (var i = 0; i < s.length; i += 2)
    int.parse(s.substring(i, i + 2), radix: 16),
]);

String _toHex(Uint8List b) =>
    b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

final _seed = _hex(_seedHex);
final _message = Uint8List.fromList(utf8.encode('{"organizationId":"local"}'));

Uint8List _sign([Uint8List? message]) =>
    mldsa.sign(message ?? _message, _seed).signature;

void main() {
  group('publicKey', () {
    test('fixed seed matches the Kotlin/Swift vector', () {
      expect(_toHex(mldsa.publicKey(_seed)), _publicKeyHex);
    });

    test('is deterministic', () {
      expect(mldsa.publicKey(_seed), mldsa.publicKey(_seed));
    });

    test('different seeds give different keys', () {
      final a = mldsa.publicKey(Uint8List(32)..fillRange(0, 32, 1));
      final b = mldsa.publicKey(Uint8List(32)..fillRange(0, 32, 2));
      expect(a, isNot(b));
    });

    test('rejects a wrong seed length', () {
      expect(() => mldsa.publicKey(Uint8List(31)), throwsArgumentError);
      expect(() => mldsa.publicKey(Uint8List(33)), throwsArgumentError);
    });
  });

  group('sign', () {
    test('returns the seed\'s public key', () {
      expect(_toHex(mldsa.sign(_message, _seed).publicKey), _publicKeyHex);
    });

    test('sizes match FIPS 204', () {
      final result = mldsa.sign(_message, _seed);
      expect(result.publicKey.length, mldsa.mldsa44PublicKeyBytes);
      expect(result.signature.length, mldsa.mldsa44SignatureBytes);
    });

    test('signatures are hedged (random each time)', () {
      final pk = mldsa.publicKey(_seed);
      final a = _sign();
      final b = _sign();
      expect(a, isNot(b));
      expect(mldsa.verify(a, message: _message, publicKey: pk), isTrue);
      expect(mldsa.verify(b, message: _message, publicKey: pk), isTrue);
    });

    test('same rnd gives the same signature', () {
      final rnd = Uint8List(32);
      final a = signWithRnd(_message, _seed, rnd).signature;
      final b = signWithRnd(_message, _seed, rnd).signature;
      expect(a, b);
      final pk = mldsa.publicKey(_seed);
      expect(mldsa.verify(a, message: _message, publicKey: pk), isTrue);
    });

    test('empty message signs and verifies', () {
      final empty = Uint8List(0);
      final pk = mldsa.publicKey(_seed);
      final sig = _sign(empty);
      expect(mldsa.verify(sig, message: empty, publicKey: pk), isTrue);
      expect(mldsa.verify(sig, message: _message, publicKey: pk), isFalse);
    });

    test('rejects a wrong seed length', () {
      expect(() => mldsa.sign(_message, Uint8List(33)), throwsArgumentError);
    });

    test('rejects a wrong rnd length', () {
      expect(
        () => signWithRnd(_message, _seed, Uint8List(31)),
        throwsArgumentError,
      );
    });
  });

  group('verify', () {
    test('accepts a valid signature', () {
      final pk = mldsa.publicKey(_seed);
      expect(mldsa.verify(_sign(), message: _message, publicKey: pk), isTrue);
    });

    test('rejects a changed message', () {
      final pk = mldsa.publicKey(_seed);
      final changed = Uint8List.fromList(
        utf8.encode('{"organizationId":"other"}'),
      );
      expect(mldsa.verify(_sign(), message: changed, publicKey: pk), isFalse);
    });

    test('rejects a flipped signature byte', () {
      final pk = mldsa.publicKey(_seed);
      final sig = _sign()..[0] ^= 0x01;
      expect(mldsa.verify(sig, message: _message, publicKey: pk), isFalse);
    });

    test('rejects another key', () {
      final other = mldsa.publicKey(Uint8List(32)..fillRange(0, 32, 7));
      expect(
        mldsa.verify(_sign(), message: _message, publicKey: other),
        isFalse,
      );
    });

    test('returns false on wrong lengths', () {
      final pk = mldsa.publicKey(_seed);
      final sig = _sign();
      expect(
        mldsa.verify(
          Uint8List.sublistView(sig, 1),
          message: _message,
          publicKey: pk,
        ),
        isFalse,
      );
      expect(
        mldsa.verify(
          sig,
          message: _message,
          publicKey: Uint8List.sublistView(pk, 1),
        ),
        isFalse,
      );
    });
  });
}
