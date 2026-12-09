import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

import '../models/category.dart';
import '../models/quiz_question.dart';
import '../models/quote_item.dart';

class QuestionService {
  static List<QuoteItem>? _cachedQuotes;
  static List<QuizQuestion>? _cachedBaseQuestions;

  static Future<List<QuoteItem>> loadQuotes() async {
    final cached = _cachedQuotes;
    if (cached != null) return cached;
    final source =
        await rootBundle.loadString('lib/data/quotes.json', cache: false);
    final decoded = jsonDecode(source) as List<dynamic>;
    final parsed = decoded
        .map((item) => QuoteItem.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);
    _cachedQuotes = parsed;
    return parsed;
  }

  static List<QuoteItem> selectQuoteRound(
    List<QuoteItem> all, {
    String region = 'all',
    int count = 10,
    Random? random,
  }) {
    final rng = random ?? Random.secure();
    final pool = region == 'all'
        ? all.toList()
        : all.where((q) => q.region == region).toList();
    pool.shuffle(rng);
    return pool.take(count).toList(growable: false);
  }

  static Future<List<QuizQuestion>> loadQuestions() async {
    final cachedBase = _cachedBaseQuestions;
    final List<QuizQuestion> base;
    if (cachedBase != null) {
      base = cachedBase.toList();
    } else {
      final source =
          await rootBundle.loadString('lib/data/questions.json', cache: false);
      final decoded = jsonDecode(source) as List<dynamic>;
      final parsed = decoded
          .map((item) => QuizQuestion.fromJson(item as Map<String, dynamic>))
          .toList(growable: false);
      _cachedBaseQuestions = parsed;
      base = parsed.toList();
    }

    try {
      final quotes = await loadQuotes();
      base.addAll(quotes.map((q) => q.toQuizQuestion()));
    } catch (_) {
      // Fall back to base questions if quote asset is unavailable.
    }

    return List<QuizQuestion>.unmodifiable(base);
  }

  static List<QuizQuestion> selectMatchQuestions(
    List<QuizQuestion> all,
    String categoryId, {
    int count = 10,
    String difficulty = 'all',
    Random? random,
  }) {
    if (all.length < count) {
      throw StateError('Soru havuzunda en az $count soru bulunmalı.');
    }

    final rng = random ?? Random.secure();
    final List<QuizQuestion> categoryPool;
    if (categoryId == 'mixed') {
      categoryPool = all.toList();
    } else if (categoryId == CinemaCategory.countriesMixedId) {
      categoryPool = all
          .where(
            (question) => CinemaCategory.countryIds.contains(question.categoryId),
          )
          .toList();
    } else {
      categoryPool =
          all.where((question) => question.categoryId == categoryId).toList();
    }

    final pool = difficulty == 'all'
        ? categoryPool
        : categoryPool.where((q) => q.difficulty == difficulty).toList();

    pool.shuffle(rng);
    if (pool.length >= count) {
      return pool.take(count).toList(growable: false);
    }

    // Supplement first from same category (any difficulty), then from the rest
    // matching difficulty, then from all remaining questions without duplicates.
    final selectedIds = pool.map((q) => q.id).toSet();
    final result = <QuizQuestion>[...pool];

    void addFrom(Iterable<QuizQuestion> source) {
      if (result.length >= count) return;
      final candidates =
          source.where((q) => !selectedIds.contains(q.id)).toList()
            ..shuffle(rng);
      for (final q in candidates) {
        if (result.length >= count) break;
        selectedIds.add(q.id);
        result.add(q);
      }
    }

    if (difficulty != 'all') {
      addFrom(all.where((q) => q.difficulty == difficulty));
      addFrom(categoryPool);
    }
    addFrom(all);
    return List<QuizQuestion>.unmodifiable(result);
  }
}
