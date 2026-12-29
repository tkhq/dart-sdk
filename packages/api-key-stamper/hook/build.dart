import 'package:code_assets/code_assets.dart';
import 'package:hooks/hooks.dart';
import 'package:native_toolchain_c/native_toolchain_c.dart';

/// Compiles the vendored mldsa-native library and Turnkey's C shim into a
/// native library for the target platform.
///
/// See third_party/mldsa-native/VENDORED.md. Only portable C is built; the
/// configuration lives in src/turnkey_mldsa_config.h.
void main(List<String> args) async {
  await build(args, (input, output) async {
    if (!input.config.buildCodeAssets) return;

    await CBuilder.library(
      name: 'turnkey_mldsa',
      // Must match the Dart file that declares the @Native bindings.
      assetName: 'src/mldsa44_bindings.dart',
      sources: ['third_party/mldsa-native/mldsa/mldsa_native.c', 'src/shim.c'],
      includes: ['src', 'third_party/mldsa-native'],
      defines: {'MLD_CONFIG_FILE': '"turnkey_mldsa_config.h"'},
    ).run(input: input, output: output);
  });
}
