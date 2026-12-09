import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../models/category.dart';
import '../models/match_history_entry.dart';
import '../models/quiz_question.dart';
import '../models/room_settings.dart';
import '../services/feedback_service.dart';
import '../services/local_stats_service.dart';
import '../services/profile_service.dart';
import '../services/question_service.dart';
import '../theme/app_tokens.dart';
import '../utils/game_rules.dart';
import '../widgets/cinema_widgets.dart';
import '../widgets/shareable_result_card.dart';
import 'match_review_screen.dart';

class BotGameScreen extends StatefulWidget {
  const BotGameScreen({
    super.key,
    required this.categoryId,
    this.uid,
    this.allQuestions,
    this.roomSettings = const RoomSettings(),
  });

  final String categoryId;
  final String? uid;
  final List<QuizQuestion>? allQuestions;
  final RoomSettings roomSettings;

  @override
  State<BotGameScreen> createState() => _BotGameScreenState();
}

class _BotGameScreenState extends State<BotGameScreen> {
  static const List<String> _botPersonas = <String>[
    'Sinefil Bot · AI',
    'Kubrick Bot · AI',
    'Kurosawa Bot · AI',
    'Yeşilçam Bot · AI',
  ];

  final Random _rng = Random();
  final GlobalKey _shareKey = GlobalKey();

  late String _botName;
  String _myName = 'Sen';
  List<QuizQuestion> _allPool = const [];
  List<QuizQuestion> _questions = const [];

  int _index = 0;
  int _seconds = GameRules.questionDurationSeconds;
  int _revealSeconds = GameRules.revealDurationSeconds;
  bool _isReveal = false;
  bool _finished = false;
  bool _loading = true;
  String? _error;

  int? _myChoice;
  int? _botChoice;
  int _myScore = 0;
  int _botScore = 0;
  int _myStreak = 0;
  int _bestStreak = 0;
  int _botStreak = 0;
  int _myCorrectCount = 0;
  int _lastGain = 0;

  bool _jokerUsed = false;
  Set<int> _eliminated = <int>{};

  final Map<int, int> _myAnswers = <int, int>{};
  final Map<int, int> _botAnswers = <int, int>{};
  MatchHistoryEntry? _finishedEntry;

  Timer? _roundTimer;
  Timer? _botTimer;
  Timer? _revealTimer;

  @override
  void initState() {
    super.initState();
    _botName = _botPersonas[_rng.nextInt(_botPersonas.length)];
    _loadMyName();
    _initMatch();
  }

  Future<void> _loadMyName() async {
    final uid = widget.uid;
    if (uid == null) return;
    try {
      final name = await ProfileService.loadUsername(uid);
      if (mounted) setState(() => _myName = name);
    } catch (_) {}
  }

  Future<void> _initMatch() async {
    _cancelTimers();
    try {
      final pool = widget.allQuestions ?? await QuestionService.loadQuestions();
      final selected = QuestionService.selectMatchQuestions(
        pool,
        widget.categoryId,
        count: widget.roomSettings.questionCount,
      );
      if (!mounted) return;
      setState(() {
        _allPool = pool;
        _questions = selected;
        _index = 0;
        _myChoice = null;
        _botChoice = null;
        _myScore = 0;
        _botScore = 0;
        _myStreak = 0;
        _bestStreak = 0;
        _botStreak = 0;
        _myCorrectCount = 0;
        _lastGain = 0;
        _jokerUsed = false;
        _eliminated = <int>{};
        _myAnswers.clear();
        _botAnswers.clear();
        _finishedEntry = null;
        _isReveal = false;
        _finished = false;
        _loading = false;
        _error = null;
      });
      _startQuestion();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Sorular yüklenemedi. Lütfen tekrar dene.';
      });
    }
  }

  void _cancelTimers() {
    _roundTimer?.cancel();
    _botTimer?.cancel();
    _revealTimer?.cancel();
  }

  void _startQuestion() {
    _cancelTimers();
    final question = _questions[_index];
    final duration = widget.roomSettings.questionDurationSeconds;
    setState(() {
      _seconds = duration;
      _revealSeconds = GameRules.revealDurationSeconds;
      _isReveal = false;
      _myChoice = null;
      _botChoice = null;
      _eliminated = <int>{};
      _lastGain = 0;
    });

    _scheduleBotAnswer(question, duration);

    _roundTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _isReveal) return;
      if (_seconds <= 1) {
        setState(() => _seconds = 0);
        _enterReveal();
      } else {
        setState(() => _seconds--);
        if (_seconds <= 3 && _myChoice == null) {
          FeedbackService.countdownTick();
        }
      }
    });
  }

  void _scheduleBotAnswer(QuizQuestion question, int duration) {
    final (accuracy, minSec, maxSec) = switch (question.difficulty) {
      'kolay' => (0.80, 3, 6),
      'zor' => (0.45, 5, 9),
      _ => (0.65, 4, 8),
    };
    final clampedMax = min(maxSec, max(2, duration - 1));
    final clampedMin = min(minSec, clampedMax);
    final delaySec =
        clampedMin + _rng.nextInt(max(1, clampedMax - clampedMin + 1));
    final jitterMs = _rng.nextInt(700);

    _botTimer = Timer(Duration(seconds: delaySec, milliseconds: jitterMs), () {
      if (!mounted || _isReveal || _botChoice != null) return;
      final botGetsRight = _rng.nextDouble() < accuracy;
      int chosen;
      if (botGetsRight) {
        chosen = question.correctAnswerIndex;
      } else {
        final wrongs = <int>[
          for (var i = 0; i < question.options.length; i++)
            if (i != question.correctAnswerIndex) i,
        ];
        chosen = wrongs[_rng.nextInt(wrongs.length)];
      }
      _botAnswers[_index] = chosen;
      final remaining = _seconds;
      setState(() {
        _botChoice = chosen;
        if (chosen == question.correctAnswerIndex) {
          _botStreak++;
          _botScore += GameRules.scoreForAnswer(
            correct: true,
            remainingSeconds: remaining,
            newStreak: _botStreak,
            speedBonusEnabled: widget.roomSettings.speedBonus,
          );
        } else {
          _botStreak = 0;
        }
      });
      if (_myChoice != null) {
        _enterReveal();
      }
    });
  }

  void _pickMyAnswer(int optionIndex) {
    if (_isReveal || _myChoice != null || _seconds == 0) return;
    final question = _questions[_index];
    final correct = optionIndex == question.correctAnswerIndex;
    _myAnswers[_index] = optionIndex;

    if (correct) {
      FeedbackService.correct();
    } else {
      FeedbackService.wrong();
    }

    setState(() {
      _myChoice = optionIndex;
      if (correct) {
        _myStreak++;
        if (_myStreak > _bestStreak) _bestStreak = _myStreak;
        _lastGain = GameRules.scoreForAnswer(
          correct: true,
          remainingSeconds: _seconds,
          newStreak: _myStreak,
          speedBonusEnabled: widget.roomSettings.speedBonus,
        );
        _myScore += _lastGain;
        _myCorrectCount++;
      } else {
        _myStreak = 0;
        _lastGain = 0;
      }
    });

    LocalStatsService.recordQuestionAttempt(
      questionId: question.id,
      categoryId: question.categoryId,
      correct: correct,
      currentStreak: _myStreak,
    );

    if (_botChoice != null) {
      _enterReveal();
    }
  }

  void _enterReveal() {
    if (_isReveal) return;
    _roundTimer?.cancel();
    _botTimer?.cancel();

    // If player timed out without answering, record mistake & reset streak.
    if (_myChoice == null) {
      final question = _questions[_index];
      _myStreak = 0;
      _lastGain = 0;
      FeedbackService.wrong();
      LocalStatsService.recordQuestionAttempt(
        questionId: question.id,
        categoryId: question.categoryId,
        correct: false,
      );
    }

    setState(() {
      _isReveal = true;
      _revealSeconds = GameRules.revealDurationSeconds;
    });

    _revealTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_revealSeconds <= 1) {
        _advanceQuestion();
      } else {
        setState(() => _revealSeconds--);
      }
    });
  }

  void _advanceQuestion() {
    _revealTimer?.cancel();
    if (_index >= _questions.length - 1) {
      _finishMatch();
      return;
    }
    setState(() => _index++);
    _startQuestion();
  }

  void _finishMatch() {
    _cancelTimers();
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final entry = MatchHistoryEntry(
      matchId: 'bot_$nowMs',
      opponentUid: 'ai_bot',
      opponentName: _botName,
      categoryId: widget.categoryId,
      myScore: _myScore,
      opponentScore: _botScore,
      outcome: _myScore > _botScore
          ? 'wins'
          : (_myScore == _botScore ? 'draws' : 'losses'),
      finishedAtMs: nowMs,
      questionIds: _questions.map((q) => q.id).toList(growable: false),
      myAnswers: Map<int, int>.from(_myAnswers),
      opponentAnswers: Map<int, int>.from(_botAnswers),
    );
    LocalStatsService.recordBotMatch(
      entry: entry,
      correct: _myCorrectCount,
      total: _questions.length,
      bestStreak: _bestStreak,
    );
    setState(() {
      _finishedEntry = entry;
      _finished = true;
    });
  }

  void _useJoker() {
    if (_jokerUsed || _isReveal || _myChoice != null || _seconds == 0) return;
    final question = _questions[_index];
    FeedbackService.joker();
    setState(() {
      _jokerUsed = true;
      _eliminated = GameRules.eliminateTwoWrongOptions(
        optionCount: question.options.length,
        correctIndex: question.correctAnswerIndex,
        seed: _index + 7,
      );
    });
  }

  AnswerVisualState _optionState(int idx, QuizQuestion question) {
    if (_isReveal) {
      if (idx == question.correctAnswerIndex) return AnswerVisualState.correct;
      if (_myChoice == idx) return AnswerVisualState.wrong;
      return AnswerVisualState.dimmed;
    }
    if (_myChoice == idx) return AnswerVisualState.selected;
    if (_myChoice != null) return AnswerVisualState.dimmed;
    return AnswerVisualState.idle;
  }

  @override
  void dispose() {
    _cancelTimers();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Sinefil Bot Düellosu')),
        body: const Center(
          child: CircularProgressIndicator(color: AppTokens.accent),
        ),
      );
    }
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Sinefil Bot Düellosu')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppTokens.xxl),
            child: CinemaCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_error!, textAlign: TextAlign.center),
                  const SizedBox(height: AppTokens.lg),
                  FilledButton(
                    onPressed: _initMatch,
                    child: const Text('Tekrar dene'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    if (_finished) return _buildResult();

    final question = _questions[_index];
    final isCorrect = _myChoice == question.correctAnswerIndex;
    final timedOut = _isReveal && _myChoice == null;
    final sceneLabel =
        'SAHNE ${(_index + 1).toString().padLeft(2, '0')} / ${_questions.length}';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '1V1 SİNEFİL BOT',
          style: AppTokens.mono(
            size: 13,
            weight: FontWeight.w800,
            color: AppTokens.textPrimary,
            letterSpacing: 1.6,
          ),
        ),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppTokens.lg),
            child: Center(
              child: CinemaStatusPill(
                label: _isReveal ? 'GEÇİŞ' : 'AI 1V1',
                color: _isReveal ? AppTokens.gold : AppTokens.accent,
                backgroundColor: (_isReveal ? AppTokens.gold : AppTokens.accent)
                    .withValues(alpha: .14),
                useMono: true,
              ),
            ),
          ),
        ],
      ),
      body: CinemaSpotlightBackdrop(
        glowColor: _isReveal ? AppTokens.gold : AppTokens.accent,
        intensity: 0.16,
        child: SafeArea(
          top: false,
          child: CinemaResponsiveBody(
            builder: (context, padding) => ListView(
              padding: padding,
              children: [
                _BotVsHud(
                  myName: _myName,
                  myScore: _myScore,
                  myAnswered: _myChoice != null,
                  botName: _botName,
                  botScore: _botScore,
                  botAnswered: _botChoice != null,
                  seconds: _isReveal ? _revealSeconds : _seconds,
                  totalSeconds: _isReveal
                      ? GameRules.revealDurationSeconds
                      : widget.roomSettings.questionDurationSeconds,
                  timerColor: _isReveal
                      ? AppTokens.gold
                      : _seconds <= 5
                          ? AppTokens.accent
                          : AppTokens.textPrimary,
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
                      const CinemaFilmStripBar(color: AppTokens.borderStrong),
                      const SizedBox(height: AppTokens.md),
                      Wrap(
                        spacing: AppTokens.sm,
                        runSpacing: AppTokens.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            sceneLabel,
                            style: AppTokens.mono(
                              size: 11,
                              color: AppTokens.accent,
                              letterSpacing: 1.5,
                            ),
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
                const SizedBox(height: AppTokens.md),
                Wrap(
                  spacing: AppTokens.sm,
                  runSpacing: AppTokens.sm,
                  alignment: WrapAlignment.center,
                  children: [
                    if (_myStreak >= 2)
                      CinemaStatusPill(
                        icon: Icons.local_fire_department_rounded,
                        label: 'SERİ x$_myStreak',
                        color: AppTokens.gold,
                        backgroundColor: AppTokens.gold.withValues(alpha: .14),
                        useMono: true,
                      ),
                    if (widget.roomSettings.speedBonus)
                      const CinemaStatusPill(
                        icon: Icons.bolt_rounded,
                        label: 'HIZ BONUSU',
                        color: AppTokens.textSecondary,
                        useMono: true,
                      ),
                    OutlinedButton.icon(
                      onPressed: (_jokerUsed ||
                              _isReveal ||
                              _myChoice != null ||
                              _seconds == 0)
                          ? null
                          : _useJoker,
                      icon: const Icon(Icons.filter_2_rounded, size: 18),
                      label:
                          Text(_jokerUsed ? '50/50 kullanıldı' : '50/50 Joker'),
                    ),
                  ],
                ),
                const SizedBox(height: AppTokens.md),
                ...List.generate(
                  question.options.length,
                  (i) {
                    final hidden = _eliminated.contains(i) && !_isReveal;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppTokens.md),
                      child: Opacity(
                        opacity: hidden ? 0.28 : 1,
                        child: CinemaAnswerOption(
                          index: i,
                          label: question.options[i],
                          state: hidden
                              ? AnswerVisualState.dimmed
                              : _optionState(i, question),
                          onTap: (hidden ||
                                  _myChoice != null ||
                                  _seconds == 0 ||
                                  _isReveal)
                              ? null
                              : () => _pickMyAnswer(i),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppTokens.sm),
                if (_isReveal)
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
                        const SizedBox(height: AppTokens.md),
                        OutlinedButton.icon(
                          onPressed: _advanceQuestion,
                          icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                          label: Text(
                            _index >= _questions.length - 1
                                ? 'Sonucu gör'
                                : 'Sonraki soru ($_revealSeconds sn)',
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Text(
                    _myChoice != null
                        ? (_botChoice != null
                            ? 'İkiniz de cevapladınız.'
                            : 'Cevabın alındı · $_botName düşünüyor…')
                        : (_botChoice != null
                            ? '$_botName cevapladı! Sıra sende.'
                            : 'Hızlı doğru cevap ekstra puan kazandırır.'),
                    textAlign: TextAlign.center,
                    style: AppTokens.serifItalic(
                      size: 14,
                      color: AppTokens.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildResult() {
    final won = _myScore > _botScore;
    final draw = _myScore == _botScore;
    final title = draw ? 'Berabere!' : (won ? 'Kazandın!' : 'Bot önde bitirdi');
    final categoryTitle = CinemaCategory.byId(widget.categoryId).title;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Maç sonucu'),
        automaticallyImplyLeading: false,
      ),
      body: CinemaSpotlightBackdrop(
        glowColor: won ? AppTokens.gold : AppTokens.accent,
        intensity: 0.24,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppTokens.xxl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: CinemaCard(
                padding: const EdgeInsets.all(AppTokens.xxl),
                borderColor: won
                    ? AppTokens.gold.withValues(alpha: .48)
                    : AppTokens.borderStrong,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ShareableResultCard(
                      boundaryKey: _shareKey,
                      headline: title,
                      subtitle: '$categoryTitle · 1v1 Bot Düellosu',
                      myName: _myName,
                      myScore: _myScore,
                      opponentName: _botName,
                      opponentScore: _botScore,
                      badgeText: won
                          ? 'BOT AVCISI'
                          : (draw ? 'BERABERE' : 'AI DÜELLO'),
                      highlightGold: won,
                    ),
                    const SizedBox(height: AppTokens.lg),
                    OutlinedButton.icon(
                      onPressed: () => ShareableResultCard.shareCard(
                        _shareKey,
                        shareText:
                            'Frame by Frame: $_myName $_myScore - $_botScore $_botName ($categoryTitle) 🎬',
                        context: context,
                      ),
                      icon: const Icon(Icons.ios_share_rounded),
                      label: const Text('Sonucu paylaş'),
                    ),
                    const SizedBox(height: AppTokens.sm),
                    if (_finishedEntry != null) ...[
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => MatchReviewScreen(
                                entry: _finishedEntry!,
                                myName: _myName,
                                preloadedQuestions: _allPool,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.fact_check_rounded),
                        label: const Text('Soruları incele'),
                      ),
                      const SizedBox(height: AppTokens.sm),
                    ],
                    FilledButton.icon(
                      onPressed: _initMatch,
                      icon: const Icon(Icons.replay_rounded),
                      label: const Text('Bot ile rövanş'),
                    ),
                    const SizedBox(height: AppTokens.sm),
                    TextButton(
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

class _BotVsHud extends StatelessWidget {
  const _BotVsHud({
    required this.myName,
    required this.myScore,
    required this.myAnswered,
    required this.botName,
    required this.botScore,
    required this.botAnswered,
    required this.seconds,
    required this.totalSeconds,
    required this.timerColor,
  });

  final String myName;
  final int myScore;
  final bool myAnswered;
  final String botName;
  final int botScore;
  final bool botAnswered;
  final int seconds;
  final int totalSeconds;
  final Color timerColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _BotHudPill(
            name: myName,
            score: myScore,
            answered: myAnswered,
            alignRight: false,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppTokens.sm),
          child: CinemaCircularTimer(
            seconds: seconds,
            totalSeconds: totalSeconds,
            color: timerColor,
            size: 56,
          ),
        ),
        Expanded(
          child: _BotHudPill(
            name: botName,
            score: botScore,
            answered: botAnswered,
            alignRight: true,
          ),
        ),
      ],
    );
  }
}

class _BotHudPill extends StatelessWidget {
  const _BotHudPill({
    required this.name,
    required this.score,
    required this.answered,
    required this.alignRight,
  });

  final String name;
  final int score;
  final bool answered;
  final bool alignRight;

  @override
  Widget build(BuildContext context) {
    return CinemaCard(
      semanticsLabel:
          '$name: $score puan, ${answered ? 'cevapladı' : 'düşünüyor'}',
      borderColor: answered
          ? AppTokens.success.withValues(alpha: .48)
          : AppTokens.border,
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.md,
        vertical: AppTokens.sm,
      ),
      child: Column(
        crossAxisAlignment:
            alignRight ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment:
                alignRight ? MainAxisAlignment.end : MainAxisAlignment.start,
            children: [
              if (!alignRight) ...[
                ExcludeSemantics(
                  child: Icon(
                    answered
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 14,
                    color: answered ? AppTokens.success : AppTokens.textMuted,
                  ),
                ),
                const SizedBox(width: 4),
              ],
              Flexible(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTokens.textSecondary,
                  ),
                ),
              ),
              if (alignRight) ...[
                const SizedBox(width: 4),
                ExcludeSemantics(
                  child: Icon(
                    answered
                        ? Icons.check_circle_rounded
                        : Icons.smart_toy_outlined,
                    size: 14,
                    color: answered ? AppTokens.success : AppTokens.gold,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 2),
          Text(
            '$score',
            style: AppTokens.mono(
              size: 18,
              weight: FontWeight.w800,
              color: AppTokens.textPrimary,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}
