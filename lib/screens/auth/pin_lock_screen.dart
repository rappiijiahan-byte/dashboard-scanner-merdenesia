import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PinLockScreen extends StatefulWidget {
  final VoidCallback onUnlocked;

  const PinLockScreen({super.key, required this.onUnlocked});

  @override
  State<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends State<PinLockScreen>
    with SingleTickerProviderStateMixin {
  final _pinController = TextEditingController();
  final _localAuth = LocalAuthentication();
  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;

  bool _isError = false;
  String _currentPin = '1234'; // Default PIN
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _shakeAnimation = Tween<double>(begin: 0, end: 12).animate(
      CurvedAnimation(parent: _shakeController, curve: Curves.elasticIn),
    );

    _loadPin();
  }

  Future<void> _loadPin() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _currentPin = prefs.getString('user_pin') ?? '1234';
        _isLoading = false;
      });
      _tryBiometric();
    }
  }

  @override
  void dispose() {
    _pinController.dispose();
    _shakeController.dispose();
    super.dispose();
  }

  Future<void> _tryBiometric() async {
    try {
      final canCheck = await _localAuth.canCheckBiometrics;
      final isDeviceSupported = await _localAuth.isDeviceSupported();

      if (canCheck && isDeviceSupported) {
        final didAuth = await _localAuth.authenticate(
          localizedReason: 'Buka kunci Scanner Desa Merden',
        );
        if (didAuth) {
          widget.onUnlocked();
        }
      }
    } catch (_) {
      // Biometric not available, use PIN
    }
  }

  void _onPinEntered(String pin) {
    if (pin.length == 4) {
      if (pin == _currentPin) {
        widget.onUnlocked();
      } else {
        setState(() => _isError = true);
        _shakeController.forward(from: 0);
        HapticFeedback.heavyImpact();
        Future.delayed(const Duration(milliseconds: 800), () {
          if (mounted) {
            setState(() {
              _isError = false;
              _pinController.clear();
            });
          }
        });
      }
    }
  }

  void _onKeyPressed(String key) {
    if (key == 'del') {
      if (_pinController.text.isNotEmpty) {
        _pinController.text =
            _pinController.text.substring(0, _pinController.text.length - 1);
        setState(() {});
      }
    } else if (key == 'bio') {
      _tryBiometric();
    } else {
      if (_pinController.text.length < 4) {
        _pinController.text += key;
        setState(() {});
        _onPinEntered(_pinController.text);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF101622),
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Spacer(flex: 2),

            // Lock Icon
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: const Color(0xFF135BEC).withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.lock_outline,
                size: 36,
                color: Color(0xFF135BEC),
              ),
            ),
            const SizedBox(height: 24),

            // Title
            const Text(
              'Scanner Desa Merden',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Masukkan PIN untuk membuka',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade400,
              ),
            ),
            const SizedBox(height: 40),

            // PIN Dots
            AnimatedBuilder(
              animation: _shakeAnimation,
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(
                    _shakeAnimation.value *
                        (_shakeController.status == AnimationStatus.reverse
                            ? -1
                            : 1),
                    0,
                  ),
                  child: child,
                );
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(4, (index) {
                  final isFilled = index < _pinController.text.length;
                  return Container(
                    width: 16,
                    height: 16,
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _isError
                          ? Colors.red
                          : isFilled
                              ? const Color(0xFF135BEC)
                              : Colors.grey.shade700,
                      border: Border.all(
                        color: _isError
                            ? Colors.red
                            : isFilled
                                ? const Color(0xFF135BEC)
                                : Colors.grey.shade600,
                        width: 2,
                      ),
                    ),
                  );
                }),
              ),
            ),

            if (_isError) ...[
              const SizedBox(height: 12),
              const Text(
                'PIN salah, coba lagi',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.red,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],

            const Spacer(flex: 1),

            // Number Pad
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 48),
              child: Column(
                children: [
                  _buildKeyRow(['1', '2', '3']),
                  const SizedBox(height: 16),
                  _buildKeyRow(['4', '5', '6']),
                  const SizedBox(height: 16),
                  _buildKeyRow(['7', '8', '9']),
                  const SizedBox(height: 16),
                  _buildKeyRow(['bio', '0', 'del']),
                ],
              ),
            ),

            const Spacer(flex: 2),
          ],
        ),
      ),
    );
  }

  Widget _buildKeyRow(List<String> keys) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: keys.map((key) => _buildKey(key)).toList(),
    );
  }

  Widget _buildKey(String key) {
    Widget child;
    if (key == 'del') {
      child = const Icon(Icons.backspace_outlined,
          color: Colors.white, size: 22);
    } else if (key == 'bio') {
      child = const Icon(Icons.fingerprint, color: Colors.white, size: 28);
    } else {
      child = Text(
        key,
        style: const TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      );
    }

    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        _onKeyPressed(key);
      },
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: key == 'bio' || key == 'del'
              ? Colors.transparent
              : Colors.white.withValues(alpha: 0.08),
        ),
        child: Center(child: child),
      ),
    );
  }
}
