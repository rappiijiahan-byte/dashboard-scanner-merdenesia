import 'dart:io';
import 'dart:math';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class WatermarkHelper {
  /// Apply circular stamp watermark to an image
  static Future<String> applyWatermark(
    String imagePath, {
    String text = 'SEKRETARIAT PEMERINTAH DESA MERDEN',
    double opacity = 0.3,
  }) async {
    final bytes = await File(imagePath).readAsBytes();
    final original = img.decodeImage(bytes);
    if (original == null) throw Exception('Gagal membaca gambar');

    // Create watermark using image library
    final watermarked = img.copyResize(original,
        width: original.width, height: original.height);

    final centerX = watermarked.width ~/ 2;
    final centerY = watermarked.height ~/ 2;
    final radius = (min(watermarked.width, watermarked.height) * 0.3).toInt();

    // Draw circular stamp border
    final stampColor = img.ColorFloat32.rgba(0.78, 0.0, 0.0, opacity);

    // Draw two concentric circles for stamp effect
    _drawCircle(watermarked, centerX, centerY, radius, stampColor, 3);
    _drawCircle(
        watermarked, centerX, centerY, (radius * 0.85).toInt(), stampColor, 2);

    // Draw text around circle using character positioning
    _drawCircularText(watermarked, text, centerX, centerY,
        (radius * 0.92).toInt(), stampColor);

    // Draw star in center
    _drawStar(watermarked, centerX, centerY, (radius * 0.3).toInt(), stampColor);

    // Save watermarked image
    final dir = await getApplicationDocumentsDirectory();
    final fileName =
        'wm_${DateTime.now().millisecondsSinceEpoch}${p.extension(imagePath)}';
    final outputPath = p.join(dir.path, 'watermarked', fileName);
    await Directory(p.dirname(outputPath)).create(recursive: true);

    final outputBytes = img.encodeJpg(watermarked, quality: 95);
    await File(outputPath).writeAsBytes(outputBytes);

    return outputPath;
  }

  static void _drawCircle(img.Image image, int cx, int cy, int radius,
      img.Color color, int thickness) {
    for (int t = 0; t < thickness; t++) {
      final r = radius + t;
      for (double angle = 0; angle < 360; angle += 0.2) {
        final rad = angle * pi / 180;
        final x = (cx + r * cos(rad)).toInt();
        final y = (cy + r * sin(rad)).toInt();
        if (x >= 0 && x < image.width && y >= 0 && y < image.height) {
          image.setPixel(x, y, color);
        }
      }
    }
  }

  static void _drawCircularText(img.Image image, String text, int cx, int cy,
      int radius, img.Color color) {
    // Simple dot-based text rendering around circle
    final charAngle = 360.0 / (text.length + 4);
    for (int i = 0; i < text.length; i++) {
      final angle = (i * charAngle - 90) * pi / 180;
      final x = (cx + radius * cos(angle)).toInt();
      final y = (cy + radius * sin(angle)).toInt();
      // Draw a small dot for each character position
      for (int dx = -1; dx <= 1; dx++) {
        for (int dy = -1; dy <= 1; dy++) {
          final px = x + dx;
          final py = y + dy;
          if (px >= 0 && px < image.width && py >= 0 && py < image.height) {
            image.setPixel(px, py, color);
          }
        }
      }
    }
  }

  static void _drawStar(
      img.Image image, int cx, int cy, int radius, img.Color color) {
    const points = 5;
    for (int i = 0; i < points; i++) {
      final outerAngle = (i * 72 - 90) * pi / 180;
      final innerAngle = ((i * 72 + 36) - 90) * pi / 180;
      final outerX = (cx + radius * cos(outerAngle)).toInt();
      final outerY = (cy + radius * sin(outerAngle)).toInt();
      final innerX = (cx + radius * 0.4 * cos(innerAngle)).toInt();
      final innerY = (cy + radius * 0.4 * sin(innerAngle)).toInt();
      _drawLine(image, outerX, outerY, innerX, innerY, color);

      final nextOuterAngle = (((i + 1) % points) * 72 - 90) * pi / 180;
      final nextOuterX = (cx + radius * cos(nextOuterAngle)).toInt();
      final nextOuterY = (cy + radius * sin(nextOuterAngle)).toInt();
      _drawLine(image, innerX, innerY, nextOuterX, nextOuterY, color);
    }
  }

  static void _drawLine(
      img.Image image, int x1, int y1, int x2, int y2, img.Color color) {
    final dx = (x2 - x1).abs();
    final dy = (y2 - y1).abs();
    final sx = x1 < x2 ? 1 : -1;
    final sy = y1 < y2 ? 1 : -1;
    var err = dx - dy;
    var x = x1;
    var y = y1;

    while (true) {
      if (x >= 0 && x < image.width && y >= 0 && y < image.height) {
        image.setPixel(x, y, color);
      }
      if (x == x2 && y == y2) break;
      final e2 = 2 * err;
      if (e2 > -dy) {
        err -= dy;
        x += sx;
      }
      if (e2 < dx) {
        err += dx;
        y += sy;
      }
    }
  }

  /// Add watermark to PDF
  static pw.Widget buildPdfWatermark({
    String text = 'SEKRETARIAT PEMERINTAH DESA MERDEN',
  }) {
    return pw.Center(
      child: pw.Opacity(
        opacity: 0.15,
        child: pw.Container(
          width: 250,
          height: 250,
          decoration: pw.BoxDecoration(
            shape: pw.BoxShape.circle,
            border: pw.Border.all(
              color: PdfColors.red,
              width: 3,
            ),
          ),
          child: pw.Center(
            child: pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [
                pw.Container(
                  width: 210,
                  height: 210,
                  decoration: pw.BoxDecoration(
                    shape: pw.BoxShape.circle,
                    border: pw.Border.all(
                      color: PdfColors.red,
                      width: 1.5,
                    ),
                  ),
                  child: pw.Center(
                    child: pw.Padding(
                      padding: const pw.EdgeInsets.all(20),
                      child: pw.Column(
                        mainAxisAlignment: pw.MainAxisAlignment.center,
                        children: [
                          pw.Text(
                            text,
                            style: pw.TextStyle(
                              color: PdfColors.red,
                              fontSize: 10,
                              fontWeight: pw.FontWeight.bold,
                            ),
                            textAlign: pw.TextAlign.center,
                          ),
                          pw.SizedBox(height: 8),
                          pw.Text(
                            '★',
                            style: const pw.TextStyle(
                              color: PdfColors.red,
                              fontSize: 30,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
