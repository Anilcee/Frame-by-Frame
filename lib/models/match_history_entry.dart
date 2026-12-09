class MatchHistoryEntry {
  const MatchHistoryEntry({
    required this.matchId,
    required this.opponentUid,
    required this.opponentName,
    required this.categoryId,
    required this.myScore,
    required this.opponentScore,
    required this.outcome,
    required this.finishedAtMs,
    required this.questionIds,
    required this.myAnswers,
    required this.opponentAnswers,
  });

  final String matchId;
  final String opponentUid;
  final String opponentName;
  final String categoryId;
  final int myScore;
  final int opponentScore;
  final String outcome; // 'wins' | 'draws' | 'losses'
  final int finishedAtMs;
  final List<String> questionIds;
  final Map<int, int> myAnswers;
  final Map<int, int> opponentAnswers;

  Map<String, dynamic> toMap() => <String, dynamic>{
        'opponentUid': opponentUid,
        'opponentName': opponentName,
        'categoryId': categoryId,
        'myScore': myScore,
        'opponentScore': opponentScore,
        'outcome': outcome,
        'finishedAtMs': finishedAtMs,
        'questionIds': questionIds,
        'myAnswers': {
          for (final entry in myAnswers.entries) '${entry.key}': entry.value,
        },
        'opponentAnswers': {
          for (final entry in opponentAnswers.entries)
            '${entry.key}': entry.value,
        },
      };

  factory MatchHistoryEntry.fromMap(
    String matchId,
    Map<dynamic, dynamic> map,
  ) {
    return MatchHistoryEntry(
      matchId: matchId,
      opponentUid: map['opponentUid']?.toString() ?? '',
      opponentName: map['opponentName']?.toString() ?? 'Rakip',
      categoryId: map['categoryId']?.toString() ?? 'general',
      myScore: (map['myScore'] as num?)?.toInt() ?? 0,
      opponentScore: (map['opponentScore'] as num?)?.toInt() ?? 0,
      outcome: map['outcome']?.toString() ?? 'draws',
      finishedAtMs: (map['finishedAtMs'] as num?)?.toInt() ?? 0,
      questionIds:
          (map['questionIds'] as List?)?.map((e) => e.toString()).toList() ??
              const <String>[],
      myAnswers: _parseAnswerMap(map['myAnswers']),
      opponentAnswers: _parseAnswerMap(map['opponentAnswers']),
    );
  }

  static Map<int, int> _parseAnswerMap(dynamic raw) {
    final result = <int, int>{};
    if (raw is Map) {
      for (final entry in raw.entries) {
        final qIdx = int.tryParse(entry.key.toString());
        final ans = (entry.value as num?)?.toInt();
        if (qIdx != null && ans != null) {
          result[qIdx] = ans;
        }
      }
    } else if (raw is List) {
      for (var i = 0; i < raw.length; i++) {
        final ans = (raw[i] as num?)?.toInt();
        if (ans != null) result[i] = ans;
      }
    }
    return result;
  }
}

class HeadToHeadSummary {
  const HeadToHeadSummary({
    required this.wins,
    required this.losses,
    required this.draws,
    required this.matches,
  });

  final int wins;
  final int losses;
  final int draws;
  final List<MatchHistoryEntry> matches;
}
