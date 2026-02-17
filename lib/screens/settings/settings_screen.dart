import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../utils/export_helper.dart';

class SettingsScreen extends StatefulWidget {
  final bool isDarkMode;
  final ValueChanged<bool> onThemeChanged;

  const SettingsScreen({
    super.key,
    required this.isDarkMode,
    required this.onThemeChanged,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isExporting = false;
  double _exportProgress = 0;

  Future<void> _exportAllDocuments() async {
    setState(() {
      _isExporting = true;
      _exportProgress = 0;
    });

    try {
      final exportHelper = ExportHelper();
      final exportPath = await exportHelper.exportAllDocuments(
        onProgress: (current, total) {
          if (mounted) {
            setState(() => _exportProgress = current / total);
          }
        },
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ Berhasil diekspor ke: $exportPath'),
            backgroundColor: const Color(0xFF16A34A),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengaturan'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Appearance Section
            _buildSectionTitle('Tampilan'),
            const SizedBox(height: 8),
            _buildSettingsCard(
              isDark: isDark,
              children: [
                _buildToggleTile(
                  icon: Icons.dark_mode_outlined,
                  title: 'Mode Gelap',
                  subtitle: 'Gunakan tema gelap untuk kenyamanan mata',
                  value: widget.isDarkMode,
                  onChanged: widget.onThemeChanged,
                  isDark: isDark,
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Data Section
            _buildSectionTitle('Data & Penyimpanan'),
            const SizedBox(height: 8),
            _buildSettingsCard(
              isDark: isDark,
              children: [
                _buildActionTile(
                  icon: Icons.folder_copy_outlined,
                  title: 'Ekspor Semua Dokumen',
                  subtitle:
                      'Susun file PDF ke folder per kategori di memori HP',
                  onTap: _isExporting ? null : _exportAllDocuments,
                  isDark: isDark,
                  trailing: _isExporting
                      ? SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            value: _exportProgress > 0
                                ? _exportProgress
                                : null,
                            strokeWidth: 2,
                          ),
                        )
                      : null,
                ),
              ],
            ),

            if (_isExporting) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: _exportProgress > 0 ? _exportProgress : null,
                  minHeight: 4,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Mengekspor ${(_exportProgress * 100).toInt()}%...',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade500,
                ),
              ),
            ],

            const SizedBox(height: 24),

            // Security Section
            _buildSectionTitle('Keamanan'),
            const SizedBox(height: 8),
            _buildSettingsCard(
              isDark: isDark,
              children: [
                _buildActionTile(
                  icon: Icons.fingerprint,
                  title: 'Kunci Keamanan',
                  subtitle: 'PIN / Sidik Jari untuk buka aplikasi',
                  onTap: () => _showSecuritySettings(),
                  isDark: isDark,
                ),
                Divider(
                  height: 1,
                  color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
                  indent: 68, // Icon width + spacing
                ),
                _buildActionTile(
                  icon: Icons.lock_reset,
                  title: 'Ganti PIN',
                  subtitle: 'Ubah kode akses aplikasi',
                  onTap: _changePin,
                  isDark: isDark,
                ),
              ],
            ),

            const SizedBox(height: 24),

            // About Section
            _buildSectionTitle('Tentang'),
            const SizedBox(height: 8),
            _buildSettingsCard(
              isDark: isDark,
              children: [
                _buildInfoTile(
                  icon: Icons.info_outline,
                  title: 'Scanner Desa Merden',
                  subtitle: 'Versi 1.0.0',
                  isDark: isDark,
                ),
                Divider(
                  height: 1,
                  color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
                ),
                _buildInfoTile(
                  icon: Icons.person_outline,
                  title: 'Dikembangkan oleh',
                  subtitle: 'Wahyu Hidayatulloh',
                  isDark: isDark,
                ),
                Divider(
                  height: 1,
                  color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
                ),
                _buildInfoTile(
                  icon: Icons.location_on_outlined,
                  title: 'Jabatan',
                  subtitle: 'Kepala Dusun V Karangkajen',
                  isDark: isDark,
                ),
              ],
            ),

            // Developer Credit Footer
            const SizedBox(height: 32),
            Center(
              child: Column(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .primary
                          .withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.document_scanner,
                      color: Theme.of(context).colorScheme.primary,
                      size: 28,
                    ),
                  ),
                    const SizedBox(height: 32),
                  Text(
                    'Scanner Merdenesia',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Pemerintah Desa Merden',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title.toUpperCase(),
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 1,
        color: Colors.grey.shade500,
      ),
    );
  }

  Widget _buildSettingsCard(
      {required bool isDark, required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2433) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
        ),
      ),
      child: Column(children: children),
    );
  }

  Widget _buildToggleTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    required bool isDark,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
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
            child: Icon(icon,
                color: Theme.of(context).colorScheme.primary, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(subtitle,
                    style:
                        TextStyle(fontSize: 12, color: Colors.grey.shade500)),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: Theme.of(context).colorScheme.primary,
          ),
        ],
      ),
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    VoidCallback? onTap,
    required bool isDark,
    Widget? trailing,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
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
              child: Icon(icon,
                  color: Theme.of(context).colorScheme.primary, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style:
                          TextStyle(fontSize: 12, color: Colors.grey.shade500)),
                ],
              ),
            ),
            trailing ??
                Icon(Icons.chevron_right,
                    color: Colors.grey.shade400, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isDark,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.grey.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: Colors.grey.shade500, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(subtitle,
                    style:
                        TextStyle(fontSize: 12, color: Colors.grey.shade500)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showSecuritySettings() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 24),
              const Icon(Icons.fingerprint, size: 48),
              const SizedBox(height: 16),
              const Text(
                'Kunci Keamanan',
                style: TextStyle(
                    fontSize: 20, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                'Fitur ini menggunakan PIN atau sidik jari perangkat Anda untuk mengamankan data dokumen warga.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey.shade600,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(context);
                    final localAuth = LocalAuthentication();
                    try {
                      final isAvailable =
                          await localAuth.canCheckBiometrics;
                      if (isAvailable) {
                        final didAuth =
                            await localAuth.authenticate(
                          localizedReason:
                              'Verifikasi identitas Anda',
                        );
                        if (didAuth && mounted) {
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            const SnackBar(
                              content:
                                  Text('✅ Autentikasi berhasil!'),
                              backgroundColor: Color(0xFF16A34A),
                            ),
                          );
                        }
                      } else {
                        if (mounted) {
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                  'Biometrik tidak tersedia di perangkat ini'),
                            ),
                          );
                        }
                      }
                    } catch (e) {
                      if (context.mounted) { // Use context.mounted for cleaner check
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Error: $e')),
                        );
                      }
                    }
                  },
                  child: const Text('Aktifkan'),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  Future<void> _changePin() async {
    final prefs = await SharedPreferences.getInstance();
    final currentPin = prefs.getString('user_pin') ?? '1234';

    if (!mounted) return;

    // Step 1: Verify Old PIN
    final oldPinController = TextEditingController();
    final step1 = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ganti PIN'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Masukkan PIN Lama Anda:'),
            const SizedBox(height: 16),
            TextField(
              controller: oldPinController,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 4,
              decoration: const InputDecoration(
                hintText: 'PIN Lama',
                counterText: '',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              if (oldPinController.text == currentPin) {
                Navigator.pop(context, true);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('PIN Lama salah!')),
                );
              }
            },
            child: const Text('Lanjut'),
          ),
        ],
      ),
    );

    if (step1 != true || !mounted) return;

    // Step 2: Enter New PIN
    final newPinController = TextEditingController();
    final step2 = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('PIN Baru'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Masukkan 4 digit PIN baru:'),
            const SizedBox(height: 16),
            TextField(
              controller: newPinController,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 4,
              decoration: const InputDecoration(
                hintText: 'PIN Baru',
                counterText: '',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              if (newPinController.text.length == 4) {
                Navigator.pop(context, newPinController.text);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('PIN harus 4 digit!')),
                );
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (step2 != null && mounted) {
      await prefs.setString('user_pin', step2);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ PIN berhasil diubah!'),
            backgroundColor: Color(0xFF16A34A),
          ),
        );
      }
    }
  }
}
