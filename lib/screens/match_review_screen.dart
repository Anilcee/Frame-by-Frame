import 'package:material_ui/material_ui.dart';

import '../models/category.dart';
import '../models/match_history_entry.dart';
import '../models/quiz_question.dart';
import '../services/question_service.dart';
import '../theme/app_tokens.dart';
import '../widgets/cinema_widgets.dart';
import '../widgets/shareable_result_card.dart';

class MatchReviewScreen extends StatefulWidget {
  const MatchReviewScreen({
    super.key,
    required this.entry,
    required this.myName,
    this.preloadedQuestions,
  });

  final MatchHistoryEntry entry;
  final String myName;
  final List<QuizQuestion>? preloadedQuestions;

  @override
  State<MatchReviewScreen> createState() => _MatchReviewScreenState();
}

class _MatchReviewScreenState extends State<MatchReviewScreen> {
  final _shareKey = GlobalKey();
  late final Future<List<QuizQuestion>> _questionsFuture;

  @override
  void initState() {
    super.initState();
    _questionsFuture = widget.preloadedQuestions != null
        ? Future.value(widget.preloadedQuestions!)
        : QuestionService.loadQuestions();
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final categoryTitle = CinemaCategory.byId(entry.categoryId).title;
    final won = entry.outcome == 'wins';
    final draw = entry.outcome == 'draws';
    final headline = draw ? 'Berabere!' : (won ? 'Galibiyet!' : 'Mağlubiyet');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Maç İncelemesi'),
        actions: [
          IconButton(
            tooltip: 'Sonucu paylaş',
            onPressed: () {
              ShareableResultCard.shareCard(
                _shareKey,
                shareText:
                    'Frame by Frame ($categoryTitle): ${widget.myName} ${entry.myScore} - ${entry.opponentScore} ${entry.opponentName}',
                context: context,
              );
            },
            icon: const Icon(Icons.share_rounded),
          ),
        ],
      ),
      body: CinemaSpotlightBackdrop(
        glowColor: won ? AppTokens.gold : AppTokens.accent,
        intensity: 0.14,
        child: SafeArea(
          top: false,
          child: FutureBuilder<List<QuizQuestion>>(
            future: _questionsFuture,
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(color: AppTokens.accent),
                );
              }

              final allQuestions = snapshot.data!;
              final questionById = {for (final q in allQuestions) q.id: q};

              return CinemaResponsiveBody(
                builder: (context, padding) => ListView(
                  padding: padding,
                  children: [
                    ShareableResultCard(
                      boundaryKey: _shareKey,
                      headline: headline,
                      subtitle: '$categoryTitle · ${entry.questionIds.length} soru',
                      myName: widget.myName,
                      myScore: entry.myScore,
                      opponentName: entry.opponentName,
                      opponentScore: entry.opponentScore,
                      highlightGold: won,
                      badgeText: won ? 'ZAFER' : (draw ? 'BERABERE' : 'MAÇ'),
                    ),
                    const SizedBox(height: AppTokens.xl),
                    const CinemaSectionHeader(
                      eyebrow: 'SORU DÖKÜMÜ',
                      title: 'Cevapların karşılaştırması',
                    ),
                    const SizedBox(height: AppTokens.md),
                    if (entry.questionIds.isEmpty)
                      const CinemaCard(
                        child: Text(
                          'Bu maç için soru detayı kaydedilmemiş.',
                          style: TextStyle(color: AppTokens.textSecondary),
                        ),
                      ),
                    ...List.generate(entry.questionIds.length, (i) {
                      final q = questionById[entry.questionIds[i]];
                      if (q == null) return const SizedBox.shrink();
                      final myPick = entry.myAnswers[i];
                      final oppPick = entry.opponentAnswers[i];
                      final myCorrect = myPick == q.correctAnswerIndex;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppTokens.md),
                        child: CinemaCard(
                          borderColor: (myCorrect
                                  ? AppTokens.success
                                  : AppTokens.accent)
                              .withValues(alpha: .35),
                          padding: const EdgeInsets.all(AppTokens.lg),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    'SAHNE ${(i + 1).toString().padLeft(2, '0')}',
                                    style: AppTokens.mono(
                                      size: 10,
                                      color: AppTokens.accent,
                                    ),
                                  ),
                                  const Spacer(),
                                  CinemaStatusPill(
                                    label: myPick == null
                                        ? 'BOŞ'
                                        : (myCorrect ? 'DOĞRU' : 'YANLIŞ'),
                                    color: myPick == null
                                        ? AppTokens.warning
                                        : (myCorrect
                                            ? AppTokens.success
                                            : AppTokens.accent),
                                    useMono: true,
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppTokens.sm),
                              Text(
                                q.question,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                  color: AppTokens.textPrimary,
                                ),
                              ),
                              const SizedBox(height: AppTokens.md),
                              _AnswerCompareRow(
                                label: widget.myName,
                                value: myPick == null
                                    ? 'Cevap verilmedi'
                                    : q.options[myPick],
                                color: myCorrect
                                    ? AppTokens.success
                                    : AppTokens.accent,
                              ),
                              const SizedBox(height: 4),
                              _AnswerCompareRow(
                                label: entry.opponentName,
                                value: oppPick == null
                                    ? 'Cevap verilmedi'
                                    : q.options[oppPick],
                                color: oppPick == q.correctAnswerIndex
                                    ? AppTokens.success
                                    : AppTokens.textSecondary,
                              ),
                              const SizedBox(height: 4),
                              _AnswerCompareRow(
                                label: 'Doğru cevap',
                                value: q.options[q.correctAnswerIndex],
                                color: AppTokens.gold,
                              ),
                              const SizedBox(height: AppTokens.sm),
                              const Divider(),
                              const SizedBox(height: AppTokens.sm),
                              Text(
                                q.explanation,
                                style: AppTokens.serifItalic(size: 13),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _AnswerCompareRow extends StatelessWidget {
  const _AnswerCompareRow({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 98,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppTokens.textMuted,
              fontSize: 12,
            ),
          ),
        ),
        const SizedBox(width: AppTokens.sm),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
