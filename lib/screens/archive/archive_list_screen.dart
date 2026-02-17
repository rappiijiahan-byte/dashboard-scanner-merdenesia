import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:async';
import '../../models/archive.dart';
import '../../services/database_helper.dart';
import 'archive_detail_screen.dart';

class ArchiveListScreen extends StatefulWidget {
  final int? categoryId;
  final String? categoryName;

  const ArchiveListScreen({
    super.key,
    this.categoryId,
    this.categoryName,
  });

  @override
  State<ArchiveListScreen> createState() => _ArchiveListScreenState();
}

class _ArchiveListScreenState extends State<ArchiveListScreen> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  final TextEditingController _searchController = TextEditingController();
  List<Archive> _archives = [];
  bool _isLoading = true;
  bool _isGridView = false;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _loadArchives();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      _searchArchives(query);
    });
  }

  Future<void> _loadArchives() async {
    setState(() => _isLoading = true);
    try {
      List<Archive> archives;
      if (widget.categoryId != null) {
        archives = await _dbHelper.getArchivesByCategory(widget.categoryId!);
      } else {
        archives = await _dbHelper.getArchives();
      }
      if (mounted) {
        setState(() {
          _archives = archives;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _searchArchives(String query) async {
    if (query.trim().isEmpty) {
      _loadArchives();
      return;
    }
    setState(() => _isLoading = true);
    try {
      final results = await _dbHelper.searchArchives(query);
      if (mounted) {
        setState(() {
          _archives = results;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.categoryName ?? 'Arsip Dokumen'),
        leading: widget.categoryId != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios_new, size: 20),
                onPressed: () => Navigator.pop(context),
              )
            : null,
        actions: [
          IconButton(
            icon: Icon(
              _isGridView ? Icons.view_list : Icons.grid_view,
              size: 22,
            ),
            onPressed: () {
              setState(() => _isGridView = !_isGridView);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Cari nama, NIK, atau isi dokumen...',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          _loadArchives();
                        },
                      )
                    : null,
              ),
            ),
          ),

          // Results
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _archives.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.inventory_2_outlined,
                              size: 56,
                              color: Colors.grey.shade400,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Belum ada dokumen',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey.shade500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Mulai scan dokumen dengan tombol kamera',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade400,
                              ),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadArchives,
                        child: _isGridView
                            ? _buildGridView(isDark)
                            : _buildListView(isDark),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildListView(bool isDark) {
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: _archives.length,
      separatorBuilder: (context, i) => const SizedBox(height: 12),
      itemBuilder: (_, index) {
        final archive = _archives[index];
        return _buildListItem(archive, isDark);
      },
    );
  }

  Widget _buildGridView(bool isDark) {
    return GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.72,
      ),
      itemCount: _archives.length,
      itemBuilder: (_, index) {
        final archive = _archives[index];
        return _buildGridItem(archive, isDark);
      },
    );
  }

  Widget _buildListItem(Archive archive, bool isDark) {
    return GestureDetector(
      onTap: () => _openDetail(archive),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E2433) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
          ),
        ),
        child: Row(
          children: [
            // Thumbnail
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 60,
                height: 72,
                color: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
                child: archive.thumbnailPath != null &&
                        File(archive.thumbnailPath!).existsSync()
                    ? Image.file(File(archive.thumbnailPath!),
                        fit: BoxFit.cover)
                    : Icon(Icons.description_outlined,
                        color: Colors.grey.shade400, size: 24),
              ),
            ),
            const SizedBox(width: 12),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    archive.title,
                    style: Theme.of(context).textTheme.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  if (archive.nikOwner != null)
                    Text(
                      'NIK: ${archive.nikOwner}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .colorScheme
                              .primary
                              .withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          archive.categoryName ?? '-',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        DateFormat('dd MMM yyyy').format(archive.createdAt),
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.grey.shade400,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildGridItem(Archive archive, bool isDark) {
    return GestureDetector(
      onTap: () => _openDetail(archive),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E2433) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(12)),
                child: Container(
                  width: double.infinity,
                  color: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
                  child: archive.thumbnailPath != null &&
                          File(archive.thumbnailPath!).existsSync()
                      ? Image.file(File(archive.thumbnailPath!),
                          fit: BoxFit.cover)
                      : Icon(Icons.description_outlined,
                          color: Colors.grey.shade400, size: 36),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    archive.title,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w700),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${archive.categoryName ?? ''} • ${DateFormat('dd MMM').format(archive.createdAt)}',
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.grey.shade400,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openDetail(Archive archive) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ArchiveDetailScreen(archiveId: archive.id!),
      ),
    ).then((_) => _loadArchives());
  }
}
