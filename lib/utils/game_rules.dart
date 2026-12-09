class GameRules {
  GameRules._();

  static const int questionCount = 10;
  static const int questionDurationSeconds = 15;
  static const int revealDurationSeconds = 3;
  static const int disconnectGraceSeconds = 10;
  static const int pointsPerCorrect = 100;
  static const int speedBonusPerSecond = 10;

  static String weekIdFor(DateTime utcDate) {
    final normalized = DateTime.utc(utcDate.year, utcDate.month, utcDate.day);
    final mondayOffset = normalized.weekday - DateTime.monday;
    final monday = normalized.subtract(Duration(days: mondayOffset));
    final month = monday.month.toString().padLeft(2, '0');
    final day = monday.day.toString().padLeft(2, '0');
    return '${monday.year}$month$day';
  }

  static int weeklyPointsForMatch(int myScore, int opponentScore) {
    if (myScore > opponentScore) return 3;
    if (myScore == opponentScore) return 1;
    return 0;
  }

  static String matchOutcomeKey(int myScore, int opponentScore) {
    if (myScore > opponentScore) return 'wins';
    if (myScore == opponentScore) return 'draws';
    return 'losses';
  }

  static int effectiveWeeklyPoints(
    Map<String, dynamic> profile,
    String currentWeekId,
  ) {
    if (profile['weeklyPointsWeekId'] == currentWeekId) {
      return (profile['weeklyPoints'] as num?)?.toInt() ?? 0;
    }
    return 0;
  }

  static int calculateRemainingSeconds({
    required int startedAtMs,
    required int serverNowMs,
    int durationSeconds = questionDurationSeconds,
  }) {
    final elapsedSeconds = (serverNowMs - startedAtMs) ~/ 1000;
    return (durationSeconds - elapsedSeconds).clamp(0, durationSeconds);
  }

  static int comboBonusForStreak(int streak) {
    if (streak >= 5) return 75;
    if (streak >= 3) return 50;
    if (streak >= 2) return 25;
    return 0;
  }

  static int scoreForAnswer({
    required bool correct,
    required int remainingSeconds,
    required int newStreak,
    required bool speedBonusEnabled,
  }) {
    if (!correct) return 0;
    final speed =
        speedBonusEnabled ? remainingSeconds.clamp(0, 30) * speedBonusPerSecond : 0;
    final combo = speedBonusEnabled ? comboBonusForStreak(newStreak) : 0;
    return pointsPerCorrect + speed + combo;
  }

  /// Extracts the answer map for [questionIndex] whether Firebase RTDB
  /// deserialized `answers` as a `List` (numeric keys 0, 1, ...) or a `Map`.
  static Map<dynamic, dynamic> answersForQuestion(
    dynamic rawAnswersRoot,
    int questionIndex,
  ) {
    if (questionIndex < 0 || rawAnswersRoot == null) {
      return const <dynamic, dynamic>{};
    }
    if (rawAnswersRoot is List) {
      if (questionIndex >= rawAnswersRoot.length) {
        return const <dynamic, dynamic>{};
      }
      final entry = rawAnswersRoot[questionIndex];
      return entry is Map ? entry : const <dynamic, dynamic>{};
    }
    if (rawAnswersRoot is Map) {
      final entry =
          rawAnswersRoot['$questionIndex'] ?? rawAnswersRoot[questionIndex];
      return entry is Map ? entry : const <dynamic, dynamic>{};
    }
    return const <dynamic, dynamic>{};
  }

  static Map<String, int> computeScores({
    required String hostUid,
    required String opponentUid,
    required dynamic answers,
    required int throughQuestionIndex,
    bool speedBonusEnabled = false,
  }) {
    var hostScore = 0;
    var opponentScore = 0;
    var hostStreak = 0;
    var opponentStreak = 0;

    for (var q = 0; q <= throughQuestionIndex; q++) {
      final rawAnswers = answersForQuestion(answers, q);

      final hostResponse = rawAnswers[hostUid];
      if (hostResponse is Map && hostResponse['correct'] == true) {
        hostStreak++;
        final remaining =
            (hostResponse['remainingSeconds'] as num?)?.toInt() ?? 0;
        hostScore += scoreForAnswer(
          correct: true,
          remainingSeconds: remaining,
          newStreak: hostStreak,
          speedBonusEnabled: speedBonusEnabled,
        );
      } else {
        hostStreak = 0;
      }

      final opponentResponse = rawAnswers[opponentUid];
      if (opponentResponse is Map && opponentResponse['correct'] == true) {
        opponentStreak++;
        final remaining =
            (opponentResponse['remainingSeconds'] as num?)?.toInt() ?? 0;
        opponentScore += scoreForAnswer(
          correct: true,
          remainingSeconds: remaining,
          newStreak: opponentStreak,
          speedBonusEnabled: speedBonusEnabled,
        );
      } else {
        opponentStreak = 0;
      }
    }

    return <String, int>{
      hostUid: hostScore,
      opponentUid: opponentScore,
    };
  }

  static Map<String, int> computeStreaks({
    required String hostUid,
    required String opponentUid,
    required dynamic answers,
    required int throughQuestionIndex,
  }) {
    var hostStreak = 0;
    var opponentStreak = 0;

    for (var q = 0; q <= throughQuestionIndex; q++) {
      final rawAnswers = answersForQuestion(answers, q);
      final hostResponse = rawAnswers[hostUid];
      if (hostResponse is Map && hostResponse['correct'] == true) {
        hostStreak++;
      } else {
        hostStreak = 0;
      }

      final opponentResponse = rawAnswers[opponentUid];
      if (opponentResponse is Map && opponentResponse['correct'] == true) {
        opponentStreak++;
      } else {
        opponentStreak = 0;
      }
    }

    return <String, int>{
      hostUid: hostStreak,
      opponentUid: opponentStreak,
    };
  }

  /// Deterministically picks up to 2 wrong option indices for the 50/50 joker.
  static Set<int> eliminateTwoWrongOptions({
    required int optionCount,
    required int correctIndex,
    required int seed,
  }) {
    final wrong = <int>[
      for (var i = 0; i < optionCount; i++)
        if (i != correctIndex) i,
    ];
    if (wrong.length <= 2) return wrong.toSet();
    final first = wrong[seed.abs() % wrong.length];
    final remaining = wrong.where((i) => i != first).toList();
    final second = remaining[(seed.abs() ~/ 3 + 1) % remaining.length];
    return <int>{first, second};
  }

  static String? validateUsername(String raw) {
    final normalized = raw.trim();
    if (normalized.length < 2 || normalized.length > 20) {
      return null;
    }
    return normalized;
  }

  static String? validateRoomCode(String raw) {
    final normalized = raw.trim().toUpperCase();
    if (normalized.length != 6) return null;
    final valid = RegExp(r'^[A-Z0-9]{6}$').hasMatch(normalized);
    return valid ? normalized : null;
  }
}
