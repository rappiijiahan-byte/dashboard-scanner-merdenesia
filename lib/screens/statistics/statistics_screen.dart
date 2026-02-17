import 'package:flutter/material.dart';
import '../../services/database_helper.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  final DatabaseHelper _dbHelper = DatabaseHelper();

  int _totalDocs = 0;
  Map<String, int> _categoryCounts = {};
  Map<String, int> _monthlyStats = {};
  int _totalStorageSize = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    setState(() => _isLoading = true);
    try {
      final total = await _dbHelper.getTotalArchiveCount();
      final categoryCounts = await _dbHelper.getCountPerCategory();
      final monthlyStats = await _dbHelper.getMonthlyStats();
      final storageSize = await _dbHelper.getTotalStorageSize();

      if (mounted) {
        setState(() {
          _totalDocs = total;
          _categoryCounts = categoryCounts;
          _monthlyStats = monthlyStats;
          _totalStorageSize = storageSize;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Color _getCategoryColor(String name) {
    switch (name) {
      case 'Kependudukan':
        return const Color(0xFF135BEC);
      case 'Pertanahan':
        return const Color(0xFF16A34A);
      case 'Bansos':
        return const Color(0xFFEA580C);
      case 'Surat Keluar':
        return const Color(0xFF9333EA);
      default:
        return Colors.grey;
    }
  }

  IconData _getCategoryIcon(String name) {
    switch (name) {
      case 'Kependudukan':
        return Icons.badge_outlined;
      case 'Pertanahan':
        return Icons.map_outlined;
      case 'Bansos':
        return Icons.volunteer_activism_outlined;
      case 'Surat Keluar':
        return Icons.outgoing_mail;
      default:
        return Icons.folder_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Statistik'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadStats,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Summary cards row
                    Row(
                      children: [
                        Expanded(
                          child: _buildSummaryCard(
                            'Total Dokumen',
                            _totalDocs.toString(),
                            Icons.description_outlined,
                            Theme.of(context).colorScheme.primary,
                            isDark,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildSummaryCard(
                            'Penyimpanan',
                            _formatFileSize(_totalStorageSize),
                            Icons.storage_outlined,
                            const Color(0xFF16A34A),
                            isDark,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // Per-category breakdown
                    Text(
                      'Dokumen per Kategori',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),

                    ..._categoryCounts.entries.map((entry) {
                      final maxCount = _categoryCounts.values.isEmpty
                          ? 1
                          : _categoryCounts.values
                              .reduce((a, b) => a > b ? a : b);
                      final progress =
                          maxCount > 0 ? entry.value / maxCount : 0.0;

                      return _buildCategoryProgressBar(
                        entry.key,
                        entry.value,
                        progress,
                        _getCategoryColor(entry.key),
                        _getCategoryIcon(entry.key),
                        isDark,
                      );
                    }),

                    const SizedBox(height: 24),

                    // Monthly trend
                    Text(
                      'Tren Digitalisasi Bulanan',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),

                    if (_monthlyStats.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(32),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF1E2433)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isDark
                                ? Colors.grey.shade800
                                : Colors.grey.shade100,
                          ),
                        ),
                        child: Center(
                          child: Column(
                            children: [
                              Icon(Icons.analytics_outlined,
                                  size: 40, color: Colors.grey.shade400),
                              const SizedBox(height: 12),
                              Text(
                                'Belum ada data statistik',
                                style: TextStyle(
                                  color: Colors.grey.shade500,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      _buildMonthlyChart(isDark),

                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildSummaryCard(
      String title, String value, IconData icon, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2433) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 16),
          Text(
            value,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryProgressBar(String name, int count, double progress,
      Color color, IconData icon, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2433) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '$count dok',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor:
                  isDark ? Colors.grey.shade800 : Colors.grey.shade200,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthlyChart(bool isDark) {
    final maxCount = _monthlyStats.values.isEmpty
        ? 1
        : _monthlyStats.values.reduce((a, b) => a > b ? a : b);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2433) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
        ),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 160,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: _monthlyStats.entries.map((entry) {
                final barHeight = maxCount > 0
                    ? (entry.value / maxCount) * 140
                    : 0.0;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          entry.value.toString(),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          height: barHeight,
                          decoration: BoxDecoration(
                            color: Theme.of(context)
                                .colorScheme
                                .primary
                                .withValues(alpha: 0.7),
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: _monthlyStats.keys.map((month) {
              final parts = month.split('-');
              final label = parts.length > 1 ? parts[1] : month;
              return Expanded(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.grey.shade500,
                  ),
                ),
              );
            }).toList(),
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
