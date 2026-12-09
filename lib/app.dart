import 'package:material_ui/material_ui.dart';

import 'screens/home_screen.dart';
import 'screens/leaderboard_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/profile_screen.dart';
import 'services/firebase_service.dart';
import 'services/local_stats_service.dart';
import 'services/profile_service.dart';
import 'theme/app_tokens.dart';
import 'widgets/cinema_widgets.dart';

class FrameByFrameApp extends StatelessWidget {
  const FrameByFrameApp({super.key, required this.firebaseReady});

  final bool firebaseReady;

  static const ink = AppTokens.bg;
  static const panel = AppTokens.surface;
  static const accent = AppTokens.accent;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Frame by Frame',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      home: AppBootstrap(firebaseReady: firebaseReady),
    );
  }
}

class AppBootstrap extends StatefulWidget {
  const AppBootstrap({super.key, required this.firebaseReady});

  final bool firebaseReady;

  @override
  State<AppBootstrap> createState() => _AppBootstrapState();
}

class _AppBootstrapState extends State<AppBootstrap> {
  bool _loading = true;
  bool _needsOnboarding = false;
  bool _offlineFallback = false;
  String? _uid;
  Object? _error;

  @override
  void initState() {
    super.initState();
    LocalStatsService.ensureLoaded();
    _initSession();
  }

  Future<void> _initSession() async {
    if (!widget.firebaseReady) {
      setState(() {
        _loading = false;
        _offlineFallback = true;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _offlineFallback = false;
    });

    try {
      final user = await FirebaseService.signInAnonymously();
      if (user == null) {
        throw StateError('Anonim oturum açılamadı.');
      }
      final hasProfile = await ProfileService.exists(user.uid);
      if (!mounted) return;
      setState(() {
        _uid = user.uid;
        _needsOnboarding = !hasProfile;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        body: CinemaSpotlightBackdrop(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CinemaBrandMark(size: 68),
                const SizedBox(height: AppTokens.lg),
                Text(
                  'FRAME BY FRAME',
                  style: AppTokens.mono(
                    size: 14,
                    weight: FontWeight.w800,
                    color: AppTokens.textPrimary,
                    letterSpacing: 3.2,
                  ),
                ),
                const SizedBox(height: AppTokens.xs),
                Text(
                  'Işıklar sönüyor, perde açılıyor…',
                  style: AppTokens.serifItalic(size: 14),
                ),
                const SizedBox(height: AppTokens.xxl),
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: AppTokens.accent,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_error != null && !_offlineFallback) {
      return Scaffold(
        body: CinemaSpotlightBackdrop(
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(AppTokens.xxl),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: CinemaCard(
                    padding: const EdgeInsets.all(AppTokens.xxl),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Center(
                          child: ExcludeSemantics(
                            child: Icon(
                              Icons.cloud_off_rounded,
                              size: 48,
                              color: AppTokens.accent,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppTokens.lg),
                        Text(
                          'Firebase bağlantısı kurulamadı',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: AppTokens.sm),
                        Text(
                          'İnternet bağlantını kontrol edip tekrar deneyebilir veya tek kişilik modda devam edebilirsin.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: AppTokens.xxl),
                        FilledButton.icon(
                          onPressed: _initSession,
                          icon: const ExcludeSemantics(
                            child: Icon(Icons.refresh_rounded),
                          ),
                          label: const Text('Tekrar dene'),
                        ),
                        const SizedBox(height: AppTokens.sm),
                        OutlinedButton(
                          onPressed: () => setState(() {
                            _offlineFallback = true;
                            _error = null;
                          }),
                          child: const Text('Tek kişilik modda devam et'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    if (_needsOnboarding && _uid != null) {
      return OnboardingScreen(
        uid: _uid!,
        onCompleted: () => setState(() => _needsOnboarding = false),
      );
    }

    return AppShell(
      firebaseReady: widget.firebaseReady && !_offlineFallback,
      uid: _uid,
    );
  }
}

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.firebaseReady,
    required this.uid,
  });

  final bool firebaseReady;
  final String? uid;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(
        firebaseReady: widget.firebaseReady,
        uid: widget.uid,
        onOpenLeaderboard: () => setState(() => index = 1),
        onOpenProfile: () => setState(() => index = 2),
      ),
      LeaderboardScreen(
        firebaseReady: widget.firebaseReady,
        uid: widget.uid,
      ),
      ProfileScreen(
        firebaseReady: widget.firebaseReady,
        uid: widget.uid,
      ),
    ];

    return Scaffold(
      extendBody: false,
      body: CinemaSpotlightBackdrop(
        glowColor: index == 1 ? AppTokens.gold : AppTokens.accent,
        intensity: index == 1 ? 0.16 : 0.18,
        child: SafeArea(
          bottom: false,
          child: IndexedStack(index: index, children: pages),
        ),
      ),
      bottomNavigationBar: CinemaFloatingNavBar(
        selectedIndex: index,
        onSelected: (value) => setState(() => index = value),
      ),
    );
  }
}
