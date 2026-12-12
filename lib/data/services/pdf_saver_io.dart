import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

Future<String> savePdfBytesImpl({
  required Uint8List bytes,
  required String filename,
  String? customDirectoryPath,
}) async {
  final dirPath =
      customDirectoryPath ?? (await getApplicationDocumentsDirectory()).path;
  final file = File(p.join(dirPath, filename));
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}
