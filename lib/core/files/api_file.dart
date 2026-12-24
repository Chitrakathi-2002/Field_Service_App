import 'dart:typed_data';

/// A file the server made: a report or an invoice.
class ApiFile {
  final String name;
  final String mimeType;
  final Uint8List bytes;

  const ApiFile({required this.name, required this.mimeType, required this.bytes});
}
