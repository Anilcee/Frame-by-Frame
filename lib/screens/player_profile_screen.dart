import 'package:material_ui/material_ui.dart';

import '../models/category.dart';
import '../models/match_history_entry.dart';
import '../services/leaderboard_service.dart';
import '../services/profile_service.dart';
import '../theme/app_tokens.dart';
import '../utils/game_rules.dart';
import '../widgets/cinema_widgets.dart';
import 'match_review_screen.dart';

class PlayerProfileScreen extends StatefulWidget {
  const PlayerProfileScreen({
    super.key,
    required this.targetUid,
    required this.myUid,
  });

  final String targetUid;
  final String myUid;

  @override
  State<PlayerProfileScreen> createState() => _PlayerProfileScreenState();
}

class _PlayerProfileScreenState extends State<PlayerProfileScreen> {
  late final Future<_PlayerBundle> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_PlayerBundle> _load() async {
    final profile = await ProfileService.load(widget.targetUid);
    final myName = await ProfileService.loadUsername(widget.myUid);
    HeadToHeadSummary? h2h;
    if (widget.targetUid != widget.myUid) {
      h2h = await ProfileService.loadHeadToHead(
        myUid: widget.myUid,
        opponentUid: widget.targetUid,
      );
    }
    return _PlayerBundle(
      profile: profile ?? const <String, dynamic>{},
      myName: myName,
      headToHead: h2h,
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentWeekId = LeaderboardService.currentWeekId;
    return Scaffold(
      appBar: AppBar(title: const Text('Oyuncu Profili')),
      body: CinemaSpotlightBackdrop(
        glowColor: AppTokens.gold,
        intensity: 0.16,
        child: SafeArea(
          top: false,
          child: FutureBuilder<_PlayerBundle>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(color: AppTokens.accent),
                );
              }
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppTokens.xxl),
                    child: Text(
                      'Oyuncu profili yüklenemedi: ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              final bundle = snapshot.data!;
              final profile = bundle.profile;
              final name = profile['username'] as String? ?? 'Oyuncu';
              final matches = (profile['matches'] as num?)?.toInt() ?? 0;
              final wins = (profile['wins'] as num?)?.toInt() ?? 0;
              final losses = (profile['losses'] as num?)?.toInt() ?? 0;
              final draws = (profile['draws'] as num?)?.toInt() ?? 0;
              final winRate =
                  matches == 0 ? '—' : '%${(wins * 100 / matches).round()}';
              final weeklyPoints =
                  GameRules.effectiveWeeklyPoints(profile, currentWeekId);
              final h2h = bundle.headToHead;

              return CinemaResponsiveBody(
                builder: (context, padding) => ListView(
                  padding: padding,
                  children: [
                    CinemaCard(
                      backgroundColor: AppTokens.surfaceElevated,
                      borderColor: AppTokens.gold.withValues(alpha: .36),
                      padding: const EdgeInsets.all(AppTokens.xl),
                      child: Row(
                        children: [
                          ExcludeSemantics(
                            child: Container(
                              width: 56,
                              height: 56,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: AppTokens.bg,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppTokens.gold.withValues(alpha: .55),
                                ),
                              ),
                              child: Text(
                                name.trim().isEmpty
                                    ? 'O'
                                    : name.trim().characters.first.toUpperCase(),
                                style: AppTokens.mono(
                                  size: 22,
                                  weight: FontWeight.w800,
                                  color: AppTokens.gold,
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
                                  widget.targetUid == widget.myUid
                                      ? '$name (Sen)'
                                      : name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Kazanma oranı: $winRate',
                                  style: AppTokens.serifItalic(size: 13),
                                ),
                              ],
                            ),
                          ),
                          CinemaStatusPill(
                            label: '$weeklyPoints P',
                            icon: Icons.emoji_events_rounded,
                            color: AppTokens.gold,
                            backgroundColor:
                                AppTokens.gold.withValues(alpha: .14),
                            useMono: true,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppTokens.xl),
                    const CinemaSectionHeader(
                      eyebrow: 'İSTATİSTİKLER',
                      title: 'Genel performans',
                    ),
                    const SizedBox(height: AppTokens.md),
                    Row(
                      children: [
                        Expanded(
                          child: _MiniStat(label: 'Toplam maç', value: '$matches'),
                        ),
                        const SizedBox(width: AppTokens.md),
                        Expanded(
                          child: _MiniStat(
                            label: 'Galibiyet',
                            value: '$wins',
                            color: AppTokens.success,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTokens.md),
                    Row(
                      children: [
                        Expanded(
                          child: _MiniStat(label: 'Mağlubiyet', value: '$losses'),
                        ),
                        const SizedBox(width: AppTokens.md),
                        Expanded(
                          child: _MiniStat(label: 'Beraberlik', value: '$draws'),
                        ),
                      ],
                    ),
                    if (h2h != null) ...[
                      const SizedBox(height: AppTokens.xxl),
                      const CinemaSectionHeader(
                        eyebrow: 'REKABET',
                        title: 'Aranızdaki maçlar',
                      ),
                      const SizedBox(height: AppTokens.md),
                      CinemaCard(
                        backgroundColor: AppTokens.surfaceElevated,
                        borderColor: AppTokens.accent.withValues(alpha: .32),
                        padding: const EdgeInsets.all(AppTokens.lg),
                        child: h2h.matches.isEmpty
                            ? const Text(
                                'Bu oyuncuyla henüz karşılıklı maç oynamadın.',
                                style: TextStyle(color: AppTokens.textSecondary),
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      _H2HCounter(
                                        label: 'SEN',
                                        value: '${h2h.wins}',
                                        color: AppTokens.success,
                                      ),
                                      const VerticalDivider(width: 1),
                                      _H2HCounter(
                                        label: 'BERABERE',
                                        value: '${h2h.draws}',
                                        color: AppTokens.gold,
                                      ),
                                      const VerticalDivider(width: 1),
                                      _H2HCounter(
                                        label: 'RAKİP',
                                        value: '${h2h.losses}',
                                        color: AppTokens.accent,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                      ),
                      if (h2h.matches.isNotEmpty) ...[
                        const SizedBox(height: AppTokens.md),
                        ...h2h.matches.map(
                          (match) => Padding(
                            padding: const EdgeInsets.only(bottom: AppTokens.sm),
                            child: CinemaCard(
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => MatchReviewScreen(
                                      entry: match,
                                      myName: bundle.myName,
                                    ),
                                  ),
                                );
                              },
                              padding: const EdgeInsets.all(AppTokens.md),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          CinemaCategory.byId(match.categoryId)
                                              .title,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 14,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${match.myScore} — ${match.opponentScore}',
                                          style: AppTokens.mono(
                                            size: 12,
                                            color: match.outcome == 'wins'
                                                ? AppTokens.success
                                                : AppTokens.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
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
                        ),
                      ],
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PlayerBundle {
  const _PlayerBundle({
    required this.profile,
    required this.myName,
    required this.headToHead,
  });

  final Map<String, dynamic> profile;
  final String myName;
  final HeadToHeadSummary? headToHead;
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    this.color,
  });

  final String label;
  final String value;
  final Color? color;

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
              size: 22,
              weight: FontWeight.w800,
              color: color ?? AppTokens.textPrimary,
              letterSpacing: 0,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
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

class _H2HCounter extends StatelessWidget {
  const _H2HCounter({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: AppTokens.mono(
              size: 22,
              weight: FontWeight.w800,
              color: color,
              letterSpacing: 0,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: AppTokens.mono(
              size: 9,
              color: AppTokens.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
