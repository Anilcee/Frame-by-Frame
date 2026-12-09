import 'package:material_ui/material_ui.dart';

import '../models/category.dart';
import '../models/local_stats.dart';
import '../models/quiz_question.dart';
import '../services/feedback_service.dart';
import '../services/local_stats_service.dart';
import '../services/question_service.dart';
import '../theme/app_tokens.dart';
import '../widgets/cinema_widgets.dart';

class MistakeReviewScreen extends StatefulWidget {
  const MistakeReviewScreen({super.key});

  @override
  State<MistakeReviewScreen> createState() => _MistakeReviewScreenState();
}

class _MistakeReviewScreenState extends State<MistakeReviewScreen> {
  List<QuizQuestion> _questions = const [];
  int _index = 0;
  int? _selected;
  bool _revealed = false;
  int _resolvedCount = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadMistakes();
  }

  Future<void> _loadMistakes() async {
    await LocalStatsService.ensureLoaded();
    final wrongIds = LocalStatsService.current.wrongQuestionIds;
    if (wrongIds.isEmpty) {
      if (!mounted) return;
      setState(() {
        _questions = const [];
        _loading = false;
      });
      return;
    }

    final pool = await QuestionService.loadQuestions();
    final byId = {for (final q in pool) q.id: q};
    final matched = <QuizQuestion>[
      for (final id in wrongIds)
        if (byId[id] != null) byId[id]!,
    ];

    if (!mounted) return;
    setState(() {
      _questions = matched;
      _index = 0;
      _selected = null;
      _revealed = false;
      _loading = false;
    });
  }

  Future<void> _answer(int optionIndex) async {
    if (_revealed) return;
    final question = _questions[_index];
    final correct = optionIndex == question.correctAnswerIndex;
    if (correct) {
      FeedbackService.correct();
      await LocalStatsService.markMistakeResolved(question.id);
    } else {
      FeedbackService.wrong();
    }
    if (!mounted) return;
    setState(() {
      _selected = optionIndex;
      _revealed = true;
      if (correct) _resolvedCount++;
    });
  }

  void _next() {
    if (_index >= _questions.length - 1) {
      setState(() => _index++);
      return;
    }
    setState(() {
      _index++;
      _selected = null;
      _revealed = false;
    });
  }

  Future<void> _confirmClearAll() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hata defterini temizle'),
        content: const Text(
          'Kayıtlı tüm yanlış sorular silinsin mi?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Temizle'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await LocalStatsService.clearWrongQuestions();
    if (!mounted) return;
    setState(() {
      _questions = const [];
      _index = 0;
    });
  }

  AnswerVisualState _optionState(int idx, QuizQuestion q) {
    if (!_revealed) {
      return _selected == idx
          ? AnswerVisualState.selected
          : AnswerVisualState.idle;
    }
    if (idx == q.correctAnswerIndex) return AnswerVisualState.correct;
    if (_selected == idx) return AnswerVisualState.wrong;
    return AnswerVisualState.dimmed;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'HATA DEFTERİ',
          style: AppTokens.mono(
            size: 13,
            weight: FontWeight.w800,
            color: AppTokens.textPrimary,
            letterSpacing: 1.6,
          ),
        ),
        actions: [
          if (_questions.isNotEmpty && _index < _questions.length)
            IconButton(
              tooltip: 'Defteri temizle',
              onPressed: _confirmClearAll,
              icon: const Icon(Icons.delete_outline_rounded),
            ),
        ],
      ),
      body: CinemaSpotlightBackdrop(
        glowColor: const Color(0xFFA78BFA),
        intensity: 0.16,
        child: SafeArea(
          top: false,
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: AppTokens.accent),
                )
              : _questions.isEmpty
                  ? _buildEmpty()
                  : _index >= _questions.length
                      ? _buildSummary()
                      : _buildQuestionStage(),
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTokens.xxl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: CinemaCard(
            padding: const EdgeInsets.all(AppTokens.xxl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(
                  child: ExcludeSemantics(
                    child: Icon(
                      Icons.verified_rounded,
                      size: 60,
                      color: AppTokens.success,
                    ),
                  ),
                ),
                const SizedBox(height: AppTokens.lg),
                const Text(
                  'Hata defterin tertemiz!',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: AppTokens.sm),
                const Text(
                  'Solo, 1v1 veya Replik modlarında yanlış yaptığın sorular otomatik olarak burada birikir. Doğru bildikçe listeden düşer.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTokens.textSecondary),
                ),
                const SizedBox(height: AppTokens.xl),
                FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Geri dön'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuestionStage() {
    final question = _questions[_index];
    final category = CinemaCategory.byId(question.categoryId);
    final isCorrect = _selected == question.correctAnswerIndex;
    final last = _index == _questions.length - 1;

    return CinemaResponsiveBody(
      builder: (context, padding) => ListView(
        padding: padding,
        children: [
          Wrap(
            spacing: AppTokens.sm,
            runSpacing: AppTokens.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              CinemaStatusPill(
                label: 'TELAFİ ${_index + 1} / ${_questions.length}',
                color: const Color(0xFFA78BFA),
                backgroundColor:
                    const Color(0xFFA78BFA).withValues(alpha: .14),
                useMono: true,
              ),
              CinemaStatusPill(
                label: category.title,
                color: category.color,
                backgroundColor: category.color.withValues(alpha: .12),
              ),
              CinemaStatusPill(
                label: question.difficulty.toUpperCase(),
                color: AppTokens.textSecondary,
                useMono: true,
              ),
            ],
          ),
          const SizedBox(height: AppTokens.lg),
          Container(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.xl,
              AppTokens.md,
              AppTokens.xl,
              AppTokens.xl,
            ),
            decoration: BoxDecoration(
              color: AppTokens.surfaceElevated,
              borderRadius: BorderRadius.circular(AppTokens.radiusXl),
              border: Border.all(color: AppTokens.borderStrong),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CinemaFilmStripBar(color: Color(0xFFA78BFA)),
                const SizedBox(height: AppTokens.md),
                Text(
                  'YANLIŞINI TELAFİ ET · SÜRE SINIRI YOK',
                  style: AppTokens.mono(
                    size: 10,
                    color: const Color(0xFFA78BFA),
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: AppTokens.sm),
                Text(
                  question.question,
                  style: const TextStyle(
                    fontSize: 20,
                    height: 1.32,
                    fontWeight: FontWeight.w800,
                    color: AppTokens.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.lg),
          ...List.generate(
            question.options.length,
            (i) => Padding(
              padding: const EdgeInsets.only(bottom: AppTokens.md),
              child: CinemaAnswerOption(
                index: i,
                label: question.options[i],
                state: _optionState(i, question),
                onTap: _revealed ? null : () => _answer(i),
              ),
            ),
          ),
          if (_revealed) ...[
            const SizedBox(height: AppTokens.sm),
            CinemaCard(
              backgroundColor: AppTokens.surfaceElevated,
              borderColor: (isCorrect ? AppTokens.success : AppTokens.accent)
                  .withValues(alpha: .42),
              padding: const EdgeInsets.all(AppTokens.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      ExcludeSemantics(
                        child: Icon(
                          isCorrect
                              ? Icons.check_circle_rounded
                              : Icons.cancel_rounded,
                          size: 18,
                          color: isCorrect
                              ? AppTokens.success
                              : AppTokens.accent,
                        ),
                      ),
                      const SizedBox(width: AppTokens.sm),
                      Expanded(
                        child: Text(
                          isCorrect
                              ? 'Telafi edildi! Defterden silindi (+25 XP)'
                              : 'Hata defterinde kaldı, tekrar karşına çıkacak',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: isCorrect
                                ? AppTokens.success
                                : AppTokens.accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTokens.sm),
                  Text(
                    question.explanation,
                    style: AppTokens.serifItalic(
                      size: 14,
                      color: AppTokens.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppTokens.lg),
                  FilledButton.icon(
                    onPressed: _next,
                    icon: ExcludeSemantics(
                      child: Icon(
                        last ? Icons.flag_rounded : Icons.arrow_forward_rounded,
                      ),
                    ),
                    label: Text(last ? 'Özeti gör' : 'Sonraki soru'),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSummary() {
    final remaining = LocalStatsService.current.wrongQuestionIds.length;
    return ValueListenableBuilder<LocalStatsSnapshot>(
      valueListenable: LocalStatsService.notifier,
      builder: (context, stats, _) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTokens.xxl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: CinemaCard(
              padding: const EdgeInsets.all(AppTokens.xxl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(
                    child: ExcludeSemantics(
                      child: Icon(
                        Icons.auto_fix_high_rounded,
                        size: 58,
                        color: Color(0xFFA78BFA),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppTokens.lg),
                  Text(
                    '$_resolvedCount / ${_questions.length} soru telafi edildi',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: AppTokens.sm),
                  Text(
                    remaining == 0
                        ? 'Hata defterinde bekleyen soru kalmadı!'
                        : 'Defterde $remaining soru daha bekliyor.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppTokens.textSecondary),
                  ),
                  const SizedBox(height: AppTokens.xl),
                  if (remaining > 0) ...[
                    FilledButton.icon(
                      onPressed: () {
                        setState(() {
                          _resolvedCount = 0;
                          _loading = true;
                        });
                        _loadMistakes();
                      },
                      icon: const Icon(Icons.replay_rounded),
                      label: const Text('Kalanları tekrar dene'),
                    ),
                    const SizedBox(height: AppTokens.sm),
                  ],
                  OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Tamam'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
