import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/category.dart';
import '../models/framed_movie.dart';
import '../models/local_stats.dart';
import '../models/match_history_entry.dart';

class LocalStatsService {
  static const String _storageKey = 'frame_by_frame_local_stats_v1';

  static final ValueNotifier<LocalStatsSnapshot> notifier =
      ValueNotifier<LocalStatsSnapshot>(const LocalStatsSnapshot());

  static bool _loaded = false;

  static LocalStatsSnapshot get current => notifier.value;

  static Future<void> ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        notifier.value = _decode(map);
      }
    } catch (_) {
      // Keep default empty stats on first launch or test environments.
    }
  }

  static Future<void> _save(LocalStatsSnapshot next) async {
    final evaluated = _evaluateBadges(next);
    notifier.value = evaluated;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, jsonEncode(_encode(evaluated)));
    } catch (_) {
      // Ignore storage errors in ephemeral environments.
    }
  }

  static LocalStatsSnapshot _evaluateBadges(LocalStatsSnapshot s) {
    final badges = Set<String>.from(s.unlockedBadges);
    if (s.botWins >= 1) {
      badges.add('first_win');
      badges.add('bot_slayer');
    }
    if ((s.categoryCorrect['turkish'] ?? 0) >= 5) {
      badges.add('yesilcam_master');
    }
    var countriesWithCorrect = 0;
    for (final countryId in CinemaCategory.countryIds) {
      if ((s.categoryCorrect[countryId] ?? 0) >= 1) {
        countriesWithCorrect++;
      }
    }
    if (countriesWithCorrect >= 3) {
      badges.add('world_traveler');
    }
    if (s.fixedMistakesCount >= 5) {
      badges.add('mistake_fixer');
    }
    if (s.watchlist.length >= 3) {
      badges.add('watchlist_curator');
    }
    return s.copyWith(unlockedBadges: badges);
  }

  static Future<void> recordQuestionAttempt({
    required String questionId,
    required String categoryId,
    required bool correct,
    int currentStreak = 0,
  }) async {
    await ensureLoaded();
    final cur = current;
    final catTotal = Map<String, int>.from(cur.categoryTotal);
    final catCorrect = Map<String, int>.from(cur.categoryCorrect);
    catTotal[categoryId] = (catTotal[categoryId] ?? 0) + 1;
    if (correct) {
      catCorrect[categoryId] = (catCorrect[categoryId] ?? 0) + 1;
    }

    final wrongs = List<String>.from(cur.wrongQuestionIds);
    if (!correct) {
      if (!wrongs.contains(questionId)) {
        wrongs.insert(0, questionId);
        if (wrongs.length > 60) wrongs.removeLast();
      }
    }

    final badges = Set<String>.from(cur.unlockedBadges);
    if (currentStreak >= 5) {
      badges.add('streak_5');
    }

    await _save(
      cur.copyWith(
        categoryTotal: catTotal,
        categoryCorrect: catCorrect,
        wrongQuestionIds: wrongs,
        unlockedBadges: badges,
      ),
    );
  }

  static Future<void> markMistakeResolved(String questionId) async {
    await ensureLoaded();
    final cur = current;
    final wrongs = List<String>.from(cur.wrongQuestionIds)..remove(questionId);
    await _save(
      cur.copyWith(
        wrongQuestionIds: wrongs,
        fixedMistakesCount: cur.fixedMistakesCount + 1,
        xp: cur.xp + 25,
      ),
    );
  }

  static Future<void> clearWrongQuestions() async {
    await ensureLoaded();
    await _save(current.copyWith(wrongQuestionIds: const <String>[]));
  }

  static Future<void> recordSoloRun({
    required String categoryTitle,
    required int score,
    required int correct,
    required int total,
    required int bestStreak,
  }) async {
    await ensureLoaded();
    final cur = current;
    final badges = Set<String>.from(cur.unlockedBadges);
    if (bestStreak >= 5) badges.add('streak_5');
    final xpGain = (score ~/ 10).clamp(20, 350);
    final runs = _prependRun(
      cur.recentRuns,
      ModeRunRecord(
        mode: 'solo',
        label: 'Solo · $categoryTitle',
        score: score,
        correct: correct,
        total: total,
        playedAtMs: DateTime.now().millisecondsSinceEpoch,
      ),
    );
    await _save(
      cur.copyWith(
        xp: cur.xp + xpGain,
        soloGames: cur.soloGames + 1,
        bestSoloScore: score > cur.bestSoloScore ? score : cur.bestSoloScore,
        unlockedBadges: badges,
        recentRuns: runs,
      ),
    );
  }

  static Future<void> recordFramedRun({
    required int score,
    required int solved,
    required int total,
    required bool solvedOnFirstFrame,
  }) async {
    await ensureLoaded();
    final cur = current;
    final badges = Set<String>.from(cur.unlockedBadges);
    if (solvedOnFirstFrame) badges.add('first_frame');
    final xpGain = (score ~/ 8).clamp(25, 400);
    final runs = _prependRun(
      cur.recentRuns,
      ModeRunRecord(
        mode: 'framed',
        label: 'Kareden Tahmin (Framed)',
        score: score,
        correct: solved,
        total: total,
        playedAtMs: DateTime.now().millisecondsSinceEpoch,
      ),
    );
    await _save(
      cur.copyWith(
        xp: cur.xp + xpGain,
        framedGames: cur.framedGames + 1,
        bestFramedScore:
            score > cur.bestFramedScore ? score : cur.bestFramedScore,
        unlockedBadges: badges,
        recentRuns: runs,
      ),
    );
  }

  static Future<void> recordQuoteRun({
    required String regionTitle,
    required int score,
    required int correct,
    required int total,
    required int bestStreak,
  }) async {
    await ensureLoaded();
    final cur = current;
    final badges = Set<String>.from(cur.unlockedBadges);
    if (bestStreak >= 5) badges.add('streak_5');
    if (correct >= 7) badges.add('quote_memory');
    final xpGain = (score ~/ 10).clamp(25, 400);
    final runs = _prependRun(
      cur.recentRuns,
      ModeRunRecord(
        mode: 'quotes',
        label: 'Replik · $regionTitle',
        score: score,
        correct: correct,
        total: total,
        playedAtMs: DateTime.now().millisecondsSinceEpoch,
      ),
    );
    await _save(
      cur.copyWith(
        xp: cur.xp + xpGain,
        quoteGames: cur.quoteGames + 1,
        bestQuoteScore: score > cur.bestQuoteScore ? score : cur.bestQuoteScore,
        unlockedBadges: badges,
        recentRuns: runs,
      ),
    );
  }

  static Future<void> recordLiveMatchResult({
    required bool won,
    required int myScore,
    required int bestStreak,
  }) async {
    await ensureLoaded();
    final cur = current;
    final badges = Set<String>.from(cur.unlockedBadges);
    if (won) badges.add('first_win');
    if (bestStreak >= 5) badges.add('streak_5');
    final xpGain = (myScore ~/ 8).clamp(30, 450) + (won ? 80 : 20);
    await _save(
      cur.copyWith(
        xp: cur.xp + xpGain,
        unlockedBadges: badges,
      ),
    );
  }

  static Future<void> recordBotMatch({
    required MatchHistoryEntry entry,
    required int correct,
    required int total,
    required int bestStreak,
  }) async {
    await ensureLoaded();
    final cur = current;
    final won = entry.outcome == 'wins';
    final badges = Set<String>.from(cur.unlockedBadges);
    if (won) {
      badges.add('first_win');
      badges.add('bot_slayer');
    }
    if (bestStreak >= 5) badges.add('streak_5');
    final xpGain = (entry.myScore ~/ 8).clamp(30, 420) + (won ? 75 : 20);
    final runs = _prependRun(
      cur.recentRuns,
      ModeRunRecord(
        mode: 'bot',
        label: '1v1 Bot · ${CinemaCategory.byId(entry.categoryId).title}',
        score: entry.myScore,
        correct: correct,
        total: total,
        playedAtMs: entry.finishedAtMs,
      ),
    );
    final matches = <MatchHistoryEntry>[
      entry,
      ...cur.localMatches.where((m) => m.matchId != entry.matchId),
    ].take(20).toList(growable: false);

    await _save(
      cur.copyWith(
        xp: cur.xp + xpGain,
        botGames: cur.botGames + 1,
        botWins: cur.botWins + (won ? 1 : 0),
        bestBotScore:
            entry.myScore > cur.bestBotScore ? entry.myScore : cur.bestBotScore,
        unlockedBadges: badges,
        recentRuns: runs,
        localMatches: matches,
      ),
    );
  }

  static Future<bool> toggleWatchlist(FramedMovie movie) async {
    await ensureLoaded();
    final cur = current;
    final exists = cur.isInWatchlist(movie.id);
    final nextList = List<WatchlistMovie>.from(cur.watchlist);
    if (exists) {
      nextList.removeWhere((item) => item.id == movie.id);
    } else {
      nextList.insert(0, WatchlistMovie.fromFramed(movie));
    }
    await _save(cur.copyWith(watchlist: nextList));
    return !exists;
  }

  static Future<void> removeFromWatchlist(String movieId) async {
    await ensureLoaded();
    final cur = current;
    final nextList =
        cur.watchlist.where((item) => item.id != movieId).toList(growable: false);
    await _save(cur.copyWith(watchlist: nextList));
  }

  static Future<void> setFeedbackPrefs({
    bool? hapticsEnabled,
    bool? soundEnabled,
  }) async {
    await ensureLoaded();
    await _save(
      current.copyWith(
        hapticsEnabled: hapticsEnabled ?? current.hapticsEnabled,
        soundEnabled: soundEnabled ?? current.soundEnabled,
      ),
    );
  }

  static Future<void> resetForTesting() async {
    _loaded = true;
    notifier.value = const LocalStatsSnapshot();
  }

  static List<ModeRunRecord> _prependRun(
    List<ModeRunRecord> existing,
    ModeRunRecord next,
  ) {
    return <ModeRunRecord>[next, ...existing].take(25).toList(growable: false);
  }

  static Map<String, dynamic> _encode(LocalStatsSnapshot s) => <String, dynamic>{
        'xp': s.xp,
        'bestSoloScore': s.bestSoloScore,
        'bestFramedScore': s.bestFramedScore,
        'bestQuoteScore': s.bestQuoteScore,
        'bestBotScore': s.bestBotScore,
        'soloGames': s.soloGames,
        'framedGames': s.framedGames,
        'quoteGames': s.quoteGames,
        'botGames': s.botGames,
        'botWins': s.botWins,
        'fixedMistakesCount': s.fixedMistakesCount,
        'wrongQuestionIds': s.wrongQuestionIds,
        'categoryCorrect': s.categoryCorrect,
        'categoryTotal': s.categoryTotal,
        'unlockedBadges': s.unlockedBadges.toList(),
        'watchlist': s.watchlist.map((w) => w.toJson()).toList(),
        'recentRuns': s.recentRuns.map((r) => r.toJson()).toList(),
        'localMatches': s.localMatches
            .map((m) => <String, dynamic>{'matchId': m.matchId, ...m.toMap()})
            .toList(),
        'hapticsEnabled': s.hapticsEnabled,
        'soundEnabled': s.soundEnabled,
      };

  static LocalStatsSnapshot _decode(Map<String, dynamic> map) {
    Map<String, int> parseIntMap(dynamic raw) {
      if (raw is! Map) return const <String, int>{};
      return <String, int>{
        for (final entry in raw.entries)
          entry.key.toString(): (entry.value as num?)?.toInt() ?? 0,
      };
    }

    final rawWatchlist = map['watchlist'] as List? ?? const [];
    final rawRuns = map['recentRuns'] as List? ?? const [];
    final rawMatches = map['localMatches'] as List? ?? const [];

    return LocalStatsSnapshot(
      xp: (map['xp'] as num?)?.toInt() ?? 0,
      bestSoloScore: (map['bestSoloScore'] as num?)?.toInt() ?? 0,
      bestFramedScore: (map['bestFramedScore'] as num?)?.toInt() ?? 0,
      bestQuoteScore: (map['bestQuoteScore'] as num?)?.toInt() ?? 0,
      bestBotScore: (map['bestBotScore'] as num?)?.toInt() ?? 0,
      soloGames: (map['soloGames'] as num?)?.toInt() ?? 0,
      framedGames: (map['framedGames'] as num?)?.toInt() ?? 0,
      quoteGames: (map['quoteGames'] as num?)?.toInt() ?? 0,
      botGames: (map['botGames'] as num?)?.toInt() ?? 0,
      botWins: (map['botWins'] as num?)?.toInt() ?? 0,
      fixedMistakesCount: (map['fixedMistakesCount'] as num?)?.toInt() ?? 0,
      wrongQuestionIds: (map['wrongQuestionIds'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const <String>[],
      categoryCorrect: parseIntMap(map['categoryCorrect']),
      categoryTotal: parseIntMap(map['categoryTotal']),
      unlockedBadges: (map['unlockedBadges'] as List?)
              ?.map((e) => e.toString())
              .toSet() ??
          const <String>{},
      watchlist: rawWatchlist
          .whereType<Map>()
          .map((e) => WatchlistMovie.fromJson(Map<String, dynamic>.from(e)))
          .toList(growable: false),
      recentRuns: rawRuns
          .whereType<Map>()
          .map((e) => ModeRunRecord.fromJson(Map<String, dynamic>.from(e)))
          .toList(growable: false),
      localMatches: rawMatches
          .whereType<Map>()
          .map(
            (e) => MatchHistoryEntry.fromMap(
              e['matchId']?.toString() ?? 'bot',
              e,
            ),
          )
          .toList(growable: false),
      hapticsEnabled: map['hapticsEnabled'] != false,
      soundEnabled: map['soundEnabled'] != false,
    );
  }
}
