import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/match_history_entry.dart';
import '../models/quiz_question.dart';
import '../models/room_settings.dart';
import '../services/feedback_service.dart';
import '../services/firebase_service.dart';
import '../services/game_service.dart';
import '../services/local_stats_service.dart';
import '../services/profile_service.dart';
import '../theme/app_tokens.dart';
import '../utils/game_rules.dart';
import '../widgets/cinema_widgets.dart';
import '../widgets/shareable_result_card.dart';
import 'match_review_screen.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.roomId,
    required this.uid,
    required this.questions,
  });

  final String roomId;
  final String uid;
  final List<QuizQuestion> questions;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  late final GameService _game;
  StreamSubscription<Map<String, dynamic>?>? _subscription;
  Map<String, dynamic>? _room;
  int? _selectedAnswer;
  int _seconds = GameRules.questionDurationSeconds;
  int _revealSeconds = GameRules.revealDurationSeconds;
  Timer? _ticker;
  bool _resultWritten = false;
  bool _abandoning = false;
  int? _opponentDisconnectedAtMs;
  int _disconnectRemaining = GameRules.disconnectGraceSeconds;
  Object? _loadingError;
  String _myName = 'Sen';
  String _opponentName = 'Rakip';
  String? _loadedOpponentUid;
  bool _jokerUsed = false;
  int? _jokerQuestionIndex;
  Set<int> _eliminated = <int>{};
  final GlobalKey _shareKey = GlobalKey();
  bool _rematchNavigated = false;
  bool _rematchRequested = false;

  RoomSettings get _settings => RoomSettings.fromMap(_room?['settings']);

  void _useJoker(QuizQuestion question, int questionIndex) {
    if (_jokerUsed) return;
    FeedbackService.joker();
    setState(() {
      _jokerUsed = true;
      _jokerQuestionIndex = questionIndex;
      _eliminated = GameRules.eliminateTwoWrongOptions(
        optionCount: question.options.length,
        correctIndex: question.correctAnswerIndex,
        seed: questionIndex,
      );
    });
  }

  MatchHistoryEntry? _buildEntry(Map<String, dynamic> value) {
    final hostUid = value['hostUid']?.toString();
    final opponentUid = (hostUid == widget.uid
            ? value['opponentUid']
            : value['hostUid'])
        ?.toString();
    if (opponentUid == null) return null;
    final scores = value['scores'] as Map? ?? const {};
    final mine = (scores[widget.uid] as num?)?.toInt() ?? 0;
    final theirs = (scores[opponentUid] as num?)?.toInt() ?? 0;
    final ids = (value['questionIds'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        <String>[];
    final myAnswers = <int, int>{};
    final theirAnswers = <int, int>{};
    for (var i = 0; i < ids.length; i++) {
      final map = GameRules.answersForQuestion(value['answers'], i);
      final m = (map[widget.uid] as Map?)?['answerIndex'] as num?;
      final t = (map[opponentUid] as Map?)?['answerIndex'] as num?;
      if (m != null) myAnswers[i] = m.toInt();
      if (t != null) theirAnswers[i] = t.toInt();
    }
    return MatchHistoryEntry(
      matchId: widget.roomId,
      opponentUid: opponentUid,
      opponentName: _opponentName,
      categoryId: value['categoryId']?.toString() ?? 'general',
      myScore: mine,
      opponentScore: theirs,
      outcome: mine > theirs ? 'wins' : (mine == theirs ? 'draws' : 'losses'),
      finishedAtMs: DateTime.now().millisecondsSinceEpoch,
      questionIds: ids,
      myAnswers: myAnswers,
      opponentAnswers: theirAnswers,
    );
  }

  Future<void> _requestRematch() async {
    setState(() => _rematchRequested = true);
    try {
      await _game.voteRematch(widget.roomId);
    } catch (_) {
      if (mounted) {
        setState(() => _rematchRequested = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Rövanş isteği gönderilemedi.')),
        );
      }
    }
  }

  void _handleRematch(Map<String, dynamic> updated) {
    if (updated['hostUid'] == widget.uid) {
      _game.createRematchIfHostReady(widget.roomId, updated).catchError((_) {});
    }
    final next = updated['rematchRoomId'];
    if (next is String && next.isNotEmpty && !_rematchNavigated) {
      _rematchNavigated = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => GameScreen(
              roomId: next,
              uid: widget.uid,
              questions: widget.questions,
            ),
          ),
        );
      });
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _game = GameService(uid: widget.uid);
    _loadMyName();
    _connect();
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) => _tick());
  }

  Future<void> _loadMyName() async {
    try {
      final name = await ProfileService.loadUsername(widget.uid);
      if (mounted) setState(() => _myName = name);
    } catch (_) {}
  }

  Future<void> _loadOpponentName(String opponentUid) async {
    if (_loadedOpponentUid == opponentUid) return;
    _loadedOpponentUid = opponentUid;
    try {
      final name = await ProfileService.loadUsername(opponentUid);
      if (mounted) setState(() => _opponentName = name);
    } catch (_) {}
  }

  Future<void> _connect() async {
    try {
      await _game.setPresence(widget.roomId, true);
      _subscription = _game.watchRoom(widget.roomId).listen(
        (updated) {
          if (updated == null || !mounted) return;
          final oldIndex = (_room?['currentQuestionIndex'] as num?)?.toInt();
          final newIndex = (updated['currentQuestionIndex'] as num?)?.toInt();

          setState(() {
            _room = updated;
            if (oldIndex != newIndex) {
              _selectedAnswer = null;
              _seconds = RoomSettings.fromMap(updated['settings'])
                  .questionDurationSeconds;
              _revealSeconds = GameRules.revealDurationSeconds;
            }
          });

          final opponentUid = updated['hostUid'] == widget.uid
              ? updated['opponentUid'] as String?
              : updated['hostUid'] as String?;
          if (opponentUid != null) {
            _loadOpponentName(opponentUid);
          }

          final status = updated['status'];
          if (status == 'finished') {
            _recordResult(updated);
            _handleRematch(updated);
          } else if (status == 'waiting' &&
              updated['opponentUid'] != null &&
              updated['hostUid'] == widget.uid) {
            _startIfHost(updated);
          } else if (status == 'playing' && updated['hostUid'] == widget.uid) {
            _game.syncHostProgress(widget.roomId, updated).catchError((_) {});
          }
        },
        onError: (Object error) {
          if (mounted) setState(() => _loadingError = error);
        },
      );
    } catch (error) {
      if (mounted) setState(() => _loadingError = error);
    }
  }

  Future<void> _startIfHost(Map<String, dynamic> value) async {
    final category = value['categoryId'] as String?;
    if (category == null || value['status'] != 'waiting') return;
    try {
      await _game.startMatch(
        roomId: widget.roomId,
        categoryId: category,
        questions: widget.questions,
      );
    } catch (error) {
      if (mounted) setState(() => _loadingError = error);
    }
  }

  void _tick() {
    final current = _room;
    if (current == null || current['status'] != 'playing') return;

    final nowMs = FirebaseService.serverNowMs;
    final phase = current['questionPhase'] as String? ?? 'answering';

    if (phase == 'answering') {
      final startedAt = (current['questionStartedAt'] as num?)?.toInt();
      if (startedAt != null) {
        final remaining = GameRules.calculateRemainingSeconds(
          startedAtMs: startedAt,
          serverNowMs: nowMs,
          durationSeconds: _settings.questionDurationSeconds,
        );
        if (_seconds != remaining && mounted) {
          setState(() => _seconds = remaining);
          if (remaining <= 3 && remaining > 0 && _selectedAnswer == null) {
            FeedbackService.countdownTick();
          }
        }
      }
    } else if (phase == 'reveal') {
      final revealStartedAt = (current['revealStartedAt'] as num?)?.toInt();
      if (revealStartedAt != null) {
        final remaining = GameRules.calculateRemainingSeconds(
          startedAtMs: revealStartedAt,
          serverNowMs: nowMs,
          durationSeconds: GameRules.revealDurationSeconds,
        );
        if (_revealSeconds != remaining && mounted) {
          setState(() => _revealSeconds = remaining);
        }
      }
    }

    if (current['hostUid'] == widget.uid) {
      _game.syncHostProgress(widget.roomId, current).catchError((_) {});
    }

    final opponentUid = current['hostUid'] == widget.uid
        ? current['opponentUid'] as String?
        : current['hostUid'] as String?;
    if (opponentUid != null) {
      final players = current['players'] as Map? ?? const {};
      final opponentConnected = players[opponentUid] is Map &&
          players[opponentUid]['connected'] == true;
      if (!opponentConnected) {
        _opponentDisconnectedAtMs ??= nowMs;
        final graceLeft = GameRules.calculateRemainingSeconds(
          startedAtMs: _opponentDisconnectedAtMs!,
          serverNowMs: nowMs,
          durationSeconds: GameRules.disconnectGraceSeconds,
        );
        if (_disconnectRemaining != graceLeft && mounted) {
          setState(() => _disconnectRemaining = graceLeft);
        }
        if (graceLeft == 0 && !_abandoning) {
          _abandoning = true;
          _game.abandonOnDisconnect(widget.roomId, opponentUid).catchError((_) {
            _abandoning = false;
          });
        }
      } else if (_opponentDisconnectedAtMs != null) {
        setState(() {
          _opponentDisconnectedAtMs = null;
          _disconnectRemaining = GameRules.disconnectGraceSeconds;
        });
      }
    }
  }

  Future<void> _answer(
    int index,
    QuizQuestion question,
    int questionIndex,
  ) async {
    if (_selectedAnswer != null) return;
    final correct = index == question.correctAnswerIndex;
    if (correct) {
      FeedbackService.correct();
    } else {
      FeedbackService.wrong();
    }
    setState(() => _selectedAnswer = index);
    LocalStatsService.recordQuestionAttempt(
      questionId: question.id,
      categoryId: question.categoryId,
      correct: correct,
    );
    try {
      await _game.submitAnswer(
        roomId: widget.roomId,
        questionIndex: questionIndex,
        answerIndex: index,
        question: question,
      );
    } catch (_) {
      if (mounted) {
        setState(() => _selectedAnswer = null);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cevap gönderilemedi. Bağlantını kontrol et.'),
          ),
        );
      }
    }
  }

  Future<void> _recordResult(Map<String, dynamic> value) async {
    if (_resultWritten) return;
    _resultWritten = true;
    final scores = value['scores'] as Map? ?? const {};
    final opponent =
        value['hostUid'] == widget.uid ? value['opponentUid'] : value['hostUid'];
    final myScore = (scores[widget.uid] as num?)?.toInt() ?? 0;
    final opponentScore = (scores[opponent] as num?)?.toInt() ?? 0;
    final entry = _buildEntry(value);
    var bestStreak = 0;
    if (entry != null) {
      final qById = {for (final q in widget.questions) q.id: q};
      var run = 0;
      for (var i = 0; i < entry.questionIds.length; i++) {
        final q = qById[entry.questionIds[i]];
        final ans = entry.myAnswers[i];
        if (q != null && ans == q.correctAnswerIndex) {
          run++;
          if (run > bestStreak) bestStreak = run;
        } else {
          run = 0;
          if (q != null && ans == null) {
            LocalStatsService.recordQuestionAttempt(
              questionId: q.id,
              categoryId: q.categoryId,
              correct: false,
            );
          }
        }
      }
    }
    LocalStatsService.recordLiveMatchResult(
      won: myScore > opponentScore,
      myScore: myScore,
      bestStreak: bestStreak,
    );
    try {
      await ProfileService.recordResult(
        uid: widget.uid,
        matchId: widget.roomId,
        myScore: myScore,
        opponentScore: opponentScore,
        historyEntry: entry,
      );
    } catch (_) {
      _resultWritten = false;
    }
  }

  Future<void> _confirmExit() async {
    final status = _room?['status'];
    if (status == 'finished' || status == 'abandoned') {
      Navigator.of(context).popUntil((route) => route.isFirst);
      return;
    }
    final shouldLeave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Maçtan ayrıl'),
        content: const Text(
          'Odadan ayrılırsan maç senin için sonlandırılacak. Devam etmek istiyor musun?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Kal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Ayrıl'),
          ),
        ],
      ),
    );
    if (shouldLeave != true || !mounted) return;
    try {
      await _game.setPresence(widget.roomId, false);
      if (_room?['hostUid'] == widget.uid && status == 'playing') {
        await _game.abandonOnDisconnect(widget.roomId, widget.uid);
      }
    } catch (_) {}
    if (mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final status = _room?['status'];
    if (status != 'waiting' && status != 'playing') return;
    if (state == AppLifecycleState.resumed) {
      _game.setPresence(widget.roomId, true);
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _game.setPresence(widget.roomId, false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    _subscription?.cancel();
    final status = _room?['status'];
    if (status == 'waiting' || status == 'playing') {
      _game.setPresence(widget.roomId, false);
    }
    super.dispose();
  }

  AnswerVisualState _optionState({
    required int index,
    required int correctIndex,
    required int? selectedIndex,
    required bool isReveal,
  }) {
    if (isReveal) {
      if (index == correctIndex) return AnswerVisualState.correct;
      if (selectedIndex == index) return AnswerVisualState.wrong;
      return AnswerVisualState.dimmed;
    }
    if (selectedIndex == index) return AnswerVisualState.selected;
    if (selectedIndex != null) return AnswerVisualState.dimmed;
    return AnswerVisualState.idle;
  }

  @override
  Widget build(BuildContext context) {
    final current = _room;
    if (current == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Maç')),
        body: CinemaSpotlightBackdrop(
          child: Center(
            child: _loadingError == null
                ? const CircularProgressIndicator(color: AppTokens.accent)
                : Padding(
                    padding: const EdgeInsets.all(AppTokens.xxl),
                    child: CinemaCard(
                      padding: const EdgeInsets.all(AppTokens.xxl),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Odaya bağlanılamadı: $_loadingError',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppTokens.lg),
                          FilledButton(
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
      );
    }

    if (current['status'] == 'finished') return _buildResult(current);
    if (current['status'] == 'abandoned') return _buildAbandoned();

    final opponentUid = current['hostUid'] == widget.uid
        ? current['opponentUid'] as String?
        : current['hostUid'] as String?;
    final players = current['players'] as Map? ?? const {};
    final opponentConnected = opponentUid != null &&
        players[opponentUid] is Map &&
        players[opponentUid]['connected'] == true;

    if (current['status'] == 'waiting') {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _confirmExit();
        },
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Maç hazırlanıyor'),
            leading: IconButton(
              tooltip: 'Ayrıl',
              onPressed: _confirmExit,
              icon: const Icon(Icons.close_rounded),
            ),
          ),
          body: CinemaSpotlightBackdrop(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(AppTokens.xxl),
                child: CinemaCard(
                  padding: const EdgeInsets.all(AppTokens.xxl),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(color: AppTokens.accent),
                      const SizedBox(height: AppTokens.xl),
                      Text(
                        opponentConnected
                            ? '$_opponentName bağlandı, sorular hazırlanıyor…'
                            : 'Rakip odaya bağlanıyor…',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppTokens.md),
                      CinemaStatusPill(
                        label: 'ODA ${widget.roomId}',
                        color: AppTokens.textSecondary,
                        useMono: true,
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

    final questionIndex = (current['currentQuestionIndex'] as num?)?.toInt() ?? 0;
    final ids = (current['questionIds'] as List?)?.cast<String>() ?? const [];
    if (questionIndex >= ids.length) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: AppTokens.accent),
        ),
      );
    }

    final question = widget.questions.firstWhere((q) => q.id == ids[questionIndex]);
    final phase = current['questionPhase'] as String? ?? 'answering';
    final isReveal = phase == 'reveal';

    final answersMap =
        GameRules.answersForQuestion(current['answers'], questionIndex);
    final myAnswerRecord = answersMap[widget.uid] as Map?;
    final mySavedIndex = (myAnswerRecord?['answerIndex'] as num?)?.toInt();
    final effectiveSelected = _selectedAnswer ?? mySavedIndex;
    final mineAnswered = myAnswerRecord != null;
    final theirsAnswered = opponentUid != null && answersMap[opponentUid] != null;
    final scores = current['scores'] as Map? ?? const {};
    final hostUidForStreak = current['hostUid']?.toString();
    final oppUidForStreak = current['opponentUid']?.toString();
    final myStreak = (hostUidForStreak == null || oppUidForStreak == null)
        ? 0
        : (GameRules.computeStreaks(
              hostUid: hostUidForStreak,
              opponentUid: oppUidForStreak,
              answers: current['answers'],
              throughQuestionIndex: questionIndex,
            )[widget.uid] ??
            0);

    final sceneLabel =
        'SAHNE ${(questionIndex + 1).toString().padLeft(2, '0')} / ${ids.length}';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmExit();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            'CANLI DÜELLO',
            style: AppTokens.mono(
              size: 13,
              weight: FontWeight.w800,
              color: AppTokens.textPrimary,
              letterSpacing: 1.8,
            ),
          ),
          centerTitle: true,
          leading: IconButton(
            tooltip: 'Maçtan ayrıl',
            onPressed: _confirmExit,
            icon: const Icon(Icons.close_rounded),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: AppTokens.lg),
              child: Center(
                child: CinemaStatusPill(
                  label: isReveal ? 'GEÇİŞ' : '1V1',
                  color: isReveal ? AppTokens.gold : AppTokens.accent,
                  backgroundColor: (isReveal ? AppTokens.gold : AppTokens.accent)
                      .withValues(alpha: .14),
                  useMono: true,
                ),
              ),
            ),
          ],
        ),
        body: CinemaSpotlightBackdrop(
          glowColor: isReveal ? AppTokens.gold : AppTokens.accent,
          intensity: 0.16,
          child: SafeArea(
            top: false,
            child: CinemaResponsiveBody(
              builder: (context, padding) => ListView(
                padding: padding,
                children: [
                  _BroadcastVsHud(
                    myName: _myName,
                    myScore: (scores[widget.uid] as num?)?.toInt() ?? 0,
                    myAnswered: mineAnswered,
                    opponentName: _opponentName,
                    opponentScore: opponentUid == null
                        ? 0
                        : (scores[opponentUid] as num?)?.toInt() ?? 0,
                    opponentAnswered: theirsAnswered,
                    seconds: isReveal ? _revealSeconds : _seconds,
                    totalSeconds: isReveal
                        ? GameRules.revealDurationSeconds
                        : _settings.questionDurationSeconds,
                    timerColor: isReveal
                        ? AppTokens.gold
                        : _seconds <= 5
                            ? AppTokens.accent
                            : AppTokens.textPrimary,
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
                      if (myStreak >= 2)
                        CinemaStatusPill(
                          icon: Icons.local_fire_department_rounded,
                          label: 'SERİ x$myStreak',
                          color: AppTokens.gold,
                          backgroundColor: AppTokens.gold.withValues(alpha: .14),
                          useMono: true,
                        ),
                      if (_settings.speedBonus)
                        const CinemaStatusPill(
                          icon: Icons.bolt_rounded,
                          label: 'HIZ BONUSU',
                          color: AppTokens.textSecondary,
                          useMono: true,
                        ),
                      OutlinedButton.icon(
                        onPressed: (_jokerUsed ||
                                isReveal ||
                                effectiveSelected != null ||
                                _seconds == 0)
                            ? null
                            : () => _useJoker(question, questionIndex),
                        icon: const Icon(Icons.filter_2_rounded, size: 18),
                        label: Text(_jokerUsed ? '50/50 kullanıldı' : '50/50 Joker'),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTokens.md),
                  ...List.generate(
                    question.options.length,
                    (i) {
                      final hidden = _jokerQuestionIndex == questionIndex &&
                          _eliminated.contains(i) &&
                          !isReveal;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppTokens.md),
                        child: Opacity(
                          opacity: hidden ? 0.28 : 1,
                          child: CinemaAnswerOption(
                            index: i,
                            label: question.options[i],
                            state: hidden
                                ? AnswerVisualState.dimmed
                                : _optionState(
                                    index: i,
                                    correctIndex: question.correctAnswerIndex,
                                    selectedIndex: effectiveSelected,
                                    isReveal: isReveal,
                                  ),
                            onTap: (hidden ||
                                    effectiveSelected != null ||
                                    _seconds == 0 ||
                                    isReveal)
                                ? null
                                : () => _answer(i, question, questionIndex),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: AppTokens.sm),
                  if (isReveal)
                    _buildRevealCard(
                      isCorrect:
                          effectiveSelected == question.correctAnswerIndex,
                      timedOut: effectiveSelected == null,
                      explanation: question.explanation,
                    )
                  else
                    Text(
                      mineAnswered
                          ? (theirsAnswered
                              ? 'İkiniz de cevapladınız.'
                              : 'Cevabın alındı · $_opponentName bekleniyor')
                          : 'Bir cevabı seç; her soru için tek hakkın var.',
                      textAlign: TextAlign.center,
                      style: AppTokens.serifItalic(
                        size: 14,
                        color: AppTokens.textSecondary,
                      ),
                    ),
                  if (!opponentConnected) ...[
                    const SizedBox(height: AppTokens.lg),
                    CinemaCard(
                      backgroundColor: AppTokens.warning.withValues(alpha: .10),
                      borderColor: AppTokens.warning.withValues(alpha: .35),
                      padding: const EdgeInsets.all(AppTokens.md),
                      child: Row(
                        children: [
                          const ExcludeSemantics(
                            child: Icon(
                              Icons.wifi_tethering_error_rounded,
                              color: AppTokens.warning,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: AppTokens.md),
                          Expanded(
                            child: Text(
                              '$_opponentName bağlantısı kesildi. Yeniden bağlanma için $_disconnectRemaining sn…',
                              style: const TextStyle(
                                color: AppTokens.warning,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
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
      ),
    );
  }

  Widget _buildRevealCard({
    required bool isCorrect,
    required bool timedOut,
    required String explanation,
  }) {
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
            ? 'Doğru cevap! Puan + bonus eklendi'
            : 'Yanlış cevap';

    return CinemaCard(
      backgroundColor: AppTokens.surfaceElevated,
      borderColor: color.withValues(alpha: .42),
      padding: const EdgeInsets.all(AppTokens.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExcludeSemantics(child: Icon(icon, size: 18, color: color)),
              const SizedBox(width: AppTokens.sm),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.sm),
          Text(
            explanation,
            style: AppTokens.serifItalic(
              size: 14,
              color: AppTokens.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAbandoned() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Maç sona erdi'),
        automaticallyImplyLeading: false,
      ),
      body: CinemaSpotlightBackdrop(
        glowColor: AppTokens.warning,
        intensity: 0.16,
        child: Center(
          child: Padding(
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
                          Icons.link_off_rounded,
                          size: 56,
                          color: AppTokens.warning,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppTokens.lg),
                    const Text(
                      'Rakip odadan ayrıldı',
                      textAlign: TextAlign.center,
                      style:
                          TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: AppTokens.sm),
                    Text(
                      '$_opponentName ile bağlantı kurulamadı. Maç puan eklenmeden sonlandırıldı.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppTokens.textSecondary),
                    ),
                    const SizedBox(height: AppTokens.xxl),
                    FilledButton(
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

  Widget _buildResult(Map<String, dynamic> current) {
    final scores = current['scores'] as Map? ?? const {};
    final mine = (scores[widget.uid] as num?)?.toInt() ?? 0;
    final opponentUid = current['hostUid'] == widget.uid
        ? current['opponentUid']
        : current['hostUid'];
    final theirs = (scores[opponentUid] as num?)?.toInt() ?? 0;
    final won = mine > theirs;
    final draw = mine == theirs;
    final title = draw ? 'Berabere!' : (won ? 'Kazandın!' : 'Bu kez olmadı');
    final weeklyEarned = GameRules.weeklyPointsForMatch(mine, theirs);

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
                    Center(
                      child: ExcludeSemantics(
                        child: Icon(
                          won
                              ? Icons.emoji_events_rounded
                              : draw
                                  ? Icons.handshake_rounded
                                  : Icons.local_movies_rounded,
                          size: 64,
                          color: won ? AppTokens.gold : AppTokens.accent,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppTokens.lg),
                    Text(
                      'FİNAL SAHNESİ',
                      textAlign: TextAlign.center,
                      style: AppTokens.mono(
                        size: 11,
                        color: won ? AppTokens.gold : AppTokens.accent,
                        letterSpacing: 2.0,
                      ),
                    ),
                    const SizedBox(height: AppTokens.xs),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: AppTokens.xl),
                    Container(
                      padding: const EdgeInsets.all(AppTokens.lg),
                      decoration: BoxDecoration(
                        color: AppTokens.bg,
                        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                        border: Border.all(color: AppTokens.border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              children: [
                                Text(
                                  _myName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppTokens.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: AppTokens.xs),
                                Text(
                                  '$mine',
                                  style: AppTokens.mono(
                                    size: 32,
                                    weight: FontWeight.w800,
                                    color: won
                                        ? AppTokens.gold
                                        : AppTokens.textPrimary,
                                    letterSpacing: 0,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            'VS',
                            style: AppTokens.mono(
                              size: 12,
                              color: AppTokens.textMuted,
                            ),
                          ),
                          Expanded(
                            child: Column(
                              children: [
                                Text(
                                  _opponentName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppTokens.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: AppTokens.xs),
                                Text(
                                  '$theirs',
                                  style: AppTokens.mono(
                                    size: 32,
                                    weight: FontWeight.w800,
                                    color: AppTokens.textPrimary,
                                    letterSpacing: 0,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppTokens.lg),
                    Center(
                      child: CinemaStatusPill(
                        icon: Icons.leaderboard_rounded,
                        label: 'HAFTALIK +$weeklyEarned PUAN',
                        color: AppTokens.accent,
                        backgroundColor: AppTokens.accent.withValues(alpha: .14),
                        useMono: true,
                      ),
                    ),
                    const SizedBox(height: AppTokens.xl),
                    ShareableResultCard(
                      boundaryKey: _shareKey,
                      headline: title,
                      subtitle: 'Canlı düello',
                      myName: _myName,
                      myScore: mine,
                      opponentName: _opponentName,
                      opponentScore: theirs,
                      badgeText: won ? 'GALİBİYET' : (draw ? 'BERABERE' : null),
                      highlightGold: won,
                    ),
                    const SizedBox(height: AppTokens.lg),
                    OutlinedButton.icon(
                      onPressed: () => ShareableResultCard.shareCard(
                        _shareKey,
                        shareText:
                            'Frame by Frame: $_myName $mine - $theirs $_opponentName 🎬',
                        context: context,
                      ),
                      icon: const Icon(Icons.ios_share_rounded),
                      label: const Text('Sonucu paylaş'),
                    ),
                    const SizedBox(height: AppTokens.sm),
                    OutlinedButton.icon(
                      onPressed: () {
                        final entry = _buildEntry(current);
                        if (entry == null) return;
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => MatchReviewScreen(
                              entry: entry,
                              myName: _myName,
                              preloadedQuestions: widget.questions,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.fact_check_rounded),
                      label: const Text('Soruları incele'),
                    ),
                    const SizedBox(height: AppTokens.sm),
                    FilledButton.icon(
                      onPressed: (_rematchRequested ||
                              (current['rematchVotes'] is Map &&
                                  (current['rematchVotes'] as Map)[widget.uid] ==
                                      true))
                          ? null
                          : _requestRematch,
                      icon: const Icon(Icons.replay_rounded),
                      label: Text(
                        (_rematchRequested ||
                                (current['rematchVotes'] is Map &&
                                    (current['rematchVotes']
                                            as Map)[widget.uid] ==
                                        true))
                            ? 'Rövanş bekleniyor…'
                            : 'Rövanş iste',
                      ),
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

class _BroadcastVsHud extends StatelessWidget {
  const _BroadcastVsHud({
    required this.myName,
    required this.myScore,
    required this.myAnswered,
    required this.opponentName,
    required this.opponentScore,
    required this.opponentAnswered,
    required this.seconds,
    required this.totalSeconds,
    required this.timerColor,
  });

  final String myName;
  final int myScore;
  final bool myAnswered;
  final String opponentName;
  final int opponentScore;
  final bool opponentAnswered;
  final int seconds;
  final int totalSeconds;
  final Color timerColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _HudPlayerPill(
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
          child: _HudPlayerPill(
            name: opponentName,
            score: opponentScore,
            answered: opponentAnswered,
            alignRight: true,
          ),
        ),
      ],
    );
  }
}

class _HudPlayerPill extends StatelessWidget {
  const _HudPlayerPill({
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
          '$name: $score puan, ${answered ? 'cevapladı' : 'bekleniyor'}',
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
                        : Icons.radio_button_unchecked_rounded,
                    size: 14,
                    color: answered ? AppTokens.success : AppTokens.textMuted,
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
