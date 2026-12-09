import 'package:material_ui/material_ui.dart';

import 'framed_movie.dart';
import 'match_history_entry.dart';

class CinephileRank {
  const CinephileRank({
    required this.title,
    required this.upperTitle,
    required this.minXp,
    required this.nextXp,
    required this.icon,
    required this.color,
  });

  final String title;
  final String upperTitle;
  final int minXp;
  final int? nextXp;
  final IconData icon;
  final Color color;

  static const List<CinephileRank> tiers = <CinephileRank>[
    CinephileRank(
      title: 'İzleyici',
      upperTitle: 'İZLEYİCİ',
      minXp: 0,
      nextXp: 500,
      icon: Icons.chair_rounded,
      color: Color(0xFF94A3B8),
    ),
    CinephileRank(
      title: 'Sinefil',
      upperTitle: 'SİNEFİL',
      minXp: 500,
      nextXp: 1500,
      icon: Icons.local_movies_rounded,
      color: Color(0xFF38BDF8),
    ),
    CinephileRank(
      title: 'Eleştirmen',
      upperTitle: 'ELEŞTİRMEN',
      minXp: 1500,
      nextXp: 3500,
      icon: Icons.rate_review_rounded,
      color: Color(0xFFA78BFA),
    ),
    CinephileRank(
      title: 'Yönetmen',
      upperTitle: 'YÖNETMEN',
      minXp: 3500,
      nextXp: 7000,
      icon: Icons.movie_creation_rounded,
      color: Color(0xFFE11D48),
    ),
    CinephileRank(
      title: 'Altın Palmiye',
      upperTitle: 'ALTIN PALMİYE',
      minXp: 7000,
      nextXp: null,
      icon: Icons.emoji_events_rounded,
      color: Color(0xFFD6A84F),
    ),
  ];

  static CinephileRank forXp(int xp) {
    var current = tiers.first;
    for (final tier in tiers) {
      if (xp >= tier.minXp) {
        current = tier;
      }
    }
    return current;
  }

  double progressFor(int xp) {
    final next = nextXp;
    if (next == null) return 1.0;
    final span = (next - minXp).clamp(1, 1000000);
    return ((xp - minXp) / span).clamp(0.0, 1.0);
  }
}

class CinephileBadge {
  const CinephileBadge({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
  });

  final String id;
  final String title;
  final String description;
  final IconData icon;
  final Color color;

  static const List<CinephileBadge> all = <CinephileBadge>[
    CinephileBadge(
      id: 'first_win',
      title: 'İlk Zafer',
      description: '1v1 veya Bot düellosunda ilk galibiyetini al',
      icon: Icons.emoji_events_rounded,
      color: Color(0xFFD6A84F),
    ),
    CinephileBadge(
      id: 'first_frame',
      title: 'İlk Karede Bildi',
      description: 'Kareden Tahmin modunda 1. karede doğru bil',
      icon: Icons.photo_camera_back_rounded,
      color: Color(0xFF38BDF8),
    ),
    CinephileBadge(
      id: 'streak_5',
      title: '5’li Seri',
      description: 'Üst üste 5 soruyu doğru cevapla',
      icon: Icons.local_fire_department_rounded,
      color: Color(0xFFF97316),
    ),
    CinephileBadge(
      id: 'yesilcam_master',
      title: 'Yeşilçam Ustası',
      description: 'Türk Sineması kategorisinde 5+ doğru cevap ver',
      icon: Icons.theaters_rounded,
      color: Color(0xFF34D399),
    ),
    CinephileBadge(
      id: 'quote_memory',
      title: 'Replik Hafızası',
      description: 'Replikten Film Bil turunda en az 7 doğru yap',
      icon: Icons.format_quote_rounded,
      color: Color(0xFF2DD4BF),
    ),
    CinephileBadge(
      id: 'world_traveler',
      title: 'Dünya Gezgini',
      description: '3 farklı ülke sinemasında doğru cevap ver',
      icon: Icons.public_rounded,
      color: Color(0xFF60A5FA),
    ),
    CinephileBadge(
      id: 'bot_slayer',
      title: 'Bot Avcısı',
      description: 'Akıllı Sinefil Botu’nu canlı düelloda yen',
      icon: Icons.smart_toy_rounded,
      color: Color(0xFFE11D48),
    ),
    CinephileBadge(
      id: 'mistake_fixer',
      title: 'Hata Avcısı',
      description: 'Hata Defteri’nden 5 soruyu doğru telafi et',
      icon: Icons.auto_fix_high_rounded,
      color: Color(0xFFA78BFA),
    ),
    CinephileBadge(
      id: 'watchlist_curator',
      title: 'Sinefil Arşivi',
      description: 'İzleme listene en az 3 film kaydet',
      icon: Icons.bookmark_added_rounded,
      color: Color(0xFFFBBF24),
    ),
  ];
}

class WatchlistMovie {
  const WatchlistMovie({
    required this.id,
    required this.title,
    required this.year,
    required this.director,
    required this.genre,
    required this.country,
    required this.overview,
    required this.voteAverage,
    required this.addedAtMs,
    this.posterUrl,
  });

  final String id;
  final String title;
  final int year;
  final String director;
  final String genre;
  final String country;
  final String overview;
  final double voteAverage;
  final int addedAtMs;
  final String? posterUrl;

  factory WatchlistMovie.fromFramed(FramedMovie movie) => WatchlistMovie(
        id: movie.id,
        title: movie.title,
        year: movie.year,
        director: movie.director,
        genre: movie.genre,
        country: movie.country,
        overview: movie.overview,
        voteAverage: movie.voteAverage,
        posterUrl: movie.posterUrl ??
            (movie.frameUrls.isNotEmpty ? movie.frameUrls.first : null),
        addedAtMs: DateTime.now().millisecondsSinceEpoch,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'title': title,
        'year': year,
        'director': director,
        'genre': genre,
        'country': country,
        'overview': overview,
        'voteAverage': voteAverage,
        'posterUrl': posterUrl,
        'addedAtMs': addedAtMs,
      };

  factory WatchlistMovie.fromJson(Map<String, dynamic> json) => WatchlistMovie(
        id: json['id']?.toString() ?? '',
        title: json['title']?.toString() ?? '',
        year: (json['year'] as num?)?.toInt() ?? 0,
        director: json['director']?.toString() ?? '',
        genre: json['genre']?.toString() ?? '',
        country: json['country']?.toString() ?? '',
        overview: json['overview']?.toString() ?? '',
        voteAverage: (json['voteAverage'] as num?)?.toDouble() ?? 0.0,
        posterUrl: json['posterUrl']?.toString(),
        addedAtMs: (json['addedAtMs'] as num?)?.toInt() ?? 0,
      );
}

class ModeRunRecord {
  const ModeRunRecord({
    required this.mode,
    required this.label,
    required this.score,
    required this.correct,
    required this.total,
    required this.playedAtMs,
  });

  final String mode; // 'solo' | 'framed' | 'quotes' | 'bot'
  final String label;
  final int score;
  final int correct;
  final int total;
  final int playedAtMs;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'mode': mode,
        'label': label,
        'score': score,
        'correct': correct,
        'total': total,
        'playedAtMs': playedAtMs,
      };

  factory ModeRunRecord.fromJson(Map<String, dynamic> json) => ModeRunRecord(
        mode: json['mode']?.toString() ?? 'solo',
        label: json['label']?.toString() ?? '',
        score: (json['score'] as num?)?.toInt() ?? 0,
        correct: (json['correct'] as num?)?.toInt() ?? 0,
        total: (json['total'] as num?)?.toInt() ?? 0,
        playedAtMs: (json['playedAtMs'] as num?)?.toInt() ?? 0,
      );
}

class LocalStatsSnapshot {
  const LocalStatsSnapshot({
    this.xp = 0,
    this.bestSoloScore = 0,
    this.bestFramedScore = 0,
    this.bestQuoteScore = 0,
    this.bestBotScore = 0,
    this.soloGames = 0,
    this.framedGames = 0,
    this.quoteGames = 0,
    this.botGames = 0,
    this.botWins = 0,
    this.fixedMistakesCount = 0,
    this.wrongQuestionIds = const <String>[],
    this.categoryCorrect = const <String, int>{},
    this.categoryTotal = const <String, int>{},
    this.unlockedBadges = const <String>{},
    this.watchlist = const <WatchlistMovie>[],
    this.recentRuns = const <ModeRunRecord>[],
    this.localMatches = const <MatchHistoryEntry>[],
    this.hapticsEnabled = true,
    this.soundEnabled = true,
  });

  final int xp;
  final int bestSoloScore;
  final int bestFramedScore;
  final int bestQuoteScore;
  final int bestBotScore;
  final int soloGames;
  final int framedGames;
  final int quoteGames;
  final int botGames;
  final int botWins;
  final int fixedMistakesCount;
  final List<String> wrongQuestionIds;
  final Map<String, int> categoryCorrect;
  final Map<String, int> categoryTotal;
  final Set<String> unlockedBadges;
  final List<WatchlistMovie> watchlist;
  final List<ModeRunRecord> recentRuns;
  final List<MatchHistoryEntry> localMatches;
  final bool hapticsEnabled;
  final bool soundEnabled;

  CinephileRank get rank => CinephileRank.forXp(xp);

  bool isInWatchlist(String movieId) =>
      watchlist.any((item) => item.id == movieId);

  LocalStatsSnapshot copyWith({
    int? xp,
    int? bestSoloScore,
    int? bestFramedScore,
    int? bestQuoteScore,
    int? bestBotScore,
    int? soloGames,
    int? framedGames,
    int? quoteGames,
    int? botGames,
    int? botWins,
    int? fixedMistakesCount,
    List<String>? wrongQuestionIds,
    Map<String, int>? categoryCorrect,
    Map<String, int>? categoryTotal,
    Set<String>? unlockedBadges,
    List<WatchlistMovie>? watchlist,
    List<ModeRunRecord>? recentRuns,
    List<MatchHistoryEntry>? localMatches,
    bool? hapticsEnabled,
    bool? soundEnabled,
  }) {
    return LocalStatsSnapshot(
      xp: xp ?? this.xp,
      bestSoloScore: bestSoloScore ?? this.bestSoloScore,
      bestFramedScore: bestFramedScore ?? this.bestFramedScore,
      bestQuoteScore: bestQuoteScore ?? this.bestQuoteScore,
      bestBotScore: bestBotScore ?? this.bestBotScore,
      soloGames: soloGames ?? this.soloGames,
      framedGames: framedGames ?? this.framedGames,
      quoteGames: quoteGames ?? this.quoteGames,
      botGames: botGames ?? this.botGames,
      botWins: botWins ?? this.botWins,
      fixedMistakesCount: fixedMistakesCount ?? this.fixedMistakesCount,
      wrongQuestionIds: wrongQuestionIds ?? this.wrongQuestionIds,
      categoryCorrect: categoryCorrect ?? this.categoryCorrect,
      categoryTotal: categoryTotal ?? this.categoryTotal,
      unlockedBadges: unlockedBadges ?? this.unlockedBadges,
      watchlist: watchlist ?? this.watchlist,
      recentRuns: recentRuns ?? this.recentRuns,
      localMatches: localMatches ?? this.localMatches,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      soundEnabled: soundEnabled ?? this.soundEnabled,
    );
  }
}
