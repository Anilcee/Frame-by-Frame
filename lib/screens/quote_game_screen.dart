import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/category.dart';
import '../models/quote_item.dart';
import '../services/feedback_service.dart';
import '../services/local_stats_service.dart';
import '../services/question_service.dart';
import '../theme/app_tokens.dart';
import '../utils/game_rules.dart';
import '../widgets/cinema_widgets.dart';
import '../widgets/shareable_result_card.dart';

class QuoteGameScreen extends StatefulWidget {
  const QuoteGameScreen({
    super.key,
    this.initialRegion = 'all',
  });

  final String initialRegion;

  @override
  State<QuoteGameScreen> createState() => _QuoteGameScreenState();
}

class _QuoteGameScreenState extends State<QuoteGameScreen> {
  static const int _roundCount = 10;
  static const int _roundDurationSeconds = 20;
  static const int _basePoints = 150;
  static const int _hintPenalty = 30;
  static const Color _modeAccent = Color(0xFF2DD4BF);

  List<QuoteItem> _allQuotes = const [];
  List<QuoteItem> _roundQuotes = const [];
  String _region = 'all';
  int _index = 0;
  int? _selectedOption;
  bool _revealed = false;
  bool _characterHintUsed = false;
  bool _directorHintUsed = false;
  bool _jokerUsed = false;
  Set<int> _eliminated = <int>{};

  int _score = 0;
  int _correctCount = 0;
  int _streak = 0;
  int _bestStreak = 0;
  int _lastGain = 0;
  int _seconds = _roundDurationSeconds;
  bool _loading = true;
  bool _runRecorded = false;
  String? _error;
  Timer? _timer;
  final GlobalKey _shareKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _region = widget.initialRegion;
    _load();
  }

  Future<void> _load() async {
    try {
      final quotes = await QuestionService.loadQuotes();
      if (!mounted) return;
      _allQuotes = quotes;
      _startNewRound(_region);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Replik havuzu yüklenemedi. Lütfen tekrar dene.';
      });
    }
  }

  void _startNewRound(String region) {
    _timer?.cancel();
    final selected = QuestionService.selectQuoteRound(
      _allQuotes,
      region: region,
      count: _roundCount,
    );
    setState(() {
      _region = region;
      _roundQuotes = selected;
      _index = 0;
      _selectedOption = null;
      _revealed = false;
      _characterHintUsed = false;
      _directorHintUsed = false;
      _jokerUsed = false;
      _eliminated = <int>{};
      _score = 0;
      _correctCount = 0;
      _streak = 0;
      _bestStreak = 0;
      _lastGain = 0;
      _seconds = _roundDurationSeconds;
      _loading = false;
      _runRecorded = false;
      _error = null;
    });
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _seconds = _roundDurationSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _revealed) return;
      if (_seconds <= 1) {
        _timer?.cancel();
        final timedOut = _roundQuotes[_index];
        FeedbackService.wrong();
        LocalStatsService.recordQuestionAttempt(
          questionId: timedOut.id,
          categoryId: CinemaCategory.quotesId,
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

  int get _currentBaseReward {
    var base = _basePoints;
    if (_characterHintUsed) base -= _hintPenalty;
    if (_directorHintUsed) base -= _hintPenalty;
    return base.clamp(60, _basePoints);
  }

  void _answer(int optionIndex) {
    if (_revealed || _seconds == 0) return;
    _timer?.cancel();
    final current = _roundQuotes[_index];
    final correct = optionIndex == current.correctAnswerIndex;
    if (correct) {
      FeedbackService.correct();
    } else {
      FeedbackService.wrong();
    }
    setState(() {
      _selectedOption = optionIndex;
      _revealed = true;
      if (correct) {
        _streak++;
        if (_streak > _bestStreak) _bestStreak = _streak;
        final speedBonus = _seconds * 5;
        final comboBonus = GameRules.comboBonusForStreak(_streak);
        _lastGain = _currentBaseReward + speedBonus + comboBonus;
        _score += _lastGain;
        _correctCount++;
      } else {
        _streak = 0;
        _lastGain = 0;
      }
    });
    LocalStatsService.recordQuestionAttempt(
      questionId: current.id,
      categoryId: CinemaCategory.quotesId,
      correct: correct,
      currentStreak: _streak,
    );
  }

  void _useJoker() {
    if (_jokerUsed || _revealed || _seconds == 0) return;
    final current = _roundQuotes[_index];
    FeedbackService.joker();
    setState(() {
      _jokerUsed = true;
      _eliminated = GameRules.eliminateTwoWrongOptions(
        optionCount: current.options.length,
        correctIndex: current.correctAnswerIndex,
        seed: _index + current.year,
      );
    });
  }

  void _next() {
    if (_index >= _roundQuotes.length - 1) {
      if (!_runRecorded) {
        _runRecorded = true;
        LocalStatsService.recordQuoteRun(
          regionTitle: _regionTitle,
          score: _score,
          correct: _correctCount,
          total: _roundQuotes.length,
          bestStreak: _bestStreak,
        );
      }
      setState(() => _index++);
      return;
    }
    setState(() {
      _index++;
      _selectedOption = null;
      _revealed = false;
      _characterHintUsed = false;
      _directorHintUsed = false;
      _eliminated = <int>{};
    });
    _startTimer();
  }

  AnswerVisualState _optionState(int idx, QuoteItem item) {
    if (!_revealed) {
      return _selectedOption == idx
          ? AnswerVisualState.selected
          : AnswerVisualState.idle;
    }
    if (idx == item.correctAnswerIndex) return AnswerVisualState.correct;
    if (_selectedOption == idx) return AnswerVisualState.wrong;
    return AnswerVisualState.dimmed;
  }

  String get _regionTitle => switch (_region) {
        'turkish' => 'Türk Sineması',
        'world' => 'Dünya Sineması',
        _ => 'Karışık Replikler',
      };

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Replikten film bil')),
        body: const Center(
          child: CircularProgressIndicator(color: _modeAccent),
        ),
      );
    }
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Replikten film bil')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppTokens.xxl),
            child: CinemaCard(
              padding: const EdgeInsets.all(AppTokens.xxl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_error!, textAlign: TextAlign.center),
                  const SizedBox(height: AppTokens.lg),
                  FilledButton(
                    onPressed: _load,
                    child: const Text('Tekrar dene'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    if (_index >= _roundQuotes.length) {
      return _buildResult();
    }

    final item = _roundQuotes[_index];
    final lastQuote = _index == _roundQuotes.length - 1;
    final isCorrect = _selectedOption == item.correctAnswerIndex;
    final timedOut = _revealed && _selectedOption == null;
    final roundLabel =
        'REPLİK ${(_index + 1).toString().padLeft(2, '0')} / ${_roundQuotes.length}';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'REPLİKTEN FİLM BİL',
          style: AppTokens.mono(
            size: 13,
            weight: FontWeight.w800,
            color: AppTokens.textPrimary,
            letterSpacing: 1.6,
          ),
        ),
      ),
      body: CinemaSpotlightBackdrop(
        glowColor: _modeAccent,
        intensity: 0.16,
        child: SafeArea(
          top: false,
          child: CinemaResponsiveBody(
            builder: (context, padding) => ListView(
              padding: padding,
              children: [
                _RegionFilterRow(
                  selected: _region,
                  onSelect: (nextRegion) {
                    if (nextRegion != _region) {
                      _startNewRound(nextRegion);
                    }
                  },
                ),
                const SizedBox(height: AppTokens.lg),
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
                                label: item.region == 'turkish'
                                    ? 'TÜRK SİNEMASI'
                                    : 'DÜNYA SİNEMASI',
                                color: _modeAccent,
                                backgroundColor:
                                    _modeAccent.withValues(alpha: .14),
                                useMono: true,
                              ),
                              if (_streak >= 2)
                                CinemaStatusPill(
                                  icon: Icons.local_fire_department_rounded,
                                  label: 'SERİ x$_streak',
                                  color: AppTokens.gold,
                                  backgroundColor:
                                      AppTokens.gold.withValues(alpha: .14),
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
                      totalSeconds: _roundDurationSeconds,
                      color:
                          _seconds <= 5 ? AppTokens.accent : AppTokens.textPrimary,
                      size: 56,
                    ),
                  ],
                ),
                const SizedBox(height: AppTokens.lg),
                _QuoteScreenplayCard(
                  roundLabel: roundLabel,
                  quote: item.quote,
                  potentialBase: _currentBaseReward,
                  characterHint: _characterHintUsed ? item.character : null,
                  directorHint: _directorHintUsed
                      ? '${item.director} · ${item.year}'
                      : null,
                ),
                const SizedBox(height: AppTokens.md),
                Wrap(
                  spacing: AppTokens.sm,
                  runSpacing: AppTokens.sm,
                  alignment: WrapAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: (_characterHintUsed || _revealed || _seconds == 0)
                          ? null
                          : () => setState(() => _characterHintUsed = true),
                      icon: const Icon(Icons.person_search_rounded, size: 18),
                      label: Text(
                        _characterHintUsed ? 'Karakter açık' : 'Karakter (-$_hintPenalty)',
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: (_directorHintUsed || _revealed || _seconds == 0)
                          ? null
                          : () => setState(() => _directorHintUsed = true),
                      icon: const Icon(Icons.movie_creation_outlined, size: 18),
                      label: Text(
                        _directorHintUsed
                            ? 'Yönetmen açık'
                            : 'Yönetmen & Yıl (-$_hintPenalty)',
                      ),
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
                const SizedBox(height: AppTokens.lg),
                ...List.generate(
                  item.options.length,
                  (idx) {
                    final hidden = _eliminated.contains(idx) && !_revealed;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppTokens.md),
                      child: Opacity(
                        opacity: hidden ? 0.28 : 1,
                        child: CinemaAnswerOption(
                          index: idx,
                          label: item.options[idx],
                          state: hidden
                              ? AnswerVisualState.dimmed
                              : _optionState(idx, item),
                          onTap: (hidden || _revealed || _seconds == 0)
                              ? null
                              : () => _answer(idx),
                        ),
                      ),
                    );
                  },
                ),
                if (_revealed) ...[
                  const SizedBox(height: AppTokens.sm),
                  _QuoteRevealCard(
                    item: item,
                    isCorrect: isCorrect,
                    timedOut: timedOut,
                    lastGain: _lastGain,
                    lastQuote: lastQuote,
                    onNext: _next,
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
    final wrongOrTimeout = _roundQuotes.length - _correctCount;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Replik turu sonucu'),
        automaticallyImplyLeading: false,
      ),
      body: CinemaSpotlightBackdrop(
        glowColor: _modeAccent,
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
                          Icons.format_quote_rounded,
                          size: 64,
                          color: _modeAccent,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppTokens.md),
                    Text(
                      'SENARYO TAMAMLANDI',
                      textAlign: TextAlign.center,
                      style: AppTokens.mono(
                        size: 11,
                        color: _modeAccent,
                        letterSpacing: 2.0,
                      ),
                    ),
                    const SizedBox(height: AppTokens.xs),
                    const Text(
                      'Replik avcısı!',
                      textAlign: TextAlign.center,
                      style:
                          TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: AppTokens.xs),
                    Text(
                      _regionTitle,
                      textAlign: TextAlign.center,
                      style: AppTokens.serifItalic(size: 14),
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
                      headline: 'Replikten Film Bil',
                      subtitle: '$_regionTitle · $_correctCount/${_roundQuotes.length} doğru',
                      myName: 'Ben',
                      myScore: _score,
                      badgeText: _bestStreak >= 2
                          ? 'EN İYİ SERİ x$_bestStreak'
                          : 'REPLİK MODU',
                      highlightGold: _correctCount >= 7,
                    ),
                    const SizedBox(height: AppTokens.lg),
                    OutlinedButton.icon(
                      onPressed: () => ShareableResultCard.shareCard(
                        _shareKey,
                        shareText:
                            'Frame by Frame Replikten Film Bil ($_regionTitle) modunda $_score puan ($_correctCount/${_roundQuotes.length}) yaptım! 🎬',
                        context: context,
                      ),
                      icon: const Icon(Icons.ios_share_rounded),
                      label: const Text('Sonucu paylaş'),
                    ),
                    const SizedBox(height: AppTokens.sm),
                    FilledButton.icon(
                      onPressed: () => _startNewRound(_region),
                      icon: const ExcludeSemantics(
                        child: Icon(Icons.replay_rounded),
                      ),
                      label: const Text('Yeniden oyna'),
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

class _RegionFilterRow extends StatelessWidget {
  const _RegionFilterRow({
    required this.selected,
    required this.onSelect,
  });

  final String selected;
  final ValueChanged<String> onSelect;

  static const _options = <(String, String)>[
    ('all', 'Karışık'),
    ('turkish', 'Türk Sineması'),
    ('world', 'Dünya Sineması'),
  ];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppTokens.sm,
      runSpacing: AppTokens.sm,
      children: _options.map((option) {
        final isSelected = option.$1 == selected;
        return ChoiceChip(
          label: Text(option.$2),
          selected: isSelected,
          onSelected: (_) => onSelect(option.$1),
        );
      }).toList(),
    );
  }
}

class _QuoteScreenplayCard extends StatelessWidget {
  const _QuoteScreenplayCard({
    required this.roundLabel,
    required this.quote,
    required this.potentialBase,
    this.characterHint,
    this.directorHint,
  });

  final String roundLabel;
  final String quote;
  final int potentialBase;
  final String? characterHint;
  final String? directorHint;

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFF2DD4BF);
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppTokens.xl,
        AppTokens.md,
        AppTokens.xl,
        AppTokens.xl,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF151922), AppTokens.surfaceElevated],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppTokens.radiusXl),
        border: Border.all(color: accent.withValues(alpha: .36)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const CinemaFilmStripBar(color: accent),
          const SizedBox(height: AppTokens.md),
          Wrap(
            spacing: AppTokens.sm,
            runSpacing: AppTokens.xs,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                roundLabel,
                style: AppTokens.mono(
                  size: 11,
                  color: accent,
                  letterSpacing: 1.5,
                ),
              ),
              CinemaStatusPill(
                label: 'TABAN +${potentialBase}P',
                color: AppTokens.gold,
                backgroundColor: AppTokens.gold.withValues(alpha: .12),
                useMono: true,
              ),
            ],
          ),
          const SizedBox(height: AppTokens.lg),
          ExcludeSemantics(
            child: Icon(
              Icons.format_quote_rounded,
              size: 30,
              color: accent.withValues(alpha: .55),
            ),
          ),
          const SizedBox(height: AppTokens.xs),
          Text(
            '“$quote”',
            style: AppTokens.serifItalic(
              size: 21,
              color: AppTokens.textPrimary,
            ).copyWith(height: 1.38),
          ),
          if (characterHint != null || directorHint != null) ...[
            const SizedBox(height: AppTokens.lg),
            Wrap(
              spacing: AppTokens.sm,
              runSpacing: AppTokens.sm,
              children: [
                if (characterHint != null)
                  CinemaStatusPill(
                    icon: Icons.person_rounded,
                    label: 'Karakter: $characterHint',
                    color: AppTokens.textPrimary,
                    backgroundColor: AppTokens.bg.withValues(alpha: .72),
                  ),
                if (directorHint != null)
                  CinemaStatusPill(
                    icon: Icons.movie_creation_rounded,
                    label: directorHint!,
                    color: AppTokens.textPrimary,
                    backgroundColor: AppTokens.bg.withValues(alpha: .72),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _QuoteRevealCard extends StatelessWidget {
  const _QuoteRevealCard({
    required this.item,
    required this.isCorrect,
    required this.timedOut,
    required this.lastGain,
    required this.lastQuote,
    required this.onNext,
  });

  final QuoteItem item;
  final bool isCorrect;
  final bool timedOut;
  final int lastGain;
  final bool lastQuote;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final color = timedOut
        ? AppTokens.warning
        : isCorrect
            ? AppTokens.success
            : AppTokens.accent;
    final icon = timedOut
        ? Icons.timer_off_rounded
        : isCorrect
            ? Icons.check_circle_rounded
            : Icons.cancel_rounded;
    final title = timedOut
        ? 'Süre doldu'
        : isCorrect
            ? 'Doğru! +$lastGain puan'
            : 'Yanlış · Doğrusu: ${item.movie}';

    return CinemaCard(
      backgroundColor: AppTokens.surfaceElevated,
      borderColor: color.withValues(alpha: .42),
      padding: const EdgeInsets.all(AppTokens.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ExcludeSemantics(child: Icon(icon, size: 18, color: color)),
              const SizedBox(width: AppTokens.sm),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(fontWeight: FontWeight.w800, color: color),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.sm),
          Text(
            '${item.movie} (${item.year}) · ${item.character} · Yön: ${item.director}',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: AppTokens.textPrimary,
            ),
          ),
          if (item.originalQuote != null && item.originalQuote!.isNotEmpty) ...[
            const SizedBox(height: AppTokens.xs),
            Text(
              'Orijinal: “${item.originalQuote!}”',
              style: AppTokens.mono(
                size: 11,
                color: AppTokens.textSecondary,
                letterSpacing: 0.2,
              ),
            ),
          ],
          const SizedBox(height: AppTokens.sm),
          Text(
            item.explanation,
            style: AppTokens.serifItalic(
              size: 14,
              color: AppTokens.textSecondary,
            ),
          ),
          const SizedBox(height: AppTokens.lg),
          FilledButton.icon(
            onPressed: onNext,
            icon: ExcludeSemantics(
              child: Icon(
                lastQuote ? Icons.flag_rounded : Icons.arrow_forward_rounded,
              ),
            ),
            label: Text(lastQuote ? 'Sonucu gör' : 'Sonraki replik'),
          ),
        ],
      ),
    );
  }
}
