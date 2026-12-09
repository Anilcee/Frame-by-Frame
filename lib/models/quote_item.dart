import 'quiz_question.dart';

class QuoteItem {
  const QuoteItem({
    required this.id,
    required this.quote,
    required this.movie,
    required this.options,
    required this.correctAnswerIndex,
    required this.character,
    required this.director,
    required this.year,
    required this.region,
    required this.explanation,
    required this.difficulty,
    this.originalQuote,
  });

  final String id;
  final String quote;
  final String? originalQuote;
  final String movie;
  final List<String> options;
  final int correctAnswerIndex;
  final String character;
  final String director;
  final int year;
  final String region; // 'turkish' | 'world'
  final String explanation;
  final String difficulty;

  factory QuoteItem.fromJson(Map<String, dynamic> json) {
    return QuoteItem(
      id: json['id'] as String,
      quote: json['quote'] as String,
      originalQuote: json['originalQuote'] as String?,
      movie: json['movie'] as String,
      options: List<String>.from(json['options'] as List),
      correctAnswerIndex: (json['correctAnswerIndex'] as num).toInt(),
      character: json['character'] as String,
      director: json['director'] as String,
      year: (json['year'] as num).toInt(),
      region: json['region'] as String,
      explanation: json['explanation'] as String,
      difficulty: json['difficulty'] as String? ?? 'orta',
    );
  }

  QuizQuestion toQuizQuestion() {
    return QuizQuestion(
      id: id,
      categoryId: 'quotes',
      question: '“$quote” repliği hangi filme aittir?',
      options: options,
      correctAnswerIndex: correctAnswerIndex,
      explanation: '$movie ($year) — $character · $explanation',
      difficulty: difficulty,
    );
  }
}
