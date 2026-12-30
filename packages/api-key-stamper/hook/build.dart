import 'package:code_assets/code_assets.dart';
import 'package:hooks/hooks.dart';
import 'package:native_toolchain_c/native_toolchain_c.dart';

/// Builds mldsa-native and src/shim.c for the target platform.
void main(List<String> args) async {
  await build(args, (input, output) async {
    if (!input.config.buildCodeAssets) return;

    await CBuilder.library(
      name: 'turnkey_mldsa',
      assetName: 'src/mldsa/bindings.dart',
      sources: ['third_party/mldsa-native/mldsa/mldsa_native.c', 'src/shim.c'],
      includes: ['src', 'third_party/mldsa-native'],
      defines: {'MLD_CONFIG_FILE': '"turnkey_mldsa_config.h"'},
    ).run(input: input, output: output);
  });
}
