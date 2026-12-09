import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:frame_by_frame/models/framed_movie.dart';
import 'package:frame_by_frame/models/local_stats.dart';
import 'package:frame_by_frame/models/quiz_question.dart';
import 'package:frame_by_frame/services/local_stats_service.dart';
import 'package:frame_by_frame/services/question_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await LocalStatsService.resetForTesting();
  });

  test('CinephileRank progresses across all 5 tiers', () {
    expect(CinephileRank.forXp(0).title, 'İzleyici');
    expect(CinephileRank.forXp(500).title, 'Sinefil');
    expect(CinephileRank.forXp(1500).title, 'Eleştirmen');
    expect(CinephileRank.forXp(3500).title, 'Yönetmen');
    expect(CinephileRank.forXp(7000).title, 'Altın Palmiye');
  });

  test('LocalStatsService saves mode scores, mistakes, badges, and watchlist',
      () async {
    await LocalStatsService.recordSoloRun(
      categoryTitle: 'Genel Sinema',
      score: 1450,
      correct: 8,
      total: 10,
      bestStreak: 5,
    );
    expect(LocalStatsService.current.bestSoloScore, 1450);
    expect(LocalStatsService.current.soloGames, 1);
    expect(LocalStatsService.current.unlockedBadges.contains('streak_5'), isTrue);

    await LocalStatsService.recordFramedRun(
      score: 2100,
      solved: 5,
      total: 5,
      solvedOnFirstFrame: true,
    );
    expect(LocalStatsService.current.bestFramedScore, 2100);
    expect(
      LocalStatsService.current.unlockedBadges.contains('first_frame'),
      isTrue,
    );

    await LocalStatsService.recordQuoteRun(
      regionTitle: 'Karışık',
      score: 1800,
      correct: 8,
      total: 10,
      bestStreak: 4,
    );
    expect(LocalStatsService.current.bestQuoteScore, 1800);
    expect(
      LocalStatsService.current.unlockedBadges.contains('quote_memory'),
      isTrue,
    );

    // Wrong question tracking & resolution
    await LocalStatsService.recordQuestionAttempt(
      questionId: 'q_test_1',
      categoryId: 'turkish',
      correct: false,
    );
    expect(LocalStatsService.current.wrongQuestionIds, contains('q_test_1'));

    await LocalStatsService.markMistakeResolved('q_test_1');
    expect(
      LocalStatsService.current.wrongQuestionIds,
      isNot(contains('q_test_1')),
    );
    expect(LocalStatsService.current.fixedMistakesCount, 1);

    // Watchlist add/remove + badge at 3
    for (var i = 1; i <= 3; i++) {
      await LocalStatsService.toggleWatchlist(
        FramedMovie(
          id: 'fm_test_$i',
          title: 'Film $i',
          year: 2000 + i,
          director: 'Yönetmen $i',
          country: 'TR',
          genre: 'Dram',
          tagline: '',
          overview: 'Özet',
          voteAverage: 8.2,
          frameUrls: const [],
          options: const ['Film 1', 'Film 2', 'Film 3', 'Film 4'],
          source: 'curated',
        ),
      );
    }
    expect(LocalStatsService.current.watchlist, hasLength(3));
    expect(
      LocalStatsService.current.unlockedBadges.contains('watchlist_curator'),
      isTrue,
    );
    await LocalStatsService.removeFromWatchlist('fm_test_1');
    expect(LocalStatsService.current.watchlist, hasLength(2));
  });

  test('selectMatchQuestions filters by difficulty cleanly', () {
    final decoded =
        jsonDecode(File('lib/data/questions.json').readAsStringSync())
            as List<dynamic>;
    final all = decoded
        .map((e) => QuizQuestion.fromJson(e as Map<String, dynamic>))
        .toList();

    final easy = QuestionService.selectMatchQuestions(
      all,
      'mixed',
      count: 10,
      difficulty: 'kolay',
    );
    expect(easy, hasLength(10));
    expect(easy.every((q) => q.difficulty == 'kolay'), isTrue);

    final hard = QuestionService.selectMatchQuestions(
      all,
      'mixed',
      count: 10,
      difficulty: 'zor',
    );
    expect(hard, hasLength(10));
    expect(hard.every((q) => q.difficulty == 'zor'), isTrue);
  });
}
