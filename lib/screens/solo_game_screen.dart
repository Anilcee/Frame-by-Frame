import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/category.dart';
import '../models/quiz_question.dart';
import '../services/feedback_service.dart';
import '../services/local_stats_service.dart';
import '../services/question_service.dart';
import '../theme/app_tokens.dart';
import '../utils/game_rules.dart';
import '../widgets/cinema_widgets.dart';
import '../widgets/shareable_result_card.dart';

class SoloGameScreen extends StatefulWidget {
  const SoloGameScreen({super.key, required this.category});

  final CinemaCategory category;

  @override
  State<SoloGameScreen> createState() => _SoloGameScreenState();
}

class _SoloGameScreenState extends State<SoloGameScreen> {
  List<QuizQuestion> _questions = const [];
  int _questionIndex = 0;
  int? _answerIndex;
  bool _revealed = false;
  int _score = 0;
  int _correctCount = 0;
  int _seconds = GameRules.questionDurationSeconds;
  bool _loading = true;
  String? _error;
  Timer? _timer;
  int _streak = 0;
  int _bestStreak = 0;
  int _lastGain = 0;
  bool _jokerUsed = false;
  Set<int> _eliminated = <int>{};
  String _difficulty = 'all'; // 'all' | 'kolay' | 'orta' | 'zor'
  bool _runRecorded = false;
  final GlobalKey _shareKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _loadQuestions();
  }

  Future<void> _loadQuestions() async {
    try {
      final pool = await QuestionService.loadQuestions();
      final selected = QuestionService.selectMatchQuestions(
        pool,
        widget.category.id,
        count: GameRules.questionCount,
        difficulty: _difficulty,
      );
      if (!mounted) return;
      setState(() {
        _questions = selected;
        _loading = false;
      });
      _startTimer();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Sorular yüklenemedi. Lütfen tekrar dene.';
      });
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _seconds = GameRules.questionDurationSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _revealed) return;
      if (_seconds <= 1) {
        _timer?.cancel();
        final timedOutQuestion = _questions[_questionIndex];
        FeedbackService.wrong();
        LocalStatsService.recordQuestionAttempt(
          questionId: timedOutQuestion.id,
          categoryId: timedOutQuestion.categoryId,
          correct: false,
        );
        setState(() {
          _seconds = 0;
          _revealed = true;
          _streak = 0;
          _lastGain = 0;
        });
      } else {
        setState(() => _seconds--);
        if (_seconds <= 3) {
          FeedbackService.countdownTick();
        }
      }
    });
  }

  void _answer(int index) {
    if (_revealed || _seconds == 0) return;
    _timer?.cancel();
    final question = _questions[_questionIndex];
    final correct = index == question.correctAnswerIndex;
    if (correct) {
      FeedbackService.correct();
    } else {
      FeedbackService.wrong();
    }
    setState(() {
      _answerIndex = index;
      _revealed = true;
      if (correct) {
        _streak++;
        if (_streak > _bestStreak) _bestStreak = _streak;
        _lastGain = GameRules.scoreForAnswer(
          correct: true,
          remainingSeconds: _seconds,
          newStreak: _streak,
          speedBonusEnabled: true,
        );
        _score += _lastGain;
        _correctCount++;
      } else {
        _streak = 0;
        _lastGain = 0;
      }
    });
    LocalStatsService.recordQuestionAttempt(
      questionId: question.id,
      categoryId: question.categoryId,
      correct: correct,
      currentStreak: _streak,
    );
  }

  void _useJoker() {
    if (_jokerUsed || _revealed) return;
    final question = _questions[_questionIndex];
    FeedbackService.joker();
    setState(() {
      _jokerUsed = true;
      _eliminated = GameRules.eliminateTwoWrongOptions(
        optionCount: question.options.length,
        correctIndex: question.correctAnswerIndex,
        seed: _questionIndex,
      );
    });
  }

  void _nextQuestion() {
    if (_questionIndex >= _questions.length - 1) {
      if (!_runRecorded) {
        _runRecorded = true;
        LocalStatsService.recordSoloRun(
          categoryTitle: widget.category.title,
          score: _score,
          correct: _correctCount,
          total: _questions.length,
          bestStreak: _bestStreak,
        );
      }
      setState(() => _questionIndex++);
      return;
    }
    setState(() {
      _questionIndex++;
      _answerIndex = null;
      _revealed = false;
      _eliminated = <int>{};
    });
    _startTimer();
  }

  void _selectDifficulty(String next) {
    if (next == _difficulty) return;
    FeedbackService.tap();
    _difficulty = next;
    _restart();
  }

  void _restart() {
    _timer?.cancel();
    setState(() {
      _questions = const [];
      _questionIndex = 0;
      _answerIndex = null;
      _revealed = false;
      _score = 0;
      _correctCount = 0;
      _streak = 0;
      _bestStreak = 0;
      _lastGain = 0;
      _jokerUsed = false;
      _eliminated = <int>{};
      _runRecorded = false;
      _seconds = GameRules.questionDurationSeconds;
      _loading = true;
      _error = null;
    });
    _loadQuestions();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  AnswerVisualState _optionState(int index, QuizQuestion question) {
    if (!_revealed) {
      return _answerIndex == index
          ? AnswerVisualState.selected
          : AnswerVisualState.idle;
    }
    if (index == question.correctAnswerIndex) return AnswerVisualState.correct;
    if (_answerIndex == index) return AnswerVisualState.wrong;
    return AnswerVisualState.dimmed;
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Tek kişilik oyna')),
        body: const Center(
          child: CircularProgressIndicator(color: AppTokens.accent),
        ),
      );
    }
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Tek kişilik oyna')),
        body: Center(child: Text(_error!)),
      );
    }
    if (_questionIndex >= _questions.length) {
      return _buildResult();
    }

    final question = _questions[_questionIndex];
    final lastQuestion = _questionIndex == _questions.length - 1;
    final isCorrect = _answerIndex == question.correctAnswerIndex;
    final timedOut = _revealed && _answerIndex == null;
    final sceneLabel =
        'SAHNE ${(_questionIndex + 1).toString().padLeft(2, '0')} / ${_questions.length}';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'TEK KİŞİLİK TUR',
          style: AppTokens.mono(
            size: 13,
            weight: FontWeight.w800,
            color: AppTokens.textPrimary,
            letterSpacing: 1.6,
          ),
        ),
      ),
      body: CinemaSpotlightBackdrop(
        glowColor: widget.category.color,
        intensity: 0.14,
        child: SafeArea(
          top: false,
          child: CinemaResponsiveBody(
            builder: (context, padding) => ListView(
              padding: padding,
              children: [
                Wrap(
                  spacing: AppTokens.xs,
                  runSpacing: AppTokens.xs,
                  children: const <(String, String)>[
                    ('all', 'Karışık'),
                    ('kolay', 'Kolay'),
                    ('orta', 'Orta'),
                    ('zor', 'Zor'),
                  ]
                      .map(
                        (item) => ChoiceChip(
                          label: Text(item.$2),
                          selected: _difficulty == item.$1,
                          onSelected: (_) => _selectDifficulty(item.$1),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: AppTokens.md),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: AppTokens.xs,
                            runSpacing: AppTokens.xs,
                            children: [
                              CinemaStatusPill(
                                label: widget.category.title,
                                color: widget.category.color,
                                backgroundColor: widget.category.color
                                    .withValues(alpha: .12),
                              ),
                              CinemaStatusPill(
                                label: question.difficulty.toUpperCase(),
                                color: AppTokens.textSecondary,
                                useMono: true,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppTokens.sm),
                          Text(
                            'PUAN  $_score',
                            style: AppTokens.mono(
                              size: 15,
                              weight: FontWeight.w800,
                              color: AppTokens.gold,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppTokens.md),
                    CinemaCircularTimer(
                      seconds: _seconds,
                      totalSeconds: GameRules.questionDurationSeconds,
                      color:
                          _seconds <= 5 ? AppTokens.accent : AppTokens.textPrimary,
                      size: 56,
                    ),
                  ],
                ),
                const SizedBox(height: AppTokens.xl),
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
                      const CinemaFilmStripBar(color: AppTokens.borderStrong),
                      const SizedBox(height: AppTokens.md),
                      Text(
                        sceneLabel,
                        style: AppTokens.mono(
                          size: 11,
                          color: AppTokens.accent,
                          letterSpacing: 1.5,
                        ),
                      ),
                      const SizedBox(height: AppTokens.sm),
                      Text(
                        question.question,
                        style: const TextStyle(
                          fontSize: 20,
                          height: 1.32,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                          color: AppTokens.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppTokens.xl),
                Wrap(
                  spacing: AppTokens.sm,
                  runSpacing: AppTokens.sm,
                  alignment: WrapAlignment.center,
                  children: [
                    if (_streak >= 2)
                      CinemaStatusPill(
                        icon: Icons.local_fire_department_rounded,
                        label: 'SERİ x$_streak',
                        color: AppTokens.gold,
                        backgroundColor: AppTokens.gold.withValues(alpha: .14),
                        useMono: true,
                      ),
                    OutlinedButton.icon(
                      onPressed: (_jokerUsed || _revealed || _seconds == 0)
                          ? null
                          : _useJoker,
                      icon: const Icon(Icons.filter_2_rounded, size: 18),
                      label: Text(
                        _jokerUsed ? '50/50 kullanıldı' : '50/50 Joker',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTokens.md),
                ...List.generate(
                  question.options.length,
                  (index) {
                    final hidden = _eliminated.contains(index) && !_revealed;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppTokens.md),
                      child: Opacity(
                        opacity: hidden ? 0.28 : 1,
                        child: CinemaAnswerOption(
                          index: index,
                          label: question.options[index],
                          state: hidden
                              ? AnswerVisualState.dimmed
                              : _optionState(index, question),
                          onTap: (hidden || _revealed || _seconds == 0)
                              ? null
                              : () => _answer(index),
                        ),
                      ),
                    );
                  },
                ),
                if (_revealed) ...[
                  const SizedBox(height: AppTokens.sm),
                  CinemaCard(
                    backgroundColor: AppTokens.surfaceElevated,
                    borderColor: (timedOut
                            ? AppTokens.warning
                            : isCorrect
                                ? AppTokens.success
                                : AppTokens.accent)
                        .withValues(alpha: .42),
                    padding: const EdgeInsets.all(AppTokens.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            ExcludeSemantics(
                              child: Icon(
                                timedOut
                                    ? Icons.timer_off_rounded
                                    : isCorrect
                                        ? Icons.check_circle_rounded
                                        : Icons.cancel_rounded,
                                size: 18,
                                color: timedOut
                                    ? AppTokens.warning
                                    : isCorrect
                                        ? AppTokens.success
                                        : AppTokens.accent,
                              ),
                            ),
                            const SizedBox(width: AppTokens.sm),
                            Expanded(
                              child: Text(
                                timedOut
                                    ? 'Süre doldu'
                                    : isCorrect
                                        ? 'Doğru cevap! +$_lastGain puan'
                                        : 'Yanlış cevap',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: timedOut
                                      ? AppTokens.warning
                                      : isCorrect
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
                          onPressed: _nextQuestion,
                          icon: ExcludeSemantics(
                            child: Icon(
                              lastQuestion
                                  ? Icons.flag_rounded
                                  : Icons.arrow_forward_rounded,
                            ),
                          ),
                          label: Text(
                            lastQuestion ? 'Sonucu gör' : 'Sonraki soru',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildResult() {
    final wrongOrTimeout = _questions.length - _correctCount;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Maç sonucu'),
        automaticallyImplyLeading: false,
      ),
      body: CinemaSpotlightBackdrop(
        glowColor: AppTokens.gold,
        intensity: 0.22,
        child: Center(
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
                          Icons.local_movies_rounded,
                          size: 64,
                          color: AppTokens.gold,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppTokens.lg),
                    Text(
                      'TUR TAMAMLANDI',
                      textAlign: TextAlign.center,
                      style: AppTokens.mono(
                        size: 11,
                        color: AppTokens.gold,
                        letterSpacing: 2.0,
                      ),
                    ),
                    const SizedBox(height: AppTokens.xs),
                    const Text(
                      'Harika bir turdu!',
                      textAlign: TextAlign.center,
                      style:
                          TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: AppTokens.xs),
                    Text(
                      widget.category.title,
                      textAlign: TextAlign.center,
                      style: AppTokens.serifItalic(size: 14),
                    ),
                    const SizedBox(height: AppTokens.xl),
                    Center(
                      child: Text(
                        '$_score',
                        style: AppTokens.mono(
                          size: 52,
                          weight: FontWeight.w800,
                          color: AppTokens.accent,
                          letterSpacing: -1,
                        ),
                      ),
                    ),
                    Text(
                      'PUAN',
                      textAlign: TextAlign.center,
                      style: AppTokens.mono(
                        size: 11,
                        color: AppTokens.textMuted,
                      ),
                    ),
                    const SizedBox(height: AppTokens.lg),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: AppTokens.sm,
                      runSpacing: AppTokens.sm,
                      children: [
                        CinemaStatusPill(
                          icon: Icons.check_circle_rounded,
                          label: '$_correctCount doğru',
                          color: AppTokens.success,
                          backgroundColor:
                              AppTokens.success.withValues(alpha: .12),
                        ),
                        CinemaStatusPill(
                          icon: Icons.cancel_rounded,
                          label: '$wrongOrTimeout yanlış / süre',
                          color: AppTokens.textSecondary,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTokens.xl),
                    ShareableResultCard(
                      boundaryKey: _shareKey,
                      headline: 'Tur tamamlandı',
                      subtitle: widget.category.title,
                      myName: 'Ben',
                      myScore: _score,
                      badgeText: 'EN İYİ SERİ x$_bestStreak',
                      highlightGold: true,
                    ),
                    const SizedBox(height: AppTokens.lg),
                    OutlinedButton.icon(
                      onPressed: () => ShareableResultCard.shareCard(
                        _shareKey,
                        shareText:
                            'Frame by Frame ${widget.category.title} turunda $_score puan yaptım! 🎬',
                        context: context,
                      ),
                      icon: const Icon(Icons.ios_share_rounded),
                      label: const Text('Sonucu paylaş'),
                    ),
                    const SizedBox(height: AppTokens.sm),
                    FilledButton.icon(
                      onPressed: _restart,
                      icon: const ExcludeSemantics(
                        child: Icon(Icons.replay_rounded),
                      ),
                      label: const Text('Yeniden oyna'),
                    ),
                    const SizedBox(height: AppTokens.sm),
                    OutlinedButton(
                      onPressed: () => Navigator.of(context)
                          .popUntil((route) => route.isFirst),
                      child: const Text('Ana sayfaya dön'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
