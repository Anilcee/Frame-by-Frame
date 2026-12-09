class RoomSettings {
  const RoomSettings({
    this.questionCount = 10,
    this.questionDurationSeconds = 15,
    this.speedBonus = true,
  });

  final int questionCount;
  final int questionDurationSeconds;
  final bool speedBonus;

  static const List<int> allowedCounts = [5, 10, 15];
  static const List<int> allowedDurations = [10, 15, 20];

  Map<String, dynamic> toMap() => <String, dynamic>{
        'questionCount': questionCount,
        'questionDurationSeconds': questionDurationSeconds,
        'speedBonus': speedBonus,
      };

  factory RoomSettings.fromMap(dynamic raw) {
    if (raw is! Map) return const RoomSettings();
    final rawCount = (raw['questionCount'] as num?)?.toInt() ?? 10;
    final rawDuration =
        (raw['questionDurationSeconds'] as num?)?.toInt() ?? 15;
    final speedBonus = raw['speedBonus'] is bool ? raw['speedBonus'] as bool : true;
    return RoomSettings(
      questionCount: allowedCounts.contains(rawCount) ? rawCount : 10,
      questionDurationSeconds:
          allowedDurations.contains(rawDuration) ? rawDuration : 15,
      speedBonus: speedBonus,
    );
  }

  RoomSettings copyWith({
    int? questionCount,
    int? questionDurationSeconds,
    bool? speedBonus,
  }) =>
      RoomSettings(
        questionCount: questionCount ?? this.questionCount,
        questionDurationSeconds:
            questionDurationSeconds ?? this.questionDurationSeconds,
        speedBonus: speedBonus ?? this.speedBonus,
      );
}
