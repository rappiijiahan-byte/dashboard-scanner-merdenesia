import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import '../../models/archive.dart';
import '../../services/database_helper.dart';

class ArchiveDetailScreen extends StatefulWidget {
  final int archiveId;

  const ArchiveDetailScreen({super.key, required this.archiveId});

  @override
  State<ArchiveDetailScreen> createState() => _ArchiveDetailScreenState();
}

class _ArchiveDetailScreenState extends State<ArchiveDetailScreen> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  Archive? _archive;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadArchive();
  }

  Future<void> _loadArchive() async {
    final archive = await _dbHelper.getArchiveById(widget.archiveId);
    if (mounted) {
      setState(() {
        _archive = archive;
        _isLoading = false;
      });
    }
  }

  Future<void> _shareDocument() async {
    if (_archive == null) return;
    final file = File(_archive!.filePath);
    if (await file.exists()) {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(_archive!.filePath)],
          text: _archive!.title,
        ),
      );
    }
  }

  Future<void> _deleteDocument() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Dokumen'),
        content: const Text(
            'Apakah Anda yakin ingin menghapus dokumen ini? Tindakan ini tidak bisa dibatalkan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true && _archive != null) {
      await _dbHelper.deleteArchive(_archive!.id!);

      // Delete files
      try {
        final file = File(_archive!.filePath);
        if (await file.exists()) await file.delete();
        if (_archive!.thumbnailPath != null) {
          final thumb = File(_archive!.thumbnailPath!);
          if (await thumb.exists()) await thumb.delete();
        }
      } catch (_) {}

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Dokumen berhasil dihapus'),
            backgroundColor: Color(0xFF16A34A),
          ),
        );
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_archive == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail')),
        body: const Center(child: Text('Dokumen tidak ditemukan')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Dokumen'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined, size: 22),
            onPressed: _shareDocument,
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 22, color: Colors.red),
            onPressed: _deleteDocument,
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Document Preview
            Container(
              width: double.infinity,
              height: 400,
              color: isDark ? Colors.grey.shade900 : Colors.grey.shade100,
              child: _archive!.thumbnailPath != null &&
                      File(_archive!.thumbnailPath!).existsSync()
                  ? InteractiveViewer(
                      minScale: 0.5,
                      maxScale: 5.0,
                      child: Image.file(
                        File(_archive!.thumbnailPath!),
                        fit: BoxFit.contain,
                      ),
                    )
                  : Icon(
                      Icons.description_outlined,
                      size: 64,
                      color: Colors.grey.shade400,
                    ),
            ),

            // Metadata
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _archive!.title,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 16),

                  _buildInfoRow(Icons.category_outlined, 'Kategori',
                      _archive!.categoryName ?? '-', isDark),
                  if (_archive!.nikOwner != null)
                    _buildInfoRow(Icons.person_outline, 'NIK Pemilik',
                        _archive!.nikOwner!, isDark),
                  _buildInfoRow(Icons.calendar_today_outlined, 'Tanggal Scan',
                      DateFormat('dd MMMM yyyy, HH:mm').format(_archive!.createdAt), isDark),
                  if (_archive!.fileSize != null)
                    _buildInfoRow(Icons.storage_outlined, 'Ukuran File',
                        _formatFileSize(_archive!.fileSize!), isDark),
                  _buildInfoRow(
                    _archive!.isVerified == 1
                        ? Icons.verified
                        : Icons.pending_outlined,
                    'Status',
                    _archive!.isVerified == 1
                        ? 'Terverifikasi'
                        : 'Belum Diverifikasi',
                    isDark,
                  ),

                  // OCR Content
                  if (_archive!.ocrContent != null &&
                      _archive!.ocrContent!.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Text(
                      'Isi Teks (OCR)',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF1E2433)
                            : Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isDark
                              ? Colors.grey.shade800
                              : Colors.grey.shade200,
                        ),
                      ),
                      child: SelectableText(
                        _archive!.ocrContent!,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.6,
                          color:
                              isDark ? Colors.grey.shade300 : Colors.grey.shade700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(
      IconData icon, String label, String value, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Colors.grey.shade500),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey.shade500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
