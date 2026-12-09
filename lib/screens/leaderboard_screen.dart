import 'package:material_ui/material_ui.dart';

import '../services/leaderboard_service.dart';
import '../theme/app_tokens.dart';
import 'player_profile_screen.dart';
import '../widgets/cinema_widgets.dart';

class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({
    super.key,
    required this.firebaseReady,
    required this.uid,
  });

  final bool firebaseReady;
  final String? uid;

  @override
  Widget build(BuildContext context) {
    if (!firebaseReady || uid == null) {
      return const Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(AppTokens.xxl),
            child: CinemaCard(
              child: Text(
                'Haftalık liderlik tablosunu görmek için Firebase bağlantısı gerekir.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTokens.textSecondary),
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: StreamBuilder<List<LeaderboardEntry>>(
        stream: LeaderboardService.watchCurrentWeek(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: AppTokens.gold),
            );
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppTokens.xxl),
                child: Text(
                  'Sıralama alınamadı: ${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final players = snapshot.data ?? const <LeaderboardEntry>[];
          final ownIndex = players.indexWhere((player) => player.uid == uid);
          final ownRank = ownIndex < 0 ? null : ownIndex + 1;

          return CinemaResponsiveBody(
            bottomInset: AppTokens.xl,
            builder: (context, padding) => ListView(
              padding: padding,
              children: [
                CinemaCard(
                  backgroundColor: AppTokens.surfaceElevated,
                  borderColor: AppTokens.gold.withValues(alpha: .38),
                  padding: const EdgeInsets.all(AppTokens.xl),
                  child: Row(
                    children: [
                      const ExcludeSemantics(
                        child: Icon(
                          Icons.emoji_events_rounded,
                          size: 38,
                          color: AppTokens.gold,
                        ),
                      ),
                      const SizedBox(width: AppTokens.lg),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'HAFTALIK ÖDÜL GECESİ',
                              style: AppTokens.mono(
                                size: 11,
                                color: AppTokens.gold,
                                letterSpacing: 1.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Haftanın Yıldızları',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Galibiyet 3 puan · Beraberlik 1 puan',
                              style: AppTokens.serifItalic(size: 13),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (ownRank != null) ...[
                  const SizedBox(height: AppTokens.md),
                  CinemaCard(
                    backgroundColor: AppTokens.accent.withValues(alpha: .12),
                    borderColor: AppTokens.accent.withValues(alpha: .36),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTokens.lg,
                      vertical: AppTokens.md,
                    ),
                    child: Row(
                      children: [
                        const ExcludeSemantics(
                          child: Icon(
                            Icons.person_pin_circle_rounded,
                            color: AppTokens.accent,
                          ),
                        ),
                        const SizedBox(width: AppTokens.md),
                        Expanded(
                          child: Text(
                            'Senin sıran: #$ownRank',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        Text(
                          '${players[ownIndex].points} PUAN',
                          style: AppTokens.mono(
                            size: 12,
                            weight: FontWeight.w800,
                            color: AppTokens.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: AppTokens.lg),
                if (players.isEmpty)
                  const CinemaCard(
                    padding: EdgeInsets.all(AppTokens.xxl),
                    child: Text(
                      'Bu hafta henüz puan kazanan yok. İlk maçını oyna!',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppTokens.textSecondary),
                    ),
                  ),
                if (players.isNotEmpty) ...[
                  _TopThreePodium(
                    topPlayers: players.take(3).toList(),
                    currentUid: uid!,
                  ),
                  const SizedBox(height: AppTokens.lg),
                ],
                ...List.generate(
                  players.length,
                  (index) {
                    final player = players[index];
                    final isMe = player.uid == uid;
                    final badgeColor = switch (index) {
                      0 => AppTokens.gold,
                      1 => AppTokens.silver,
                      2 => AppTokens.bronze,
                      _ => AppTokens.textSecondary,
                    };

                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppTokens.sm),
                      child: CinemaCard( onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PlayerProfileScreen(targetUid: player.uid, myUid: uid!))),
                        backgroundColor: isMe
                            ? AppTokens.accent.withValues(alpha: .10)
                            : AppTokens.surface,
                        borderColor: isMe
                            ? AppTokens.accent.withValues(alpha: .35)
                            : AppTokens.border,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTokens.lg,
                          vertical: AppTokens.md,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: badgeColor.withValues(
                                  alpha: index < 3 ? .18 : .08,
                                ),
                                borderRadius:
                                    BorderRadius.circular(AppTokens.radiusSm),
                                border: Border.all(
                                  color: badgeColor.withValues(
                                    alpha: index < 3 ? .45 : .20,
                                  ),
                                ),
                              ),
                              child: Text(
                                '${index + 1}',
                                style: AppTokens.mono(
                                  size: 13,
                                  weight: FontWeight.w800,
                                  color: badgeColor,
                                  letterSpacing: 0,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppTokens.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isMe
                                        ? '${player.username} (Sen)'
                                        : player.username,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: AppTokens.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${player.matches} maç',
                                    style: const TextStyle(
                                      color: AppTokens.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '${player.points} p',
                              style: AppTokens.mono(
                                size: 13,
                                weight: FontWeight.w800,
                                color: index < 3
                                    ? badgeColor
                                    : AppTokens.textPrimary,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _TopThreePodium extends StatelessWidget {
  const _TopThreePodium({
    required this.topPlayers,
    required this.currentUid,
  });

  final List<LeaderboardEntry> topPlayers;
  final String currentUid;

  @override
  Widget build(BuildContext context) {
    if (topPlayers.length < 3) {
      return Row(
        children: List.generate(
          topPlayers.length,
          (i) => Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                right: i == topPlayers.length - 1 ? 0 : AppTokens.sm,
              ),
              child: _PodiumTile(
                rank: i + 1,
                entry: topPlayers[i],
                isMe: topPlayers[i].uid == currentUid, myUid: currentUid,
                elevated: i == 0,
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: _PodiumTile(
            rank: 2,
            entry: topPlayers[1],
            isMe: topPlayers[1].uid == currentUid, myUid: currentUid,
          ),
        ),
        const SizedBox(width: AppTokens.sm),
        Expanded(
          child: _PodiumTile(
            rank: 1,
            entry: topPlayers[0],
            isMe: topPlayers[0].uid == currentUid, myUid: currentUid,
            elevated: true,
          ),
        ),
        const SizedBox(width: AppTokens.sm),
        Expanded(
          child: _PodiumTile(
            rank: 3,
            entry: topPlayers[2],
            isMe: topPlayers[2].uid == currentUid, myUid: currentUid,
          ),
        ),
      ],
    );
  }
}

class _PodiumTile extends StatelessWidget {
  const _PodiumTile({
    required this.rank,
    required this.entry,
    required this.isMe, required this.myUid,
    this.elevated = false,
  });

  final String myUid; final int rank;
  final LeaderboardEntry entry;
  final bool isMe;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final medalColor = switch (rank) {
      1 => AppTokens.gold,
      2 => AppTokens.silver,
      _ => AppTokens.bronze,
    };

    return CinemaCard( onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PlayerProfileScreen(targetUid: entry.uid, myUid: myUid))),
      backgroundColor:
          elevated ? AppTokens.surfaceElevated : AppTokens.surface,
      borderColor: medalColor.withValues(alpha: elevated ? .58 : .28),
      padding: EdgeInsets.symmetric(
        horizontal: AppTokens.sm,
        vertical: elevated ? AppTokens.xl : AppTokens.md,
      ),
      child: Column(
        children: [
          ExcludeSemantics(
            child: Icon(
              rank == 1
                  ? Icons.emoji_events_rounded
                  : Icons.workspace_premium_rounded,
              color: medalColor,
              size: elevated ? 32 : 24,
            ),
          ),
          const SizedBox(height: AppTokens.xs),
          Text(
            '#$rank',
            style: AppTokens.mono(
              size: 12,
              weight: FontWeight.w800,
              color: medalColor,
              letterSpacing: 0,
            ),
          ),
          const SizedBox(height: AppTokens.xs),
          Text(
            isMe ? '${entry.username} (Sen)' : entry.username,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: AppTokens.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${entry.points} p',
            style: AppTokens.mono(
              size: 12,
              weight: FontWeight.w800,
              color: medalColor,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}
