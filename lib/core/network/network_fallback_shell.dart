import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../../screens/tournaments/offline_tournament_page.dart';
import '../assets/lottie.dart';
import '../theme/app_colors.dart';

/// يراقب الاتصال أثناء استخدام الصفحات التي توضع بداخله.
/// عند فقد الاتصال يعرض أنيميشن التحميل، وبعد 10 ثوانٍ من دون اتصال
/// ينقل المستخدم إلى صفحة البطولات المحلية.
class NetworkFallbackShell extends StatefulWidget {
  const NetworkFallbackShell({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  State<NetworkFallbackShell> createState() => _NetworkFallbackShellState();
}

class _NetworkFallbackShellState extends State<NetworkFallbackShell> {
  Timer? _pollTimer;
  Timer? _fallbackTimer;
  bool _checking = false;
  bool _showingLoader = false;
  bool _offlineOpened = false;

  @override
  void initState() {
    super.initState();
    _checkConnection();
    _pollTimer = Timer.periodic(
      const Duration(seconds: 4),
      (_) => _checkConnection(),
    );
  }

  Future<bool> _hasInternet() async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 3);

    try {
      final request = await client
          .getUrl(Uri.parse('https://www.google.com/generate_204'))
          .timeout(const Duration(seconds: 3));
      request.followRedirects = false;
      final response = await request.close().timeout(
            const Duration(seconds: 3),
          );
      await response.drain<void>();
      return response.statusCode == HttpStatus.noContent ||
          response.statusCode == HttpStatus.ok;
    } catch (_) {
      return false;
    } finally {
      client.close(force: true);
    }
  }

  Future<void> _checkConnection() async {
    if (!mounted || _checking || _offlineOpened) return;
    _checking = true;

    final online = await _hasInternet();
    if (!mounted) {
      _checking = false;
      return;
    }

    if (online) {
      _fallbackTimer?.cancel();
      if (_showingLoader) {
        setState(() => _showingLoader = false);
      }
    } else if (!_showingLoader) {
      setState(() => _showingLoader = true);
      _fallbackTimer = Timer(const Duration(seconds: 10), _openOffline);
    }

    _checking = false;
  }

  void _openOffline() {
    if (!mounted || _offlineOpened) return;
    _offlineOpened = true;
    _pollTimer?.cancel();

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => const OfflineTournamentPage(),
      ),
      (_) => false,
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _fallbackTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (_showingLoader)
          Positioned.fill(
            child: ColoredBox(
              color: AppColors.background.withValues(alpha: 0.97),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 220,
                      height: 220,
                      child: Lottie.asset(
                        loadingNight,
                        fit: BoxFit.contain,
                        repeat: true,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'الاتصال بالإنترنت ضعيف أو غير متاح',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'جاري محاولة الاتصال... سيتم فتح الوضع المحلي بعد 10 ثوانٍ',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
