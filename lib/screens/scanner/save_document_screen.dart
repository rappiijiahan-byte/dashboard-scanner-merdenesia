import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import '../../models/archive.dart';
import '../../models/category.dart';
import '../../services/database_helper.dart';
import '../../utils/export_helper.dart';

class SaveDocumentScreen extends StatefulWidget {
  final List<String> imagePaths;

  const SaveDocumentScreen({super.key, required this.imagePaths});

  @override
  State<SaveDocumentScreen> createState() => _SaveDocumentScreenState();
}

class _SaveDocumentScreenState extends State<SaveDocumentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _nikController = TextEditingController();
  final DatabaseHelper _dbHelper = DatabaseHelper();

  List<Category> _categories = [];
  int? _selectedCategoryId;
  bool _addWatermark = false;
  bool _isSaving = false;
  bool _isRunningOcr = false;
  String _ocrResult = '';

  @override
  void initState() {
    super.initState();
    _loadCategories();
    _runOcr();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _nikController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    final categories = await _dbHelper.getCategories();
    if (mounted) {
      setState(() {
        _categories = categories;
        if (categories.isNotEmpty) {
          _selectedCategoryId = categories.first.id;
        }
      });
    }
  }

  Future<void> _runOcr() async {
    setState(() => _isRunningOcr = true);
    try {
      final textRecognizer = TextRecognizer();
      final buffer = StringBuffer();

      for (final path in widget.imagePaths) {
        final inputImage = InputImage.fromFilePath(path);
        final recognized = await textRecognizer.processImage(inputImage);
        buffer.writeln(recognized.text);
      }

      await textRecognizer.close();

      if (mounted) {
        setState(() {
          _ocrResult = buffer.toString().trim();
          _isRunningOcr = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isRunningOcr = false);
      }
    }
  }

  Future<void> _saveDocument() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      // Copy images to app directory
      final appDir = await getApplicationDocumentsDirectory();
      final docDir = Directory(p.join(appDir.path, 'documents'));
      await docDir.create(recursive: true);

      final List<String> savedPaths = [];
      for (final imagePath in widget.imagePaths) {
        final fileName = '${DateTime.now().millisecondsSinceEpoch}_${savedPaths.length}${p.extension(imagePath)}';
        final newPath = p.join(docDir.path, fileName);
        await File(imagePath).copy(newPath);
        savedPaths.add(newPath);
      }

      // Generate PDF from all pages
      final pdfPath = await ExportHelper.generatePdf(
        savedPaths,
        fileName: _titleController.text.replaceAll(' ', '_'),
        addWatermark: _addWatermark,
      );

      // Calculate file size
      final pdfFile = File(pdfPath);
      final fileSize = await pdfFile.length();

      // Save to database
      final archive = Archive(
        title: _titleController.text.trim(),
        nikOwner: _nikController.text.trim().isEmpty
            ? null
            : _nikController.text.trim(),
        categoryId: _selectedCategoryId,
        filePath: pdfPath,
        thumbnailPath: savedPaths.first,
        ocrContent: _ocrResult.isEmpty ? null : _ocrResult,
        dusun: 'Merden',
        fileSize: fileSize,
      );

      await _dbHelper.insertArchive(archive);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Dokumen berhasil disimpan!'),
            backgroundColor: Color(0xFF16A34A),
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Simpan Dokumen'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Document Preview
              SizedBox(
                height: 180,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: widget.imagePaths.length,
                  separatorBuilder: (context, i) => const SizedBox(width: 12),
                  itemBuilder: (_, index) {
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: AspectRatio(
                        aspectRatio: 3 / 4,
                        child: Image.file(
                          File(widget.imagePaths[index]),
                          fit: BoxFit.cover,
                        ),
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '${widget.imagePaths.length} halaman',
                  style: Theme.of(context).textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ),

              const SizedBox(height: 24),

              // Title Field
              Text('Judul Dokumen',
                  style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  hintText: 'Contoh: KK Wahyu Hidayatulloh',
                  prefixIcon: Icon(Icons.title, size: 20),
                ),
                validator: (value) =>
                    value?.trim().isEmpty == true ? 'Judul wajib diisi' : null,
              ),

              const SizedBox(height: 16),

              // NIK Field
              Text('NIK Pemilik (Opsional)',
                  style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              TextFormField(
                controller: _nikController,
                keyboardType: TextInputType.number,
                maxLength: 16,
                decoration: const InputDecoration(
                  hintText: 'Contoh: 3301234567890001',
                  prefixIcon: Icon(Icons.person_outline, size: 20),
                  counterText: '',
                ),
              ),

              const SizedBox(height: 16),

              // Category Selector
              Text('Kategori', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E2433) : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark ? Colors.grey.shade700 : Colors.grey.shade200,
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    isExpanded: true,
                    value: _selectedCategoryId,
                    items: _categories
                        .map((cat) => DropdownMenuItem<int>(
                              value: cat.id,
                              child: Text(cat.name),
                            ))
                        .toList(),
                    onChanged: (value) {
                      setState(() => _selectedCategoryId = value);
                    },
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Watermark Toggle
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E2433) : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark ? Colors.grey.shade700 : Colors.grey.shade200,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.verified,
                          color: Colors.red, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Watermark Stempel',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'SEKRETARIAT PEMERINTAH DESA MERDEN',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey.shade500,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: _addWatermark,
                      onChanged: (value) {
                        setState(() => _addWatermark = value);
                      },
                      activeThumbColor: Theme.of(context).colorScheme.primary,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // OCR Status
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E2433) : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark ? Colors.grey.shade700 : Colors.grey.shade200,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .primary
                            .withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        _isRunningOcr ? Icons.hourglass_top : Icons.text_fields,
                        color: Theme.of(context).colorScheme.primary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pembacaan Teks (OCR)',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _isRunningOcr
                                ? 'Sedang membaca teks...'
                                : _ocrResult.isNotEmpty
                                    ? '${_ocrResult.length} karakter terdeteksi'
                                    : 'Tidak ada teks terdeteksi',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_isRunningOcr)
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    if (!_isRunningOcr && _ocrResult.isNotEmpty)
                      const Icon(Icons.check_circle,
                          color: Color(0xFF16A34A), size: 20),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              // Save Button
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _saveDocument,
                  style: ElevatedButton.styleFrom(
                    elevation: 8,
                    shadowColor: Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.3),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.save_alt, size: 20),
                            SizedBox(width: 8),
                            Text('Simpan Dokumen'),
                          ],
                        ),
                ),
              ),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}
