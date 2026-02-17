import 'dart:io';
import 'package:cunning_document_scanner/cunning_document_scanner.dart';

class ScannerService {
  /// Launch the document scanner and return list of scanned image paths.
  /// Supports multi-page scanning.
  Future<List<String>> scanDocument() async {
    try {
      final scannedImages = await CunningDocumentScanner.getPictures(
        isGalleryImportAllowed: true,
      ) ?? [];
      return scannedImages;
    } catch (e) {
      throw Exception('Gagal memindai dokumen: $e');
    }
  }

  /// Check if scanned file exists
  bool fileExists(String path) {
    return File(path).existsSync();
  }
}
