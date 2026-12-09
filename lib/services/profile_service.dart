import 'package:firebase_database/firebase_database.dart';

import '../models/match_history_entry.dart';
import '../utils/game_rules.dart';
import 'firebase_service.dart';

class ProfileService {
  ProfileService._();

  static DatabaseReference _userRef(String uid) =>
      FirebaseService.database.ref('users/$uid');

  static Future<bool> exists(String uid) async {
    final snapshot = await _userRef(uid).get();
    return snapshot.exists && snapshot.value is Map;
  }

  static Future<Map<String, dynamic>> createProfile(
    String uid,
    String username,
  ) async {
    final normalized = GameRules.validateUsername(username);
    if (normalized == null) {
      throw ArgumentError('Kullanıcı adı 2-20 karakter arasında olmalı.');
    }
    final weekId = GameRules.weekIdFor(DateTime.now().toUtc());
    final initial = <String, dynamic>{
      'username': normalized,
      'matches': 0,
      'wins': 0,
      'losses': 0,
      'draws': 0,
      'weeklyPoints': 0,
      'weeklyPointsWeekId': weekId,
    };
    await _userRef(uid).set(initial);
    return initial;
  }

  static Future<Map<String, dynamic>?> load(String uid) async {
    final snapshot = await _userRef(uid).get();
    final value = snapshot.value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return null;
  }

  static Stream<Map<String, dynamic>?> watchProfile(String uid) {
    return _userRef(uid).onValue.map((event) {
      final value = event.snapshot.value;
      if (value is Map) return Map<String, dynamic>.from(value);
      return null;
    });
  }

  static Future<String> loadUsername(String uid) async {
    final snapshot = await _userRef(uid).child('username').get();
    final value = snapshot.value;
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }
    return 'Oyuncu';
  }

  static Future<void> changeUsername(String uid, String username) async {
    final normalized = GameRules.validateUsername(username);
    if (normalized == null) {
      throw ArgumentError('Kullanıcı adı 2-20 karakter arasında olmalı.');
    }
    await _userRef(uid).child('username').set(normalized);

    final weekId = GameRules.weekIdFor(DateTime.now().toUtc());
    final entryRef =
        FirebaseService.database.ref('weeklyLeaderboard/$weekId/$uid');
    final entrySnapshot = await entryRef.get();
    if (entrySnapshot.exists && entrySnapshot.value is Map) {
      await entryRef.child('username').set(normalized);
    }
  }

  static Future<void> recordResult({
    required String uid,
    required String matchId,
    required int myScore,
    required int opponentScore,
    MatchHistoryEntry? historyEntry,
  }) async {
    if (myScore < 0 || opponentScore < 0) {
      throw ArgumentError('Skor negatif olamaz.');
    }

    final outcome = GameRules.matchOutcomeKey(myScore, opponentScore);
    final week = GameRules.weekIdFor(DateTime.now().toUtc());
    final points = GameRules.weeklyPointsForMatch(myScore, opponentScore);

    final processedRef =
        FirebaseService.database.ref('processedMatches/$matchId/$uid');
    final claimResult = await processedRef.runTransaction((current) {
      if (current != null) return Transaction.abort();
      return Transaction.success(<String, dynamic>{
        'outcome': outcome,
        'points': points,
        'week': week,
        'recordedAt': ServerValue.timestamp,
      });
    }, applyLocally: false);

    if (!claimResult.committed) return;

    var resolvedUsername = 'Oyuncu';
    await _userRef(uid).runTransaction((current) {
      final profile = current is Map
          ? Map<String, dynamic>.from(current)
          : <String, dynamic>{
              'username': 'Oyuncu',
              'matches': 0,
              'wins': 0,
              'losses': 0,
              'draws': 0,
            };
      resolvedUsername = (profile['username'] as String?) ?? 'Oyuncu';
      profile['matches'] = ((profile['matches'] as num?)?.toInt() ?? 0) + 1;
      profile[outcome] = ((profile[outcome] as num?)?.toInt() ?? 0) + 1;
      final prevWeekPoints = GameRules.effectiveWeeklyPoints(profile, week);
      profile['weeklyPoints'] = prevWeekPoints + points;
      profile['weeklyPointsWeekId'] = week;
      return Transaction.success(profile);
    }, applyLocally: false);

    if (historyEntry != null) {
      await _userRef(uid)
          .child('matchHistory/${historyEntry.matchId}')
          .set(historyEntry.toMap());
    }

    final leaderboardRef =
        FirebaseService.database.ref('weeklyLeaderboard/$week/$uid');
    await leaderboardRef.runTransaction((current) {
      final entry = current is Map
          ? Map<String, dynamic>.from(current)
          : <String, dynamic>{
              'username': resolvedUsername,
              'points': 0,
              'matches': 0,
            };
      entry['username'] = resolvedUsername;
      entry['points'] = ((entry['points'] as num?)?.toInt() ?? 0) + points;
      entry['matches'] = ((entry['matches'] as num?)?.toInt() ?? 0) + 1;
      return Transaction.success(entry);
    }, applyLocally: false);
  }

  static Stream<List<MatchHistoryEntry>> watchMatchHistory(String uid) {
    return _userRef(uid).child('matchHistory').onValue.map((event) {
      return _parseHistory(event.snapshot.value);
    });
  }

  static Future<List<MatchHistoryEntry>> loadMatchHistory(String uid) async {
    final snapshot = await _userRef(uid).child('matchHistory').get();
    return _parseHistory(snapshot.value);
  }

  static Future<HeadToHeadSummary> loadHeadToHead({
    required String myUid,
    required String opponentUid,
  }) async {
    final all = await loadMatchHistory(myUid);
    final filtered =
        all.where((entry) => entry.opponentUid == opponentUid).toList();
    var wins = 0;
    var losses = 0;
    var draws = 0;
    for (final m in filtered) {
      if (m.outcome == 'wins') {
        wins++;
      } else if (m.outcome == 'losses') {
        losses++;
      } else {
        draws++;
      }
    }
    return HeadToHeadSummary(
      wins: wins,
      losses: losses,
      draws: draws,
      matches: filtered,
    );
  }

  static List<MatchHistoryEntry> _parseHistory(dynamic raw) {
    if (raw is! Map) return const <MatchHistoryEntry>[];
    final items = <MatchHistoryEntry>[];
    for (final entry in raw.entries) {
      if (entry.value is Map) {
        items.add(
          MatchHistoryEntry.fromMap(
            entry.key.toString(),
            entry.value as Map,
          ),
        );
      }
    }
    items.sort((a, b) => b.finishedAtMs.compareTo(a.finishedAtMs));
    return items;
  }

  static Future<void> saveTmdbApiKey(String uid, String apiKey) async {
    final trimmed = apiKey.trim();
    final ref = FirebaseService.database.ref('userSettings/$uid/tmdbApiKey');
    if (trimmed.isEmpty) {
      await ref.remove();
    } else {
      await ref.set(trimmed);
    }
  }

  static Future<String?> loadTmdbApiKey(String uid) async {
    final snapshot = await FirebaseService.database
        .ref('userSettings/$uid/tmdbApiKey')
        .get();
    final val = snapshot.value;
    if (val is String && val.trim().isNotEmpty) return val.trim();
    return null;
  }
}
