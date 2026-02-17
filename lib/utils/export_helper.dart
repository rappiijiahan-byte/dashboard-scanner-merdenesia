import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../services/database_helper.dart';
import '../utils/watermark_helper.dart';

class ExportHelper {
  final DatabaseHelper _dbHelper = DatabaseHelper();

  /// Export all documents organized by category folders
  /// Returns the export directory path
  Future<String> exportAllDocuments({
    bool includeWatermark = false,
    void Function(int current, int total)? onProgress,
  }) async {
    final dir = await getExternalStorageDirectory();
    if (dir == null) throw Exception('Tidak bisa mengakses penyimpanan');

    final exportDir = Directory(p.join(dir.path, 'Arsip_Desa'));
    if (await exportDir.exists()) {
      await exportDir.delete(recursive: true);
    }
    await exportDir.create(recursive: true);

    final archives = await _dbHelper.getArchives();
    final categories = await _dbHelper.getCategories();

    // Create category folders
    for (final cat in categories) {
      final catDir = Directory(p.join(exportDir.path, _sanitizeName(cat.name)));
      await catDir.create(recursive: true);
    }

    // Copy files to appropriate folders
    for (int i = 0; i < archives.length; i++) {
      final archive = archives[i];
      final categoryName = archive.categoryName ?? 'Lainnya';
      final targetDir = p.join(exportDir.path, _sanitizeName(categoryName));

      await Directory(targetDir).create(recursive: true);

      final sourceFile = File(archive.filePath);
      if (await sourceFile.exists()) {
        final fileName = '${_sanitizeName(archive.title)}${p.extension(archive.filePath)}';
        await sourceFile.copy(p.join(targetDir, fileName));
      }

      onProgress?.call(i + 1, archives.length);
    }

    return exportDir.path;
  }

  /// Generate a single PDF from multiple image paths
  static Future<String> generatePdf(
    List<String> imagePaths, {
    String fileName = 'document',
    bool addWatermark = false,
  }) async {
    final pdf = pw.Document();

    for (final imagePath in imagePaths) {
      final file = File(imagePath);
      if (!await file.exists()) continue;

      final imageBytes = await file.readAsBytes();
      final image = pw.MemoryImage(imageBytes);

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (context) {
            return pw.Stack(
              children: [
                pw.Center(
                  child: pw.Image(image, fit: pw.BoxFit.contain),
                ),
                if (addWatermark) WatermarkHelper.buildPdfWatermark(),
              ],
            );
          },
        ),
      );
    }

    final dir = await getApplicationDocumentsDirectory();
    final pdfDir = Directory(p.join(dir.path, 'pdfs'));
    await pdfDir.create(recursive: true);

    final outputPath = p.join(
        pdfDir.path, '${fileName}_${DateTime.now().millisecondsSinceEpoch}.pdf');
    final file = File(outputPath);
    await file.writeAsBytes(await pdf.save());

    return outputPath;
  }

  String _sanitizeName(String name) {
    return name.replaceAll(RegExp(r'[^\w\s-]'), '').replaceAll(' ', '_');
  }
}
