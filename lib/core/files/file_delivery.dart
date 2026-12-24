import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import 'api_file.dart';

/// Hands a downloaded file to the user: saved where they choose, or sent through another app.
class FileDelivery {
  const FileDelivery();

  /// In a browser the file is downloaded; from there the user sends it themselves.
  bool get canShare => !kIsWeb;

  /// Returns false when the user closed the "save as" window.
  Future<bool> save(ApiFile file) async {
    final saved = await FilePicker.saveFile(
      fileName: file.name,
      bytes: file.bytes,
      mimeType: file.mimeType,
    );
    // A browser downloads straight away and reports no path.
    return kIsWeb || saved != null;
  }

  /// Opens the system share sheet (WhatsApp, email, Drive...). [origin] is where an iPad
  /// points the sheet to.
  Future<void> share(ApiFile file, {Rect? origin}) => SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(file.bytes, name: file.name, mimeType: file.mimeType)],
      fileNameOverrides: [file.name],
      sharePositionOrigin: origin,
    ),
  );
}

final fileDeliveryProvider = Provider<FileDelivery>((ref) => const FileDelivery());
