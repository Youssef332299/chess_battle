import 'package:chess_battle/core/assets/lottie.dart';
import 'package:chess_battle/screens/start%20screen/start_screen.dart';
import 'package:firebase_core/firebase_core.dart';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:chess_battle/screens/home/authenticated_home_page.dart';
import 'package:chess_battle/screens/tournaments/offline_tournament_page.dart';
import 'package:lottie/lottie.dart';
import 'core/navigation/app_navigator.dart';
import 'core/navigation/tournament_link_service.dart';
import 'core/notifications/push_notification_service.dart';

import 'core/network/network_fallback_shell.dart';
import 'core/theme/theme.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ChessBattleApp());
}

class ChessBattleApp extends StatelessWidget {
  const ChessBattleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      navigatorKey: appNavigatorKey,
      theme: AppTheme.darkTheme,
      home: const AppSplashScreen(),
    );
  }
}

/// يكرر أنيميشن الحصان أثناء تهيئة Firebase، ثم ينتقل عند اكتمالها.
class AppSplashScreen extends StatefulWidget {
  const AppSplashScreen({super.key});

  @override
  State<AppSplashScreen> createState() => _AppSplashScreenState();
}

class _AppSplashScreenState extends State<AppSplashScreen>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  bool _firebaseReady = false;
  bool _navigated = false;
  bool _minSplashTimePassed = false;

  @override
  void initState() {
    super.initState();
    _initializeApp();
    Future<void>.delayed(const Duration(seconds: 2), () {
      if (!mounted) return;
      _minSplashTimePassed = true;
      _tryContinue();
    });
  }

  Future<void> _initializeApp() async {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } catch (error, stackTrace) {
      debugPrint('Firebase initialization failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }

    if (!mounted) return;
    await PushNotificationService.instance.initialize();
    await TournamentLinkService.instance.initialize();
    _firebaseReady = true;
    _tryContinue();
  }

  void _onCompositionLoaded(LottieComposition composition) {
    if (!mounted || _controller != null) return;
    final controller = AnimationController(
      vsync: this,
      duration: composition.duration,
    );
    _controller = controller;
    controller.repeat();
    setState(() {});
  }

  void _tryContinue() {
    if (!mounted || !_firebaseReady || !_minSplashTimePassed || _navigated) {
      return;
    }

    _navigated = true;
    _controller?.stop();

    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => const NetworkFallbackShell(
          child: AuthGate(),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF090B10),
      body: Center(
        child: SizedBox(
          width: 260,
          height: 260,
          child: Lottie.asset(
            loadingNight,
            controller: _controller,
            fit: BoxFit.contain,
            repeat: true,
            onLoaded: _onCompositionLoaded,
          ),
        ),
      ),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  Widget? _destination;
  bool _checking = true;

  @override
  void initState() {
    super.initState();
    _resolveDestination();
  }

  Future<bool> _hasInternet() async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 3);
    try {
      final request = await client
          .getUrl(Uri.parse('https://www.google.com/generate_204'))
          .timeout(const Duration(seconds: 3));
      request.followRedirects = false;
      final response = await request.close().timeout(const Duration(seconds: 3));
      await response.drain<void>();
      return response.statusCode == HttpStatus.noContent ||
          response.statusCode == HttpStatus.ok;
    } catch (_) {
      return false;
    } finally {
      client.close(force: true);
    }
  }

  Future<void> _resolveDestination() async {
    final online = await _hasInternet();
    if (!mounted) return;
    final user = FirebaseAuth.instance.currentUser;
    setState(() {
      _destination = !online
          ? const OfflineTournamentPage()
          : user != null
              ? const AuthenticatedHomePage()
              : const StartPage();
      _checking = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_checking || _destination == null) {
      return const Scaffold(
        backgroundColor: Color(0xFF090B10),
        body: Center(child: CircularProgressIndicator()),
      );
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      TournamentLinkService.instance.openPendingIfPossible();
    });
    return _destination!;
  }
}
