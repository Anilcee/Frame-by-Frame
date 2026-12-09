import 'package:flutter_test/flutter_test.dart';
import 'package:frame_by_frame/models/room_settings.dart';
import 'package:frame_by_frame/utils/game_rules.dart';

void main() {
  test('computeScores idempotently computes scores from recorded answers', () {
    final answers = <String, dynamic>{
      '0': {
        'host': {'answerIndex': 1, 'correct': true},
        'guest': {'answerIndex': 0, 'correct': false},
      },
      '1': {
        'host': {'answerIndex': 2, 'correct': true},
        'guest': {'answerIndex': 2, 'correct': true},
      },
      '2': {
        'host': {'answerIndex': 0, 'correct': false},
      },
    };

    expect(
      GameRules.computeScores(
        hostUid: 'host',
        opponentUid: 'guest',
        answers: answers,
        throughQuestionIndex: 0,
      ),
      {'host': 100, 'guest': 0},
    );

    expect(
      GameRules.computeScores(
        hostUid: 'host',
        opponentUid: 'guest',
        answers: answers,
        throughQuestionIndex: 1,
      ),
      {'host': 200, 'guest': 100},
    );

    // Calling again for same question index never double-counts.
    expect(
      GameRules.computeScores(
        hostUid: 'host',
        opponentUid: 'guest',
        answers: answers,
        throughQuestionIndex: 1,
      ),
      {'host': 200, 'guest': 100},
    );
  });

  test('answersForQuestion and computeScores handle RTDB List coercion and int keys', () {
    // Firebase RTDB deserializes sequential numeric keys 0, 1, 2 as a List (with null gaps).
    final listAnswers = <dynamic>[
      {
        'host': {'answerIndex': 1, 'correct': true},
        'guest': {'answerIndex': 0, 'correct': false},
      },
      null,
      {
        'host': {'answerIndex': 2, 'correct': true},
        'guest': {'answerIndex': 2, 'correct': true},
      },
    ];

    expect(
      GameRules.answersForQuestion(listAnswers, 0).keys,
      containsAll(['host', 'guest']),
    );
    expect(GameRules.answersForQuestion(listAnswers, 1), isEmpty);
    expect(
      GameRules.computeScores(
        hostUid: 'host',
        opponentUid: 'guest',
        answers: listAnswers,
        throughQuestionIndex: 2,
      ),
      {'host': 200, 'guest': 100},
    );

    final intMapAnswers = <dynamic, dynamic>{
      0: {
        'host': {'answerIndex': 0, 'correct': false},
        'guest': {'answerIndex': 1, 'correct': true},
      },
    };
    expect(
      GameRules.computeScores(
        hostUid: 'host',
        opponentUid: 'guest',
        answers: intMapAnswers,
        throughQuestionIndex: 0,
      ),
      {'host': 0, 'guest': 100},
    );
  });

  test('weeklyPointsForMatch and matchOutcomeKey follow 3/1/0 rule', () {
    expect(GameRules.weeklyPointsForMatch(700, 500), 3);
    expect(GameRules.matchOutcomeKey(700, 500), 'wins');

    expect(GameRules.weeklyPointsForMatch(400, 400), 1);
    expect(GameRules.matchOutcomeKey(400, 400), 'draws');

    expect(GameRules.weeklyPointsForMatch(200, 600), 0);
    expect(GameRules.matchOutcomeKey(200, 600), 'losses');
  });

  test('weekIdFor rolls over cleanly on Monday UTC', () {
    final sunday = DateTime.utc(2026, 11, 29, 23, 59);
    final monday = DateTime.utc(2026, 11, 30, 0, 1);
    final wednesday = DateTime.utc(2026, 12, 2, 14, 0);

    expect(GameRules.weekIdFor(sunday), '20261123');
    expect(GameRules.weekIdFor(monday), '20261130');
    expect(GameRules.weekIdFor(wednesday), '20261130');
  });

  test('effectiveWeeklyPoints resets when weekId changes', () {
    final profile = <String, dynamic>{
      'weeklyPoints': 12,
      'weeklyPointsWeekId': '20261123',
    };
    expect(GameRules.effectiveWeeklyPoints(profile, '20261123'), 12);
    expect(GameRules.effectiveWeeklyPoints(profile, '20261130'), 0);
  });

  test('calculateRemainingSeconds clamps between 0 and durationSeconds', () {
    expect(
      GameRules.calculateRemainingSeconds(
        startedAtMs: 10000,
        serverNowMs: 10000,
      ),
      15,
    );
    expect(
      GameRules.calculateRemainingSeconds(
        startedAtMs: 10000,
        serverNowMs: 15500,
      ),
      10,
    );
    expect(
      GameRules.calculateRemainingSeconds(
        startedAtMs: 10000,
        serverNowMs: 30000,
      ),
      0,
    );
  });

  test('validateUsername and validateRoomCode enforce boundaries', () {
    expect(GameRules.validateUsername(' A '), isNull);
    expect(GameRules.validateUsername('  Sinefil  '), 'Sinefil');
    expect(GameRules.validateUsername('a' * 21), isNull);

    expect(GameRules.validateRoomCode('abc12'), isNull);
    expect(GameRules.validateRoomCode(' k7m9p2 '), 'K7M9P2');
    expect(GameRules.validateRoomCode('k7m-p2'), isNull);
  });

  test('RoomSettings parses map and falls back to defaults', () {
    final s = RoomSettings.fromMap({
      'questionCount': 15,
      'questionDurationSeconds': 20,
      'speedBonus': false,
    });
    expect(s.questionCount, 15);
    expect(s.questionDurationSeconds, 20);
    expect(s.speedBonus, false);
    final d = RoomSettings.fromMap(null);
    expect(d.questionCount, 10);
    expect(d.questionDurationSeconds, 15);
  });

  test('combo and speed bonus scoring', () {
    expect(GameRules.comboBonusForStreak(1), 0);
    expect(GameRules.comboBonusForStreak(2), 25);
    expect(GameRules.comboBonusForStreak(3), 50);
    expect(GameRules.comboBonusForStreak(5), 75);
    expect(
      GameRules.scoreForAnswer(
        correct: false,
        remainingSeconds: 10,
        newStreak: 0,
        speedBonusEnabled: true,
      ),
      0,
    );
    expect(
      GameRules.scoreForAnswer(
        correct: true,
        remainingSeconds: 10,
        newStreak: 1,
        speedBonusEnabled: false,
      ),
      GameRules.pointsPerCorrect,
    );
    expect(
      GameRules.scoreForAnswer(
        correct: true,
        remainingSeconds: 10,
        newStreak: 2,
        speedBonusEnabled: true,
      ),
      GameRules.pointsPerCorrect + 10 * GameRules.speedBonusPerSecond + 25,
    );
  });

  test('50/50 joker removes two wrong options and keeps the correct one', () {
    for (var seed = 0; seed < 20; seed++) {
      final removed = GameRules.eliminateTwoWrongOptions(
        optionCount: 4,
        correctIndex: 2,
        seed: seed,
      );
      expect(removed.length, 2);
      expect(removed.contains(2), isFalse);
    }
  });
}