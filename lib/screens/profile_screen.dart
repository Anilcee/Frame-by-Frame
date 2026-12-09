import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/category.dart';
import '../models/local_stats.dart';
import '../models/match_history_entry.dart';
import '../services/feedback_service.dart';
import '../services/leaderboard_service.dart';
import '../services/local_stats_service.dart';
import '../services/profile_service.dart';
import '../theme/app_tokens.dart';
import '../utils/game_rules.dart';
import '../widgets/cinema_widgets.dart';
import 'match_review_screen.dart';
import 'mistake_review_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.firebaseReady,
    required this.uid,
  });

  final bool firebaseReady;
  final String? uid;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _controller = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    LocalStatsService.ensureLoaded();
  }

  Future<void> _saveName() async {
    final uid = widget.uid;
    final normalized = GameRules.validateUsername(_controller.text);
    if (uid == null || normalized == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kullanıcı adı 2-20 karakter arasında olmalı.'),
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      await ProfileService.changeUsername(uid, normalized);
      _controller.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Kullanıcı adın güncellendi.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ad kaydedilemedi. Bağlantını ve kuralları kontrol et.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final online = widget.firebaseReady && widget.uid != null;
    final currentWeekId = LeaderboardService.currentWeekId;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ValueListenableBuilder<LocalStatsSnapshot>(
        valueListenable: LocalStatsService.notifier,
        builder: (context, localStats, _) {
          if (!online) {
            return _buildBody(
              context: context,
              localStats: localStats,
              profile: const <String, dynamic>{},
              online: false,
              currentWeekId: currentWeekId,
              firebaseError: null,
            );
          }

          return StreamBuilder<Map<String, dynamic>?>(
            stream: ProfileService.watchProfile(widget.uid!),
            builder: (context, snapshot) {
              return _buildBody(
                context: context,
                localStats: localStats,
                profile: snapshot.data ?? const <String, dynamic>{},
                online: true,
                currentWeekId: currentWeekId,
                firebaseError: snapshot.hasError ? snapshot.error : null,
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildBody({
    required BuildContext context,
    required LocalStatsSnapshot localStats,
    required Map<String, dynamic> profile,
    required bool online,
    required String currentWeekId,
    required Object? firebaseError,
  }) {
    final name = profile['username'] as String? ?? 'Sinefil Oyuncu';
    final fbMatches = (profile['matches'] as num?)?.toInt() ?? 0;
    final fbWins = (profile['wins'] as num?)?.toInt() ?? 0;
    final fbLosses = (profile['losses'] as num?)?.toInt() ?? 0;
    final fbDraws = (profile['draws'] as num?)?.toInt() ?? 0;
    final totalMatches = fbMatches + localStats.botGames;
    final totalWins = fbWins + localStats.botWins;
    final winRatio = totalMatches == 0 ? 0.0 : totalWins / totalMatches;
    final winRate =
        totalMatches == 0 ? '—' : '%${(winRatio * 100).round()}';
    final weeklyPoints =
        GameRules.effectiveWeeklyPoints(profile, currentWeekId);

    return CinemaResponsiveBody(
      bottomInset: AppTokens.xl,
      builder: (context, padding) => ListView(
        padding: padding,
        children: [
          _CinephilePassCard(
            name: name,
            winRatio: winRatio,
            winRateLabel: winRate,
            weeklyPoints: weeklyPoints,
            xp: localStats.xp,
            rank: localStats.rank,
          ),
          const SizedBox(height: AppTokens.lg),
          _MistakeNotebookCard(
            wrongCount: localStats.wrongQuestionIds.length,
            fixedCount: localStats.fixedMistakesCount,
            onTap: () {
              FeedbackService.tap();
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const MistakeReviewScreen(),
                ),
              );
            },
          ),
          const SizedBox(height: AppTokens.xl),
          const CinemaSectionHeader(
            eyebrow: 'REKORLAR',
            title: 'Mod skorları',
          ),
          const SizedBox(height: AppTokens.md),
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  label: 'Solo rekor (${localStats.soloGames} tur)',
                  value: '${localStats.bestSoloScore}',
                  accentColor: AppTokens.accent,
                ),
              ),
              const SizedBox(width: AppTokens.md),
              Expanded(
                child: _StatTile(
                  label: 'Framed rekor (${localStats.framedGames} tur)',
                  value: '${localStats.bestFramedScore}',
                  accentColor: AppTokens.gold,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.md),
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  label: 'Replik rekor (${localStats.quoteGames} tur)',
                  value: '${localStats.bestQuoteScore}',
                  accentColor: const Color(0xFF2DD4BF),
                ),
              ),
              const SizedBox(width: AppTokens.md),
              Expanded(
                child: _StatTile(
                  label: '1v1 Bot (${localStats.botWins}/${localStats.botGames} G)',
                  value: '${localStats.bestBotScore}',
                  accentColor: const Color(0xFFA78BFA),
                ),
              ),
            ],
          ),
          if (online) ...[
            const SizedBox(height: AppTokens.xl),
            const CinemaSectionHeader(
              eyebrow: 'CANLI DÜELLO',
              title: '1v1 istatistikleri',
            ),
            const SizedBox(height: AppTokens.md),
            Row(
              children: [
                Expanded(
                  child: _StatTile(label: 'Toplam maç', value: '$fbMatches'),
                ),
                const SizedBox(width: AppTokens.md),
                Expanded(
                  child: _StatTile(
                    label: 'Galibiyet',
                    value: '$fbWins',
                    accentColor: AppTokens.success,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.md),
            Row(
              children: [
                Expanded(
                  child: _StatTile(label: 'Mağlubiyet', value: '$fbLosses'),
                ),
                const SizedBox(width: AppTokens.md),
                Expanded(
                  child: _StatTile(label: 'Beraberlik', value: '$fbDraws'),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppTokens.xl),
          CinemaSectionHeader(
            eyebrow: 'KOLEKSİYON',
            title:
                'Rozetler (${localStats.unlockedBadges.length}/${CinephileBadge.all.length})',
          ),
          const SizedBox(height: AppTokens.md),
          _BadgesGrid(unlockedIds: localStats.unlockedBadges),
          const SizedBox(height: AppTokens.xl),
          const CinemaSectionHeader(
            eyebrow: 'ANALİZ',
            title: 'Kategori başarısı',
          ),
          const SizedBox(height: AppTokens.md),
          _CategoryAccuracyCard(
            categoryCorrect: localStats.categoryCorrect,
            categoryTotal: localStats.categoryTotal,
          ),
          const SizedBox(height: AppTokens.xl),
          CinemaSectionHeader(
            eyebrow: 'SİNEFİL LİSTESİ',
            title: 'İzleme listem (${localStats.watchlist.length})',
          ),
          const SizedBox(height: AppTokens.md),
          _WatchlistSection(movies: localStats.watchlist),
          const SizedBox(height: AppTokens.xl),
          const CinemaSectionHeader(
            eyebrow: 'GEÇMİŞ',
            title: 'Son maçlarım',
          ),
          const SizedBox(height: AppTokens.md),
          _MatchHistorySection(
            online: online,
            uid: widget.uid,
            myName: name,
            localBotMatches: localStats.localMatches,
          ),
          const SizedBox(height: AppTokens.xl),
          const CinemaSectionHeader(
            eyebrow: 'DENEYİM',
            title: 'Geri bildirim ayarları',
          ),
          const SizedBox(height: AppTokens.md),
          CinemaCard(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.md,
              vertical: AppTokens.xs,
            ),
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Dokunsal geri bildirim (Haptic)'),
                  subtitle: const Text(
                    'Doğru/yanlış cevap, joker ve son 3 sn uyarısı',
                    style: TextStyle(fontSize: 12),
                  ),
                  value: localStats.hapticsEnabled,
                  onChanged: (value) {
                    LocalStatsService.setFeedbackPrefs(hapticsEnabled: value);
                    if (value) FeedbackService.tap();
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Kısa ses efektleri'),
                  subtitle: const Text(
                    'Sistem tıklama sesi (sessize alınabilir)',
                    style: TextStyle(fontSize: 12),
                  ),
                  value: localStats.soundEnabled,
                  onChanged: (value) {
                    LocalStatsService.setFeedbackPrefs(soundEnabled: value);
                  },
                ),
              ],
            ),
          ),
          if (online) ...[
            const SizedBox(height: AppTokens.xxl),
            const CinemaSectionHeader(
              eyebrow: 'HESAP',
              title: 'Kullanıcı adını değiştir',
            ),
            const SizedBox(height: AppTokens.md),
            CinemaCard(
              padding: const EdgeInsets.all(AppTokens.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _controller,
                    maxLength: 20,
                    onSubmitted: (_) => _saving ? null : _saveName(),
                    decoration: const InputDecoration(
                      labelText: 'Yeni kullanıcı adı',
                      hintText: '2-20 karakter',
                      prefixIcon: ExcludeSemantics(
                        child: Icon(Icons.edit_rounded),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppTokens.sm),
                  FilledButton(
                    onPressed: _saving ? null : _saveName,
                    child: Text(_saving ? 'Kaydediliyor…' : 'Adı güncelle'),
                  ),
                ],
              ),
            ),
          ],
          if (firebaseError != null)
            Padding(
              padding: const EdgeInsets.only(top: AppTokens.md),
              child: Text(
                'Profil verisi alınamadı: $firebaseError',
                style: const TextStyle(
                  color: AppTokens.warning,
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MistakeNotebookCard extends StatelessWidget {
  const _MistakeNotebookCard({
    required this.wrongCount,
    required this.fixedCount,
    required this.onTap,
  });

  final int wrongCount;
  final int fixedCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const color = Color(0xFFA78BFA);
    return CinemaCard(
      onTap: onTap,
      backgroundColor: AppTokens.surfaceElevated,
      borderColor: color.withValues(alpha: wrongCount > 0 ? .45 : .24),
      padding: const EdgeInsets.all(AppTokens.lg),
      child: Row(
        children: [
          ExcludeSemantics(
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: .16),
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
              ),
              child: const Icon(Icons.auto_fix_high_rounded, color: color),
            ),
          ),
          const SizedBox(width: AppTokens.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  wrongCount > 0
                      ? 'Yanlışlarını Telafi Et ($wrongCount soru)'
                      : 'Hata Defteri (Tertemiz)',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  fixedCount > 0
                      ? 'Şimdiye kadar $fixedCount soruyu telafi ettin'
                      : 'Yanlış yaptığın sorular burada birikir',
                  style: const TextStyle(
                    color: AppTokens.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const ExcludeSemantics(
            child: Icon(Icons.chevron_right_rounded, color: AppTokens.textMuted),
          ),
        ],
      ),
    );
  }
}

class _BadgesGrid extends StatelessWidget {
  const _BadgesGrid({required this.unlockedIds});

  final Set<String> unlockedIds;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppTokens.sm,
      runSpacing: AppTokens.sm,
      children: CinephileBadge.all.map((badge) {
        final unlocked = unlockedIds.contains(badge.id);
        return Tooltip(
          message: badge.description,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.md,
              vertical: AppTokens.sm,
            ),
            decoration: BoxDecoration(
              color: unlocked
                  ? badge.color.withValues(alpha: .14)
                  : AppTokens.surface,
              borderRadius: BorderRadius.circular(AppTokens.radiusMd),
              border: Border.all(
                color: unlocked
                    ? badge.color.withValues(alpha: .55)
                    : AppTokens.border,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ExcludeSemantics(
                  child: Icon(
                    unlocked ? badge.icon : Icons.lock_outline_rounded,
                    size: 16,
                    color: unlocked ? badge.color : AppTokens.textMuted,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  badge.title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: unlocked
                        ? AppTokens.textPrimary
                        : AppTokens.textMuted,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _CategoryAccuracyCard extends StatelessWidget {
  const _CategoryAccuracyCard({
    required this.categoryCorrect,
    required this.categoryTotal,
  });

  final Map<String, int> categoryCorrect;
  final Map<String, int> categoryTotal;

  @override
  Widget build(BuildContext context) {
    final played = categoryTotal.entries
        .where((e) => e.value > 0)
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    if (played.isEmpty) {
      return const CinemaCard(
        child: Text(
          'Henüz kategori verisi yok. Solo, Bot veya Replik oynadıkça kategori başarı barların burada oluşur.',
          style: TextStyle(color: AppTokens.textSecondary),
        ),
      );
    }

    return CinemaCard(
      padding: const EdgeInsets.all(AppTokens.lg),
      child: Column(
        children: played.take(6).map((entry) {
          final category = CinemaCategory.byId(entry.key);
          final correct = categoryCorrect[entry.key] ?? 0;
          final total = entry.value;
          final ratio = (correct / total).clamp(0.0, 1.0);
          final pct = (ratio * 100).round();

          return Padding(
            padding: const EdgeInsets.only(bottom: AppTokens.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        category.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    Text(
                      '%$pct ($correct/$total)',
                      style: AppTokens.mono(
                        size: 12,
                        weight: FontWeight.w700,
                        color: category.color,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 7,
                    backgroundColor: AppTokens.surfaceSubtle,
                    valueColor: AlwaysStoppedAnimation<Color>(category.color),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _WatchlistSection extends StatelessWidget {
  const _WatchlistSection({required this.movies});

  final List<WatchlistMovie> movies;

  @override
  Widget build(BuildContext context) {
    if (movies.isEmpty) {
      return const CinemaCard(
        child: Text(
          'İzleme listen boş. Kareden Tahmin (Framed) modunda beğendiğin filmleri kaydedebilirsin.',
          style: TextStyle(color: AppTokens.textSecondary),
        ),
      );
    }

    return Column(
      children: movies.map((movie) {
        return Padding(
          padding: const EdgeInsets.only(bottom: AppTokens.sm),
          child: CinemaCard(
            padding: const EdgeInsets.all(AppTokens.md),
            child: Row(
              children: [
                if (movie.posterUrl != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: SizedBox(
                      width: 44,
                      height: 62,
                      child: Image.network(
                        movie.posterUrl!,
                        fit: BoxFit.cover,
                        headers: const {'User-Agent': 'FrameByFrameQuiz/1.0'},
                        errorBuilder: (_, __, ___) => Container(
                          color: AppTokens.surfaceSubtle,
                          child: const Icon(
                            Icons.movie_rounded,
                            size: 20,
                            color: AppTokens.gold,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTokens.md),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        movie.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${movie.director} · ${movie.year}'
                        '${movie.voteAverage > 0 ? ' · ★ ${movie.voteAverage.toStringAsFixed(1)}' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Listeden çıkar',
                  onPressed: () {
                    FeedbackService.tap();
                    LocalStatsService.removeFromWatchlist(movie.id);
                  },
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppTokens.textMuted,
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _MatchHistorySection extends StatelessWidget {
  const _MatchHistorySection({
    required this.online,
    required this.uid,
    required this.myName,
    required this.localBotMatches,
  });

  final bool online;
  final String? uid;
  final String myName;
  final List<MatchHistoryEntry> localBotMatches;

  Widget _buildList(BuildContext context, List<MatchHistoryEntry> entries) {
    if (entries.isEmpty) {
      return const CinemaCard(
        child: Text(
          'Henüz kayıtlı maçın yok. Canlı bir düello veya Bot maçı oyna, burada görünsün.',
          style: TextStyle(color: AppTokens.textSecondary),
        ),
      );
    }

    return Column(
      children: [
        for (final entry in entries.take(10))
          Padding(
            padding: const EdgeInsets.only(bottom: AppTokens.sm),
            child: CinemaCard(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => MatchReviewScreen(
                    entry: entry,
                    myName: myName,
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'vs ${entry.opponentName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${CinemaCategory.byId(entry.categoryId).title} · ${entry.myScore} - ${entry.opponentScore}',
                          style: AppTokens.mono(
                            size: 12,
                            color: AppTokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  CinemaStatusPill(
                    label: switch (entry.outcome) {
                      'wins' => 'GALİBİYET',
                      'losses' => 'MAĞLUBİYET',
                      _ => 'BERABERE',
                    },
                    color: switch (entry.outcome) {
                      'wins' => AppTokens.success,
                      'losses' => AppTokens.accent,
                      _ => AppTokens.textSecondary,
                    },
                    useMono: true,
                  ),
                  const ExcludeSemantics(
                    child: Icon(
                      Icons.chevron_right_rounded,
                      color: AppTokens.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!online || uid == null) {
      return _buildList(context, localBotMatches);
    }
    return StreamBuilder<List<MatchHistoryEntry>>(
      stream: ProfileService.watchMatchHistory(uid!),
      builder: (context, historySnapshot) {
        final remote = historySnapshot.data ?? const <MatchHistoryEntry>[];
        final merged = <MatchHistoryEntry>[...remote, ...localBotMatches]
          ..sort((a, b) => b.finishedAtMs.compareTo(a.finishedAtMs));
        return _buildList(context, merged);
      },
    );
  }
}

class _CinephilePassCard extends StatelessWidget {
  const _CinephilePassCard({
    required this.name,
    required this.winRatio,
    required this.winRateLabel,
    required this.weeklyPoints,
    required this.xp,
    required this.rank,
  });

  final String name;
  final double winRatio;
  final String winRateLabel;
  final int weeklyPoints;
  final int xp;
  final CinephileRank rank;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty
        ? 'S'
        : name.trim().characters.first.toUpperCase();
    final progress = rank.progressFor(xp);
    final nextLabel = rank.nextXp == null
        ? 'ZİRVE RÜTBE · $xp XP'
        : '$xp / ${rank.nextXp} XP';

    return Container(
      padding: const EdgeInsets.all(AppTokens.xl),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTokens.heroStart, AppTokens.surface],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppTokens.radiusXl),
        border: Border.all(color: AppTokens.accent.withValues(alpha: .36)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppTokens.sm,
            runSpacing: AppTokens.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              CinemaStatusPill(
                icon: rank.icon,
                label: rank.upperTitle,
                color: rank.color,
                backgroundColor: rank.color.withValues(alpha: .16),
                useMono: true,
              ),
              CinemaStatusPill(
                label: '$weeklyPoints PUAN',
                icon: Icons.emoji_events_rounded,
                color: AppTokens.gold,
                backgroundColor: AppTokens.gold.withValues(alpha: .14),
                useMono: true,
              ),
            ],
          ),
          const SizedBox(height: AppTokens.lg),
          Row(
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 58,
                  height: 58,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppTokens.bg,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppTokens.accent.withValues(alpha: .55),
                      width: 1.5,
                    ),
                  ),
                  child: Text(
                    initial,
                    style: AppTokens.mono(
                      size: 22,
                      weight: FontWeight.w800,
                      color: AppTokens.accent,
                      letterSpacing: 0,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppTokens.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Kazanma oranı: $winRateLabel',
                      style: AppTokens.serifItalic(size: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppTokens.md),
              _WinRateRing(ratio: winRatio, label: winRateLabel),
            ],
          ),
          const SizedBox(height: AppTokens.lg),
          Wrap(
            spacing: AppTokens.sm,
            runSpacing: AppTokens.xs,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Text(
                'SİNEFİL RÜTBESİ',
                style: AppTokens.mono(
                  size: 10,
                  color: AppTokens.textMuted,
                  letterSpacing: 1.2,
                ),
              ),
              Text(
                nextLabel,
                style: AppTokens.mono(
                  size: 10,
                  weight: FontWeight.w700,
                  color: rank.color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              backgroundColor: AppTokens.bg.withValues(alpha: .7),
              valueColor: AlwaysStoppedAnimation<Color>(rank.color),
            ),
          ),
        ],
      ),
    );
  }
}

class _WinRateRing extends StatelessWidget {
  const _WinRateRing({required this.ratio, required this.label});

  final double ratio;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Kazanma oranı $label',
      child: SizedBox(
        width: 56,
        height: 56,
        child: CustomPaint(
          painter: _WinRingPainter(ratio: ratio),
          child: Center(
            child: ExcludeSemantics(
              child: Text(
                label,
                style: AppTokens.mono(
                  size: 11,
                  weight: FontWeight.w800,
                  color: AppTokens.textPrimary,
                  letterSpacing: 0,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WinRingPainter extends CustomPainter {
  const _WinRingPainter({required this.ratio});

  final double ratio;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 4.0;
    final rect = (Offset.zero & size).deflate(stroke);
    final track = Paint()
      ..color = AppTokens.surfaceSubtle
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawArc(rect, 0, math.pi * 2, false, track);

    if (ratio > 0) {
      final arc = Paint()
        ..color = AppTokens.gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * ratio.clamp(0.0, 1.0),
        false,
        arc,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WinRingPainter oldDelegate) =>
      oldDelegate.ratio != ratio;
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    this.accentColor,
  });

  final String label;
  final String value;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    return CinemaCard(
      padding: const EdgeInsets.all(AppTokens.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: AppTokens.mono(
              size: 24,
              weight: FontWeight.w800,
              color: accentColor ?? AppTokens.textPrimary,
              letterSpacing: 0,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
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
