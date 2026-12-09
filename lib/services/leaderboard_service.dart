import '../utils/game_rules.dart';
import 'firebase_service.dart';

class LeaderboardEntry {
  const LeaderboardEntry({
    required this.uid,
    required this.username,
    required this.points,
    required this.matches,
  });

  final String uid;
  final String username;
  final int points;
  final int matches;
}

class LeaderboardService {
  LeaderboardService._();

  static String get currentWeekId =>
      GameRules.weekIdFor(DateTime.now().toUtc());

  static Stream<List<LeaderboardEntry>> watchCurrentWeek() {
    final week = currentWeekId;
    return FirebaseService.database
        .ref('weeklyLeaderboard/$week')
        .onValue
        .map((event) {
      final value = event.snapshot.value;
      final rows = <LeaderboardEntry>[];
      if (value is Map) {
        for (final item in value.entries) {
          if (item.value is Map) {
            final map = Map<String, dynamic>.from(item.value as Map);
            rows.add(
              LeaderboardEntry(
                uid: item.key.toString(),
                username: (map['username'] as String?) ?? 'Oyuncu',
                points: (map['points'] as num?)?.toInt() ?? 0,
                matches: (map['matches'] as num?)?.toInt() ?? 0,
              ),
            );
          }
        }
      }
      rows.sort((a, b) {
        final byPoints = b.points.compareTo(a.points);
        if (byPoints != 0) return byPoints;
        return a.matches.compareTo(b.matches);
      });
      return rows;
    });
  }
}
