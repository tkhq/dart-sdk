/// ML-DSA-44 for the rest of the package. Import this file, not `native.dart`
/// or `web.dart`: the compiler picks `native.dart` where `dart:ffi` exists and
/// `web.dart` otherwise.
library;

export 'common.dart';
export 'web.dart'
    if (dart.library.ffi) 'native.dart'
    show publicKey, sign, verify;
