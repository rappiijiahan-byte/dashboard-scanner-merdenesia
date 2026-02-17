import 'package:flutter/material.dart';
import '../../models/archive.dart';
import '../../models/category.dart';
import '../../services/database_helper.dart';
import '../../widgets/category_card.dart';
import '../../widgets/recent_scan_card.dart';
import '../../widgets/stats_card.dart';
import '../archive/archive_list_screen.dart';
import '../archive/archive_detail_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final DatabaseHelper _dbHelper = DatabaseHelper();

  List<Category> _categories = [];
  List<Archive> _recentScans = [];
  Map<int, int> _categoryCounts = {};
  int _totalDocs = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final categories = await _dbHelper.getCategories();
      final recentScans = await _dbHelper.getArchives(limit: 10);
      final totalDocs = await _dbHelper.getTotalArchiveCount();

      final counts = <int, int>{};
      for (final cat in categories) {
        if (cat.id != null) {
          counts[cat.id!] = await _dbHelper.getCategoryDocumentCount(cat.id!);
        }
      }

      if (mounted) {
        setState(() {
          _categories = categories;
          _recentScans = recentScans;
          _categoryCounts = counts;
          _totalDocs = totalDocs;
        });
      }
    } catch (e) {
      // Error loading data
    }
  }

  IconData _getCategoryIcon(String iconName) {
    switch (iconName) {
      case 'badge':
        return Icons.badge_outlined;
      case 'map':
        return Icons.map_outlined;
      case 'volunteer_activism':
        return Icons.volunteer_activism_outlined;
      case 'outgoing_mail':
        return Icons.outgoing_mail;
      default:
        return Icons.folder_outlined;
    }
  }

  String _getCategorySubtitle(String name) {
    switch (name) {
      case 'Kependudukan':
        return 'KK, KTP, Akta';
      case 'Pertanahan':
        return 'Sertifikat, PBB';
      case 'Bansos':
        return 'PKH, BLT, Sembako';
      case 'Surat Keluar':
        return 'Domisili, Keterangan';
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: CustomScrollView(
          slivers: [
            // Header
            SliverToBoxAdapter(
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ADMINISTRATOR',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.5,
                              color: Theme.of(context)
                                  .colorScheme
                                  .primary
                                  .withValues(alpha: 0.7),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Desa Merden',
                            style: Theme.of(context)
                                .textTheme
                                .headlineMedium
                                ?.copyWith(letterSpacing: -0.5),
                          ),
                        ],
                      ),
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color:
                              isDark ? const Color(0xFF1E2433) : Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isDark
                                ? Colors.grey.shade700
                                : Colors.grey.shade100,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                        child: Stack(
                          children: [
                            Center(
                              child: Icon(
                                Icons.notifications_outlined,
                                color: isDark ? Colors.white : Colors.black87,
                                size: 22,
                              ),
                            ),
                            Positioned(
                              top: 10,
                              right: 10,
                              child: Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                  border:
                                      Border.all(color: Colors.white, width: 2),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Category Grid
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 16,
                  childAspectRatio: 1.05,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    if (index >= _categories.length) return null;
                    final cat = _categories[index];
                    return CategoryCard(
                      name: cat.name,
                      subtitle: _getCategorySubtitle(cat.name),
                      icon: _getCategoryIcon(cat.icon),
                      color: Color(int.parse(cat.color)),
                      documentCount: _categoryCounts[cat.id] ?? 0,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ArchiveListScreen(
                              categoryId: cat.id,
                              categoryName: cat.name,
                            ),
                          ),
                        ).then((_) => _loadData());
                      },
                    );
                  },
                  childCount: _categories.length,
                ),
              ),
            ),

            // Recent Scans Section
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 32),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Scan Terbaru',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const ArchiveListScreen(),
                              ),
                            ).then((_) => _loadData());
                          },
                          child: Text(
                            'Lihat Semua',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (_recentScans.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 24),
                      child: Center(
                        child: Column(
                          children: [
                            Icon(
                              Icons.document_scanner_outlined,
                              size: 48,
                              color: Colors.grey.shade400,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Belum ada dokumen.\nTekan tombol kamera untuk mulai scan.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade500,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    SizedBox(
                      height: 230,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _recentScans.length,
                        separatorBuilder: (context, i) => const SizedBox(width: 16),
                        itemBuilder: (_, index) {
                          final scan = _recentScans[index];
                          return RecentScanCard(
                            title: scan.title,
                            categoryName: scan.categoryName ?? 'Uncategorized',
                            createdAt: scan.createdAt,
                            thumbnailPath:
                                scan.thumbnailPath ?? scan.filePath,
                            onTap: () {
                              if (scan.id != null) {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ArchiveDetailScreen(archiveId: scan.id!),
                                  ),
                                ).then((_) => _loadData());
                              }
                            },
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),

            // Stats Card
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: StatsCard(
                  icon: Icons.storage_outlined,
                  title: 'Penyimpanan Digital',
                  subtitle:
                      '$_totalDocs dokumen telah didigitalisasi.',
                ),
              ),
            ),

            // Bottom spacing for FAB and nav
            const SliverToBoxAdapter(
              child: SizedBox(height: 120),
            ),
          ],
        ),
      ),
    );
  }
}
