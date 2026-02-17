import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'theme/app_theme.dart';
import 'app.dart';
import 'screens/auth/pin_lock_screen.dart';

void main() {
  runZonedGuarded(() {
    WidgetsFlutterBinding.ensureInitialized();
    runApp(const ScannerDesaApp());
  }, (error, stack) {
    debugPrint('Global Error: $error');
    // Here we could report to Crashlytics
  });
}

class ScannerDesaApp extends StatefulWidget {
  const ScannerDesaApp({super.key});

  @override
  State<ScannerDesaApp> createState() => _ScannerDesaAppState();
}

class _ScannerDesaAppState extends State<ScannerDesaApp> with WidgetsBindingObserver {
  bool _isDarkMode = false;
  bool _isUnlocked = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadThemePreference();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      // Auto-lock when app goes to background
      setState(() => _isUnlocked = false);
    }
  }

  Future<void> _loadThemePreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isDark = prefs.getBool('isDarkMode') ?? false;
      if (mounted) {
        setState(() {
          _isDarkMode = isDark;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleTheme(bool isDark) async {
    setState(() => _isDarkMode = isDark);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isDarkMode', isDark);
    } catch (_) {
      // Silently fail on save — preference won't persist this time
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    return MaterialApp(
      title: 'Scanner Desa Merden',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: _isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: _isUnlocked
          ? AppShell(
              isDarkMode: _isDarkMode,
              onThemeChanged: _toggleTheme,
            )
          : PinLockScreen(
              onUnlocked: () {
                setState(() => _isUnlocked = true);
              },
            ),
    );
  }
}
