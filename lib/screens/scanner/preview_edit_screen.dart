import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'save_document_screen.dart';

class PreviewEditScreen extends StatefulWidget {
  final List<String> imagePaths;

  const PreviewEditScreen({super.key, required this.imagePaths});

  @override
  State<PreviewEditScreen> createState() => _PreviewEditScreenState();
}

class _PreviewEditScreenState extends State<PreviewEditScreen> {
  late List<String> _imagePaths;
  int _currentPage = 0;
  String _filterMode = 'original'; // 'original' or 'bw'
  bool _isProcessing = false;
  final Map<String, String> _bwCache = {};

  @override
  void initState() {
    super.initState();
    _imagePaths = List.from(widget.imagePaths);
  }

  Future<void> _rotateCurrentImage() async {
    setState(() => _isProcessing = true);
    try {
      final currentPath = _imagePaths[_currentPage];
      final bytes = await File(currentPath).readAsBytes();
      final original = img.decodeImage(bytes);
      if (original == null) return;

      final rotated = img.copyRotate(original, angle: 90);
      final dir = await getTemporaryDirectory();
      final fileName = 'rot_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final outputPath = p.join(dir.path, fileName);
      await File(outputPath).writeAsBytes(img.encodeJpg(rotated, quality: 95));

      // Clear BW cache for this image since it changed
      _bwCache.remove(currentPath);

      setState(() {
        _imagePaths[_currentPage] = outputPath;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memutar gambar: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<String> _convertToBW(String imagePath) async {
    if (_bwCache.containsKey(imagePath)) {
      return _bwCache[imagePath]!;
    }

    setState(() => _isProcessing = true);

    try {
      final bytes = await File(imagePath).readAsBytes();
      final original = img.decodeImage(bytes);
      if (original == null) throw Exception('Gagal membaca gambar');

      final grayscale = img.grayscale(original);
      final enhanced = img.adjustColor(grayscale, contrast: 1.5);

      final dir = await getTemporaryDirectory();
      final fileName = 'bw_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final outputPath = p.join(dir.path, fileName);
      await File(outputPath).writeAsBytes(img.encodeJpg(enhanced, quality: 90));

      _bwCache[imagePath] = outputPath;
      return outputPath;
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _saveAndContinue() async {
    // Process all images based on filter
    List<String> processedPaths = [];

    setState(() => _isProcessing = true);

    try {
      for (final path in _imagePaths) {
        if (_filterMode == 'bw') {
          processedPaths.add(await _convertToBW(path));
        } else {
          processedPaths.add(path);
        }
      }

      if (mounted) {
        final result = await Navigator.push<bool>(
          context,
          MaterialPageRoute(
            builder: (_) =>
                SaveDocumentScreen(imagePaths: processedPaths),
          ),
        );
        if (result == true && mounted) {
          Navigator.pop(context, true);
        }
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentPath = _imagePaths[_currentPage];

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Top Navigation Bar
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              height: 90,
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top,
                left: 8,
                right: 8,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFF101622).withValues(alpha: 0.8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back_ios_new,
                        color: Colors.white, size: 20),
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Pratinjau & Edit',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (_imagePaths.length > 1)
                        Text(
                          'Halaman ${_currentPage + 1} dari ${_imagePaths.length}',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.6),
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                  IconButton(
                    onPressed: _isProcessing ? null : _rotateCurrentImage,
                    icon: const Icon(Icons.crop_rotate,
                        color: Colors.white, size: 24),
                  ),
                ],
              ),
            ),
          ),

          // Main Canvas Area - Document Image
          Positioned.fill(
            top: 90,
            bottom: 260,
            child: _imagePaths.length > 1
                ? PageView.builder(
                    itemCount: _imagePaths.length,
                    onPageChanged: (index) {
                      setState(() => _currentPage = index);
                    },
                    itemBuilder: (_, index) => _buildImagePreview(
                        _imagePaths[index]),
                  )
                : _buildImagePreview(currentPath),
          ),

          // Page indicators for multi-page
          if (_imagePaths.length > 1)
            Positioned(
              bottom: 270,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  _imagePaths.length,
                  (index) => Container(
                    width: index == _currentPage ? 24 : 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: index == _currentPage
                          ? Theme.of(context).colorScheme.primary
                          : Colors.white.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
            ),

          // Bottom Control Panel
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              decoration: BoxDecoration(
                color: Theme.of(context).brightness == Brightness.dark
                    ? const Color(0xFF101622)
                    : const Color(0xFFF6F6F8),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 30,
                    offset: const Offset(0, -10),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Filter Toggle
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
                      child: Column(
                        children: [
                          Text(
                            'MODE TAMPILAN',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.5,
                              color: Theme.of(context)
                                  .colorScheme
                                  .primary
                                  .withValues(alpha: 0.8),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            height: 48,
                            decoration: BoxDecoration(
                              color: Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? const Color(0xFF2A2E3D)
                                  : const Color(0xFFE5E5E5),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.all(4),
                            child: Row(
                              children: [
                                _buildFilterButton(
                                  label: 'Asli',
                                  icon: Icons.filter_vintage,
                                  isSelected: _filterMode == 'original',
                                  onTap: () {
                                    setState(
                                        () => _filterMode = 'original');
                                  },
                                ),
                                _buildFilterButton(
                                  label: 'Hitam Putih',
                                  icon: Icons.contrast,
                                  isSelected: _filterMode == 'bw',
                                  onTap: () {
                                    setState(() => _filterMode = 'bw');
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Action Buttons
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
                      child: Row(
                        children: [
                          // Retry
                          Expanded(
                            flex: 1,
                            child: OutlinedButton.icon(
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(Icons.refresh, size: 20),
                              label: const Text('Ulangi'),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 56),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Save & Continue
                          Expanded(
                            flex: 2,
                            child: ElevatedButton(
                              onPressed:
                                  _isProcessing ? null : _saveAndContinue,
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size(0, 56),
                                elevation: 8,
                                shadowColor: Theme.of(context)
                                    .colorScheme
                                    .primary
                                    .withValues(alpha: 0.3),
                              ),
                              child: _isProcessing
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text('Simpan & Lanjutkan'),
                                        SizedBox(width: 8),
                                        Icon(Icons.arrow_forward, size: 20),
                                      ],
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Home indicator
                    Container(
                      width: 128,
                      height: 5,
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: Colors.grey.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Loading overlay
          if (_isProcessing)
            Positioned.fill(
              child: Container(
                color: Colors.black.withValues(alpha: 0.3),
                child: const Center(
                  child: CircularProgressIndicator(),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildImagePreview(String imagePath) {
    return InteractiveViewer(
      minScale: 0.5,
      maxScale: 4.0,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Stack(
            alignment: Alignment.center,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Image.file(
                  File(imagePath),
                  fit: BoxFit.contain,
                ),
              ),
              // Crop overlay border
              Positioned.fill(
                child: Container(
                  margin: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: Theme.of(context).colorScheme.primary,
                      width: 2,
                    ),
                  ),
                  child: Stack(
                    children: [
                      // Corner handles
                      ..._buildCornerHandles(),
                      // Center guide
                      Center(
                        child: Opacity(
                          opacity: 0.4,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.crop_free,
                                size: 48,
                                color:
                                    Theme.of(context).colorScheme.primary,
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'SESUAIKAN SUDUT DOKUMEN',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 2,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildCornerHandles() {
    const handleSize = 24.0;
    final primary = Theme.of(context).colorScheme.primary;

    return [
      Positioned(
        top: -handleSize / 2,
        left: -handleSize / 2,
        child: _buildHandle(primary, handleSize),
      ),
      Positioned(
        top: -handleSize / 2,
        right: -handleSize / 2,
        child: _buildHandle(primary, handleSize),
      ),
      Positioned(
        bottom: -handleSize / 2,
        left: -handleSize / 2,
        child: _buildHandle(primary, handleSize),
      ),
      Positioned(
        bottom: -handleSize / 2,
        right: -handleSize / 2,
        child: _buildHandle(primary, handleSize),
      ),
    ];
  }

  Widget _buildHandle(Color color, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
      ),
    );
  }

  Widget _buildFilterButton({
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: double.infinity,
          decoration: BoxDecoration(
            color: isSelected
                ? (isDark ? const Color(0xFF3A3E4D) : Colors.white)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 4,
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: isSelected
                    ? Theme.of(context).colorScheme.primary
                    : Colors.grey,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: isSelected
                      ? Theme.of(context).colorScheme.primary
                      : Colors.grey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
