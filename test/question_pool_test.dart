import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:frame_by_frame/models/category.dart';
import 'package:frame_by_frame/models/quiz_question.dart';
import 'package:frame_by_frame/models/quote_item.dart';
import 'package:frame_by_frame/services/question_service.dart';

void main() {
  test('question pool has 150 unique balanced questions across 15 categories', () {
    final decoded =
        jsonDecode(File('lib/data/questions.json').readAsStringSync())
            as List<dynamic>;
    expect(decoded, hasLength(150));

    final counts = <String, int>{};
    final ids = <String>{};
    final questionTexts = <String>{};
    final indexCounts = <int, int>{0: 0, 1: 0, 2: 0, 3: 0};

    for (final raw in decoded) {
      final map = raw as Map<String, dynamic>;
      final q = QuizQuestion.fromJson(map);
      expect(ids.add(q.id), isTrue, reason: 'duplicate question ID: ${q.id}');
      expect(
        questionTexts.add(q.question.trim()),
        isTrue,
        reason: 'duplicate question text: ${q.id}',
      );
      counts.update(q.categoryId, (v) => v + 1, ifAbsent: () => 1);

      expect(q.options, hasLength(4), reason: q.id);
      expect(q.options.toSet(), hasLength(4), reason: 'duplicate option in ${q.id}');
      expect(q.options.every((o) => o.trim().isNotEmpty), isTrue, reason: q.id);
      expect(q.correctAnswerIndex, inInclusiveRange(0, 3), reason: q.id);
      indexCounts[q.correctAnswerIndex] =
          (indexCounts[q.correctAnswerIndex] ?? 0) + 1;

      expect(q.question.trim(), isNotEmpty, reason: q.id);
      expect(q.explanation.trim(), isNotEmpty, reason: q.id);
      expect(q.difficulty, isIn(['kolay', 'orta', 'zor']), reason: q.id);
    }

    expect(
      counts.keys,
      containsAll([
        'general',
        'directors',
        'oscars',
        'turkish',
        'iranian',
        'japanese',
        'korean',
        'indian',
        'french',
        'italian',
        'german',
        'mexican',
        'brazilian',
        'egyptian',
        'chinese',
      ]),
    );
    expect(counts.values, everyElement(10));

    // Correct answers must be distributed evenly across A/B/C/D.
    for (final idx in [0, 1, 2, 3]) {
      expect(indexCounts[idx], greaterThanOrEqualTo(25), reason: 'index $idx');
    }
  });

  test('selectMatchQuestions returns 10 unique questions for each mode', () {
    final decoded =
        jsonDecode(File('lib/data/questions.json').readAsStringSync())
            as List<dynamic>;
    final all = decoded
        .map((e) => QuizQuestion.fromJson(e as Map<String, dynamic>))
        .toList();

    for (final categoryId in [
      'general',
      'iranian',
      'mixed',
      CinemaCategory.countriesMixedId,
    ]) {
      final selected = QuestionService.selectMatchQuestions(all, categoryId);
      expect(selected, hasLength(10), reason: categoryId);
      expect(
        selected.map((q) => q.id).toSet(),
        hasLength(10),
        reason: 'duplicate in $categoryId',
      );
      if (categoryId == CinemaCategory.countriesMixedId) {
        expect(
          selected.every((q) => CinemaCategory.countryIds.contains(q.categoryId)),
          isTrue,
        );
      } else if (categoryId != 'mixed') {
        expect(
          selected.every((q) => q.categoryId == categoryId),
          isTrue,
        );
      }
    }
  });

  test('quotes pool has 30 balanced unique quotes (15 Turkish + 15 World)', () {
    final decoded =
        jsonDecode(File('lib/data/quotes.json').readAsStringSync())
            as List<dynamic>;
    expect(decoded, hasLength(30));

    final ids = <String>{};
    final texts = <String>{};
    final regionCounts = <String, int>{'turkish': 0, 'world': 0};
    final indexCounts = <int, int>{0: 0, 1: 0, 2: 0, 3: 0};

    final quoteQuestions = <QuizQuestion>[];
    for (final raw in decoded) {
      final item = QuoteItem.fromJson(raw as Map<String, dynamic>);
      expect(ids.add(item.id), isTrue, reason: 'duplicate quote id: ${item.id}');
      expect(texts.add(item.quote.trim()), isTrue, reason: item.id);
      expect(item.options, hasLength(4), reason: item.id);
      expect(item.options.toSet(), hasLength(4), reason: item.id);
      expect(item.correctAnswerIndex, inInclusiveRange(0, 3), reason: item.id);
      expect(item.options[item.correctAnswerIndex], item.movie, reason: item.id);
      expect(item.character.trim(), isNotEmpty, reason: item.id);
      expect(item.director.trim(), isNotEmpty, reason: item.id);
      expect(item.year, greaterThan(1930), reason: item.id);
      expect(item.region, isIn(['turkish', 'world']), reason: item.id);

      regionCounts[item.region] = (regionCounts[item.region] ?? 0) + 1;
      indexCounts[item.correctAnswerIndex] =
          (indexCounts[item.correctAnswerIndex] ?? 0) + 1;

      final q = item.toQuizQuestion();
      expect(q.categoryId, CinemaCategory.quotesId);
      quoteQuestions.add(q);
    }

    expect(regionCounts['turkish'], 15);
    expect(regionCounts['world'], 15);
    for (final idx in [0, 1, 2, 3]) {
      expect(indexCounts[idx], greaterThanOrEqualTo(6), reason: 'index $idx');
    }

    final selected15 = QuestionService.selectMatchQuestions(
      quoteQuestions,
      CinemaCategory.quotesId,
      count: 15,
    );
    expect(selected15, hasLength(15));
    expect(selected15.map((q) => q.id).toSet(), hasLength(15));
  });
}
