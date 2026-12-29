import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Reads everything stored about the signed-in user, or `null` when the app
/// has no server to read from.
final accountDataReaderProvider =
    Provider<Future<Map<String, Object?>> Function()?>((ref) => null);

/// Saves [bytes] where the user chooses; `false` when they cancel.
final fileSaverProvider =
    Provider<Future<bool> Function(String fileName, Uint8List bytes)>(
      (ref) =>
          (fileName, bytes) async =>
              await FilePicker.saveFile(
                fileName: fileName,
                bytes: bytes,
                mimeType: 'application/json',
              ) !=
              null,
    );

/// Readable JSON for a data export.
Uint8List encodeAccountData(Map<String, Object?> data) =>
    utf8.encode(const JsonEncoder.withIndent('  ').convert(data));
