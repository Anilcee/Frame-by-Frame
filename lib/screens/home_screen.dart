import 'package:material_ui/material_ui.dart';

import '../models/category.dart';
import '../models/local_stats.dart';
import '../services/leaderboard_service.dart';
import '../services/local_stats_service.dart';
import '../services/profile_service.dart';
import '../theme/app_tokens.dart';
import '../utils/game_rules.dart';
import '../widgets/cinema_widgets.dart';
import 'category_screen.dart';
import 'framed_game_screen.dart';
import 'friend_mode_screen.dart';
import 'mistake_review_screen.dart';
import 'player_profile_screen.dart';
import 'quote_game_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.firebaseReady,
    required this.uid,
    required this.onOpenLeaderboard,
    required this.onOpenProfile,
  });

  final bool firebaseReady;
  final String? uid;
  final VoidCallback onOpenLeaderboard;
  final VoidCallback onOpenProfile;

  @override
  Widget build(BuildContext context) {
    final currentWeekId = LeaderboardService.currentWeekId;
    return CinemaResponsiveBody(
      bottomInset: AppTokens.xl,
      builder: (context, padding) => ListView(
        padding: padding,
        children: [
          _buildMasthead(context),
          if (!firebaseReady || uid == null) ...[
            const SizedBox(height: AppTokens.md),
            CinemaCard(
              backgroundColor: AppTokens.warning.withValues(alpha: .08),
              borderColor: AppTokens.warning.withValues(alpha: .32),
              padding: const EdgeInsets.all(AppTokens.md),
              child: const Row(
                children: [
                  ExcludeSemantics(
                    child: Icon(
                      Icons.wifi_off_rounded,
                      color: AppTokens.warning,
                      size: 20,
                    ),
                  ),
                  SizedBox(width: AppTokens.md),
                  Expanded(
                    child: Text(
                      'Çevrim içi mod şu an kullanılamıyor. Tek kişilik ve Kareden Tahmin modlarıyla oynayabilirsin.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppTokens.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppTokens.lg),
          _PosterHeroDuelCard(
            onPlayRandom: () {
              if (!firebaseReady || uid == null) {
                _showFirebaseRequired(context);
                return;
              }
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => CategoryScreen(
                    mode: PlayMode.random,
                    uid: uid,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: AppTokens.lg),
          _BentoModeGrid(
            firebaseReady: firebaseReady,
            uid: uid,
            onFriendTap: () {
              if (!firebaseReady || uid == null) {
                _showFirebaseRequired(context);
                return;
              }
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => FriendModeScreen(uid: uid!),
                ),
              );
            },
            onSoloTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => CategoryScreen(
                    mode: PlayMode.solo,
                    uid: uid,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: AppTokens.md),
          _FramedFeatureBanner(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => FramedGameScreen(uid: uid),
                ),
              );
            },
          ),
          const SizedBox(height: AppTokens.md),
          _QuoteFeatureBanner(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const QuoteGameScreen(),
                ),
              );
            },
          ),
          ValueListenableBuilder<LocalStatsSnapshot>(
            valueListenable: LocalStatsService.notifier,
            builder: (context, stats, _) {
              if (stats.wrongQuestionIds.isEmpty) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.only(top: AppTokens.md),
                child: _MistakeReviewBanner(
                  wrongCount: stats.wrongQuestionIds.length,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const MistakeReviewScreen(),
                      ),
                    );
                  },
                ),
              );
            },
          ),
          if (firebaseReady && uid != null) ...[
            const SizedBox(height: AppTokens.lg),
            _PlayerStatsStrip(uid: uid!, currentWeekId: currentWeekId),
          ],
          const SizedBox(height: AppTokens.xxl),
          CinemaSectionHeader(
            eyebrow: 'HAFTALIK TABLO',
            title: 'Haftanın yıldızları',
            actionLabel: 'Tümünü gör',
            onAction: onOpenLeaderboard,
          ),
          const SizedBox(height: AppTokens.sm),
          _WeeklyPreviewCard(firebaseReady: firebaseReady, uid: uid),
        ],
      ),
    );
  }

  Widget _buildMasthead(BuildContext context) {
    final userStream = (firebaseReady && uid != null)
        ? ProfileService.watchProfile(uid!)
        : null;

    return StreamBuilder<Map<String, dynamic>?>(
      stream: userStream,
      builder: (context, snapshot) {
        final username = snapshot.data?['username'] as String? ?? 'Oyuncu';
        return Row(
          children: [
            const CinemaBrandMark(size: 44),
            const SizedBox(width: AppTokens.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'FRAME BY FRAME',
                    style: AppTokens.mono(
                      size: 12,
                      weight: FontWeight.w800,
                      color: AppTokens.textPrimary,
                      letterSpacing: 2.0,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    firebaseReady && uid != null
                        ? 'Hoş geldin, $username'
                        : 'Sinema bilgi yarışması',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTokens.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppTokens.sm),
            IconButton(
              tooltip: 'Profili aç',
              onPressed: onOpenProfile,
              style: IconButton.styleFrom(
                fixedSize: const Size(48, 48),
                backgroundColor: AppTokens.surface,
                side: const BorderSide(color: AppTokens.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                ),
              ),
              icon: const Icon(
                Icons.person_rounded,
                color: AppTokens.textPrimary,
                size: 22,
              ),
            ),
          ],
        );
      },
    );
  }

  void _showFirebaseRequired(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Bu mod için çevrim içi Firebase bağlantısı gerekiyor.'),
      ),
    );
  }
}

class _PosterHeroDuelCard extends StatelessWidget {
  const _PosterHeroDuelCard({required this.onPlayRandom});

  final VoidCallback onPlayRandom;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTokens.heroStart, AppTokens.surface],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppTokens.radiusXl),
        border: Border.all(
          color: AppTokens.accent.withValues(alpha: .38),
          width: 1,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -18,
            top: 14,
            child: ExcludeSemantics(
              child: Icon(
                Icons.theaters_rounded,
                size: 148,
                color: Colors.white.withValues(alpha: .04),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.xl,
              AppTokens.md,
              AppTokens.xl,
              AppTokens.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CinemaFilmStripBar(color: AppTokens.accent),
                const SizedBox(height: AppTokens.lg),
                Wrap(
                  spacing: AppTokens.sm,
                  runSpacing: AppTokens.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    CinemaStatusPill(
                      label: 'CANLI 1V1 DÜELLO',
                      icon: Icons.bolt_rounded,
                      color: AppTokens.accent,
                      backgroundColor: AppTokens.accent.withValues(alpha: .16),
                      useMono: true,
                    ),
                    Text(
                      'HIZ BONUSU · SERİ',
                      style: AppTokens.mono(
                        size: 11,
                        color: AppTokens.textMuted,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTokens.lg),
                Text(
                  'Sinema Bilgini\nPerdeye Taşı',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontSize: 30,
                        letterSpacing: -0.9,
                      ),
                ),
                const SizedBox(height: AppTokens.sm),
                Text(
                  'Aynı 10 soru, hız puanı, gerçek rakip.',
                  style: AppTokens.serifItalic(
                    size: 15,
                    color: AppTokens.textSecondary,
                  ),
                ),
                const SizedBox(height: AppTokens.xl),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: onPlayRandom,
                    icon: const ExcludeSemantics(
                      child: Icon(Icons.bolt_rounded),
                    ),
                    label: const Text('Rastgele rakip bul'),
                  ),
                ),
                const SizedBox(height: AppTokens.lg),
                const CinemaFilmStripBar(color: AppTokens.borderStrong),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FramedFeatureBanner extends StatelessWidget {
  const _FramedFeatureBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CinemaCard(
      onTap: onTap,
      semanticsLabel: 'Kareden film tahmini. 5 karede filmi bul',
      backgroundColor: AppTokens.surfaceElevated,
      borderColor: AppTokens.gold.withValues(alpha: .40),
      padding: const EdgeInsets.all(AppTokens.lg),
      child: Row(
        children: [
          ExcludeSemantics(
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppTokens.gold.withValues(alpha: .16),
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                border: Border.all(color: AppTokens.gold.withValues(alpha: .36)),
              ),
              child: const Icon(
                Icons.photo_camera_back_rounded,
                color: AppTokens.gold,
                size: 24,
              ),
            ),
          ),
          const SizedBox(width: AppTokens.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppTokens.sm,
                  runSpacing: AppTokens.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      'Kareden film tahmini',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: AppTokens.textPrimary,
                      ),
                    ),
                    CinemaStatusPill(
                      label: 'FRAMED · TMDB',
                      color: AppTokens.gold,
                      backgroundColor: AppTokens.gold.withValues(alpha: .14),
                      useMono: true,
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                const Text(
                  'Sahne karelerinden ve ipuçlarından filmi bul',
                  style: TextStyle(
                    color: AppTokens.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppTokens.sm),
          const ExcludeSemantics(
            child: Icon(
              Icons.chevron_right_rounded,
              color: AppTokens.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuoteFeatureBanner extends StatelessWidget {
  const _QuoteFeatureBanner({required this.onTap});

  final VoidCallback onTap;

  static const Color _accent = Color(0xFF2DD4BF);

  @override
  Widget build(BuildContext context) {
    return CinemaCard(
      onTap: onTap,
      semanticsLabel: 'Replikten film bil. İkonik diyaloglardan filmi tahmin et',
      backgroundColor: AppTokens.surfaceElevated,
      borderColor: _accent.withValues(alpha: .40),
      padding: const EdgeInsets.all(AppTokens.lg),
      child: Row(
        children: [
          ExcludeSemantics(
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: _accent.withValues(alpha: .16),
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                border: Border.all(color: _accent.withValues(alpha: .36)),
              ),
              child: const Icon(
                Icons.format_quote_rounded,
                color: _accent,
                size: 24,
              ),
            ),
          ),
          const SizedBox(width: AppTokens.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppTokens.sm,
                  runSpacing: AppTokens.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      'Replikten film bil',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: AppTokens.textPrimary,
                      ),
                    ),
                    CinemaStatusPill(
                      label: 'TR & DÜNYA · 1V1',
                      color: _accent,
                      backgroundColor: _accent.withValues(alpha: .14),
                      useMono: true,
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                const Text(
                  'Unutulmaz repliklerden ve ipuçlarından filmi bul',
                  style: TextStyle(
                    color: AppTokens.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppTokens.sm),
          const ExcludeSemantics(
            child: Icon(
              Icons.chevron_right_rounded,
              color: AppTokens.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _MistakeReviewBanner extends StatelessWidget {
  const _MistakeReviewBanner({
    required this.wrongCount,
    required this.onTap,
  });

  final int wrongCount;
  final VoidCallback onTap;

  static const Color _accent = Color(0xFFA78BFA);

  @override
  Widget build(BuildContext context) {
    return CinemaCard(
      onTap: onTap,
      semanticsLabel: 'Yanlışlarını tekrarla, $wrongCount soru',
      backgroundColor: AppTokens.surfaceElevated,
      borderColor: _accent.withValues(alpha: .42),
      padding: const EdgeInsets.all(AppTokens.lg),
      child: Row(
        children: [
          ExcludeSemantics(
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: _accent.withValues(alpha: .16),
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                border: Border.all(color: _accent.withValues(alpha: .36)),
              ),
              child: const Icon(
                Icons.auto_fix_high_rounded,
                color: _accent,
                size: 24,
              ),
            ),
          ),
          const SizedBox(width: AppTokens.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppTokens.sm,
                  runSpacing: AppTokens.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Yanlışlarını tekrarla ($wrongCount soru)',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: AppTokens.textPrimary,
                      ),
                    ),
                    CinemaStatusPill(
                      label: 'HATA DEFTERİ',
                      color: _accent,
                      backgroundColor: _accent.withValues(alpha: .14),
                      useMono: true,
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                const Text(
                  'Doğru bildikçe listeden düşer, eksiğini kapat',
                  style: TextStyle(
                    color: AppTokens.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppTokens.sm),
          const ExcludeSemantics(
            child: Icon(
              Icons.chevron_right_rounded,
              color: AppTokens.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _BentoModeGrid extends StatelessWidget {
  const _BentoModeGrid({
    required this.firebaseReady,
    required this.uid,
    required this.onFriendTap,
    required this.onSoloTap,
  });

  final bool firebaseReady;
  final String? uid;
  final VoidCallback onFriendTap;
  final VoidCallback onSoloTap;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return LayoutBuilder(
      builder: (context, constraints) {
        final stackVertically = constraints.maxWidth < 340 || textScale > 1.35;

        final friendTile = _BentoModeTile(
          eyebrow: 'ÖZEL ODA',
          icon: Icons.group_add_rounded,
          accentColor: AppTokens.gold,
          title: 'Arkadaşınla oyna',
          subtitle: firebaseReady && uid != null
              ? 'Özel ayarlar · Rövanş'
              : 'Firebase gerekli',
          onTap: onFriendTap,
        );

        final soloTile = _BentoModeTile(
          eyebrow: 'PRATİK',
          icon: Icons.person_rounded,
          accentColor: AppTokens.accent,
          title: 'Tek kişilik oyna',
          subtitle: '10 soruluk alıştırma',
          onTap: onSoloTap,
        );

        if (stackVertically) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              friendTile,
              const SizedBox(height: AppTokens.md),
              soloTile,
            ],
          );
        }

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: friendTile),
              const SizedBox(width: AppTokens.md),
              Expanded(child: soloTile),
            ],
          ),
        );
      },
    );
  }
}

class _BentoModeTile extends StatelessWidget {
  const _BentoModeTile({
    required this.eyebrow,
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String eyebrow;
  final IconData icon;
  final Color accentColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CinemaCard(
      onTap: onTap,
      semanticsLabel: '$title. $subtitle',
      backgroundColor: AppTokens.surface,
      borderColor: accentColor.withValues(alpha: .28),
      padding: const EdgeInsets.all(AppTokens.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: .14),
                    borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                    border: Border.all(
                      color: accentColor.withValues(alpha: .30),
                    ),
                  ),
                  child: Icon(icon, color: accentColor, size: 22),
                ),
              ),
              const Spacer(),
              const ExcludeSemantics(
                child: Icon(
                  Icons.arrow_outward_rounded,
                  size: 18,
                  color: AppTokens.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.lg),
          Text(
            eyebrow,
            style: AppTokens.mono(
              size: 10,
              color: accentColor,
              letterSpacing: 1.4,
            ),
          ),
          const SizedBox(height: AppTokens.xs),
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 16,
              height: 1.2,
              color: AppTokens.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              color: AppTokens.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _PlayerStatsStrip extends StatelessWidget {
  const _PlayerStatsStrip({
    required this.uid,
    required this.currentWeekId,
  });

  final String uid;
  final String currentWeekId;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Map<String, dynamic>?>(
      stream: ProfileService.watchProfile(uid),
      builder: (context, snapshot) {
        final profile = snapshot.data ?? const <String, dynamic>{};
        final matches = (profile['matches'] as num?)?.toInt() ?? 0;
        final wins = (profile['wins'] as num?)?.toInt() ?? 0;
        final weeklyPoints =
            GameRules.effectiveWeeklyPoints(profile, currentWeekId);
        final winRate =
            matches == 0 ? '—' : '%${(wins * 100 / matches).round()}';

        return CinemaCard(
          backgroundColor: AppTokens.surfaceElevated,
          padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.sm,
            vertical: AppTokens.md,
          ),
          child: IntrinsicHeight(
            child: Row(
              children: [
                _StatChip(label: 'MAÇ', value: '$matches'),
                const VerticalDivider(width: 1),
                _StatChip(label: 'GALİBİYET', value: '$wins'),
                const VerticalDivider(width: 1),
                _StatChip(label: 'ORAN', value: winRate),
                const VerticalDivider(width: 1),
                _StatChip(
                  label: 'HAFTALIK',
                  value: '${weeklyPoints}P',
                  accent: true,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.label,
    required this.value,
    this.accent = false,
  });

  final String label;
  final String value;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppTokens.xs),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                style: AppTokens.mono(
                  size: 16,
                  weight: FontWeight.w800,
                  color: accent ? AppTokens.gold : AppTokens.textPrimary,
                  letterSpacing: 0,
                ),
              ),
            ),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: AppTokens.mono(
                  size: 9,
                  color: AppTokens.textMuted,
                  letterSpacing: 0.9,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeeklyPreviewCard extends StatelessWidget {
  const _WeeklyPreviewCard({
    required this.firebaseReady,
    required this.uid,
  });

  final bool firebaseReady;
  final String? uid;

  @override
  Widget build(BuildContext context) {
    if (!firebaseReady || uid == null) {
      return const CinemaCard(
        child: Text(
          'Haftalık sıralama önizlemesi için Firebase bağlantısı gerekir.',
          style: TextStyle(color: AppTokens.textSecondary, fontSize: 13),
        ),
      );
    }

    return StreamBuilder<List<LeaderboardEntry>>(
      stream: LeaderboardService.watchCurrentWeek(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const CinemaCard(
            padding: EdgeInsets.all(AppTokens.xl),
            child: Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppTokens.accent,
                ),
              ),
            ),
          );
        }

        final topThree = (snapshot.data ?? const <LeaderboardEntry>[])
            .take(3)
            .toList(growable: false);

        if (topThree.isEmpty) {
          return const CinemaCard(
            child: Text(
              'Bu hafta henüz puan kazanan yok. İlk çevrim içi maçını oyna!',
              style: TextStyle(color: AppTokens.textSecondary, fontSize: 13),
            ),
          );
        }

        return CinemaCard(
          padding: const EdgeInsets.all(AppTokens.lg),
          child: Column(
            children: List.generate(topThree.length, (i) {
              final entry = topThree[i];
              final isMe = entry.uid == uid;
              return Column(
                children: [
                  if (i > 0)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: AppTokens.sm),
                      child: Divider(),
                    ),
                  InkWell(
                    borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => PlayerProfileScreen(
                            targetUid: entry.uid,
                            myUid: uid!,
                          ),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: _PreviewPlayer(
                        rankIndex: i,
                        name: isMe ? '${entry.username} (Sen)' : entry.username,
                        score: '${entry.points} p',
                      ),
                    ),
                  ),
                ],
              );
            }),
          ),
        );
      },
    );
  }
}

class _PreviewPlayer extends StatelessWidget {
  const _PreviewPlayer({
    required this.rankIndex,
    required this.name,
    required this.score,
  });

  final int rankIndex;
  final String name;
  final String score;

  @override
  Widget build(BuildContext context) {
    final badgeColor = switch (rankIndex) {
      0 => AppTokens.gold,
      1 => AppTokens.silver,
      _ => AppTokens.bronze,
    };

    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: badgeColor.withValues(alpha: .16),
            borderRadius: BorderRadius.circular(AppTokens.radiusSm),
            border: Border.all(color: badgeColor.withValues(alpha: .45)),
          ),
          child: Text(
            '#0${rankIndex + 1}',
            style: AppTokens.mono(
              size: 11,
              weight: FontWeight.w800,
              color: badgeColor,
              letterSpacing: 0,
            ),
          ),
        ),
        const SizedBox(width: AppTokens.md),
        Expanded(
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppTokens.textPrimary,
            ),
          ),
        ),
        const SizedBox(width: AppTokens.sm),
        Text(
          score,
          style: AppTokens.mono(
            size: 12,
            weight: FontWeight.w700,
            color: badgeColor,
            letterSpacing: 0.4,
          ),
        ),
      ],
    );
  }
}
