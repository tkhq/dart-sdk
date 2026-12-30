/// Import this instead of native.dart or web.dart.
library;

export 'common.dart';
export 'web.dart'
    if (dart.library.ffi) 'native.dart'
    show publicKey, sign, verify;
