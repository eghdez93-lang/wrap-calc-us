import 'dart:typed_data';

import 'pdf_saver_io.dart'
    if (dart.library.js_interop) 'pdf_saver_web.dart' as platform;

/// Saves or downloads a generated PDF document and returns a user-facing
/// confirmation message / path.
Future<String> savePdfBytesPlatform({
  required Uint8List bytes,
  required String filename,
  String? customDirectoryPath,
}) {
  return platform.savePdfBytesImpl(
    bytes: bytes,
    filename: filename,
    customDirectoryPath: customDirectoryPath,
  );
}
