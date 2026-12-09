import 'package:flutter/services.dart';

import 'local_stats_service.dart';

class FeedbackService {
  static Future<void> correct() async {
    final prefs = LocalStatsService.current;
    if (prefs.hapticsEnabled) {
      try {
        await HapticFeedback.lightImpact();
      } catch (_) {}
    }
    if (prefs.soundEnabled) {
      try {
        await SystemSound.play(SystemSoundType.click);
      } catch (_) {}
    }
  }

  static Future<void> wrong() async {
    final prefs = LocalStatsService.current;
    if (prefs.hapticsEnabled) {
      try {
        await HapticFeedback.heavyImpact();
      } catch (_) {}
    }
  }

  static Future<void> joker() async {
    final prefs = LocalStatsService.current;
    if (prefs.hapticsEnabled) {
      try {
        await HapticFeedback.mediumImpact();
      } catch (_) {}
    }
    if (prefs.soundEnabled) {
      try {
        await SystemSound.play(SystemSoundType.click);
      } catch (_) {}
    }
  }

  static Future<void> countdownTick() async {
    final prefs = LocalStatsService.current;
    if (prefs.hapticsEnabled) {
      try {
        await HapticFeedback.selectionClick();
      } catch (_) {}
    }
  }

  static Future<void> tap() async {
    final prefs = LocalStatsService.current;
    if (prefs.hapticsEnabled) {
      try {
        await HapticFeedback.selectionClick();
      } catch (_) {}
    }
  }
}
