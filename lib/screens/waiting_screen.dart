import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/category.dart';
import '../models/quiz_question.dart';
import '../models/room_settings.dart';
import '../services/game_service.dart';
import '../services/question_service.dart';
import '../theme/app_tokens.dart';
import '../widgets/cinema_widgets.dart';
import 'bot_game_screen.dart';
import 'game_screen.dart';

class WaitingScreen extends StatefulWidget {
  const WaitingScreen({
    super.key,
    required this.uid,
    this.categoryId,
    this.createRoom = false,
    this.joinCode,
    this.roomSettings = const RoomSettings(),
  });

  final String uid;
  final String? categoryId;
  final bool createRoom;
  final String? joinCode;
  final RoomSettings roomSettings;

  @override
  State<WaitingScreen> createState() => _WaitingScreenState();
}

class _WaitingScreenState extends State<WaitingScreen> {
  late final GameService _game;
  StreamSubscription<Map<String, dynamic>?>? _roomSubscription;
  StreamSubscription<String?>? _queueSubscription;

  List<QuizQuestion> _questions = const [];
  String? _roomCode;
  String _message = 'Bağlanılıyor…';
  bool _failed = false;
  bool _navigated = false;
  bool _cancelled = false;
  Timer? _botSuggestTimer;
  int _botWaitSeconds = 6;
  bool _botHighlighted = false;

  @override
  void initState() {
    super.initState();
    _game = GameService(uid: widget.uid);
    if (!widget.createRoom && widget.joinCode == null) {
      _botSuggestTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted || _navigated) {
          timer.cancel();
          return;
        }
        if (_botWaitSeconds <= 1) {
          timer.cancel();
          setState(() {
            _botWaitSeconds = 0;
            _botHighlighted = true;
          });
        } else {
          setState(() => _botWaitSeconds--);
        }
      });
    }
    _start();
  }

  Future<void> _startWithBot() async {
    if (_navigated) return;
    _navigated = true;
    _cancelled = true;
    _botSuggestTimer?.cancel();
    await _roomSubscription?.cancel();
    await _queueSubscription?.cancel();
    if (widget.createRoom && _roomCode != null) {
      try {
        await _game.deleteWaitingRoom(_roomCode!);
      } catch (_) {}
    } else if (!widget.createRoom &&
        widget.joinCode == null &&
        widget.categoryId != null) {
      try {
        await _game.cancelMatchmaking(widget.categoryId!);
      } catch (_) {}
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => BotGameScreen(
          categoryId: widget.categoryId ?? 'general',
          uid: widget.uid,
          allQuestions: _questions.isEmpty ? null : _questions,
          roomSettings: widget.roomSettings,
        ),
      ),
    );
  }

  Future<void> _start() async {
    try {
      _questions = await QuestionService.loadQuestions();
      if (!mounted || _cancelled) return;

      if (widget.joinCode != null) {
        final code = widget.joinCode!.trim().toUpperCase();
        setState(() => _message = '$code odasına katılınıyor…');
        await _game.joinRoom(code);
        _openRoom(code);
      } else if (widget.createRoom) {
        final categoryId = widget.categoryId ?? 'general';
        final code = await _game.createFriendRoom(
          categoryId,
          settings: widget.roomSettings,
        );
        if (!mounted || _cancelled) {
          await _game.deleteWaitingRoom(code);
          return;
        }
        setState(() {
          _roomCode = code;
          _message = 'Arkadaşını bekliyorsun';
        });
        _watchRoom(code);
      } else {
        final categoryId = widget.categoryId ?? 'general';
        setState(() => _message = 'Aynı kategoride rakip aranıyor…');
        final matchedRoomId = await _game.joinMatchmaking(categoryId);
        if (!mounted || _cancelled) {
          if (matchedRoomId == null) {
            await _game.cancelMatchmaking(categoryId);
          }
          return;
        }
        if (matchedRoomId != null) {
          _openRoom(matchedRoomId);
          return;
        }
        _queueSubscription =
            _game.watchMatchmakingRoom(categoryId).listen((code) {
          if (code != null && !_navigated && !_cancelled) {
            _game.cancelMatchmaking(categoryId);
            _openRoom(code);
          }
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _failed = true;
          _message = error is StateError
              ? error.message
              : 'İşlem tamamlanamadı. Firebase bağlantısı ve kurallarını kontrol et.';
        });
      }
    }
  }

  void _watchRoom(String code) {
    _roomSubscription?.cancel();
    _roomSubscription = _game.watchRoom(code).listen((value) {
      if (value != null && value['opponentUid'] != null) {
        _openRoom(code);
      }
    });
  }

  void _openRoom(String code) {
    if (!mounted || _navigated || _questions.isEmpty) return;
    _navigated = true;
    _roomCode = code;
    _roomSubscription?.cancel();
    _queueSubscription?.cancel();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => GameScreen(
          roomId: code,
          uid: widget.uid,
          questions: _questions,
        ),
      ),
    );
  }

  Future<void> _cancel() async {
    _cancelled = true;
    await _roomSubscription?.cancel();
    await _queueSubscription?.cancel();
    if (widget.createRoom && _roomCode != null && !_navigated) {
      try {
        await _game.deleteWaitingRoom(_roomCode!);
      } catch (_) {}
    } else if (!widget.createRoom &&
        widget.joinCode == null &&
        widget.categoryId != null) {
      try {
        await _game.cancelMatchmaking(widget.categoryId!);
      } catch (_) {}
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _copyCode() async {
    final code = _roomCode;
    if (code == null) return;
    await Clipboard.setData(ClipboardData(text: code));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Oda kodu kopyalandı.')),
      );
    }
  }

  @override
  void dispose() {
    _botSuggestTimer?.cancel();
    _roomSubscription?.cancel();
    _queueSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.createRoom
        ? 'Oda oluşturuldu'
        : widget.joinCode != null
            ? 'Odaya katıl'
            : 'Rakip aranıyor';
    final categoryTitle = widget.categoryId == null
        ? null
        : CinemaCategory.byId(widget.categoryId!).title;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _cancel();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(title),
          leading: IconButton(
            tooltip: 'İptal et',
            onPressed: _cancel,
            icon: const Icon(Icons.close_rounded),
          ),
        ),
        body: CinemaSpotlightBackdrop(
          intensity: 0.22,
          child: SafeArea(
            top: false,
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppTokens.xxl),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: _roomCode != null && widget.createRoom
                      ? _buildTicketStub(categoryTitle)
                      : _buildQueueCard(categoryTitle),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTicketStub(String? categoryTitle) {
    return CinemaTicketCard(
      accentColor: AppTokens.accent,
      topChild: Column(
        children: [
          Row(
            children: [
              CinemaStatusPill(
                label: 'GİRİŞ BİLETİ',
                icon: Icons.confirmation_number_rounded,
                color: AppTokens.accent,
                backgroundColor: AppTokens.accent.withValues(alpha: .14),
                useMono: true,
              ),
              const Spacer(),
              if (categoryTitle != null)
                Flexible(
                  child: Text(
                    categoryTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTokens.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppTokens.xl),
          Text(
            _message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppTokens.xs),
          Text(
            'Arkadaşın kodu girdiğinde oyun otomatik başlar.',
            textAlign: TextAlign.center,
            style: AppTokens.serifItalic(size: 13),
          ),
          const SizedBox(height: AppTokens.sm),
          Text(
            '${widget.roomSettings.questionCount} SORU · ${widget.roomSettings.questionDurationSeconds} SN'
            '${widget.roomSettings.speedBonus ? ' · HIZ BONUSU' : ''}',
            textAlign: TextAlign.center,
            style: AppTokens.mono(
              size: 10,
              color: AppTokens.gold,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: AppTokens.xl),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              vertical: AppTokens.lg,
              horizontal: AppTokens.xl,
            ),
            decoration: BoxDecoration(
              color: AppTokens.bg,
              borderRadius: BorderRadius.circular(AppTokens.radiusMd),
              border: Border.all(color: AppTokens.borderStrong),
            ),
            child: Center(
              child: SelectableText(
                _roomCode!,
                style: AppTokens.mono(
                  size: 34,
                  weight: FontWeight.w800,
                  color: AppTokens.textPrimary,
                  letterSpacing: 8,
                ),
              ),
            ),
          ),
        ],
      ),
      bottomChild: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            onPressed: _copyCode,
            icon: const ExcludeSemantics(
              child: Icon(Icons.copy_rounded, size: 18),
            ),
            label: const Text('Kodu kopyala'),
          ),
          const SizedBox(height: AppTokens.sm),
          OutlinedButton.icon(
            onPressed: _startWithBot,
            icon: const ExcludeSemantics(
              child: Icon(Icons.smart_toy_rounded, size: 18),
            ),
            label: const Text('Bu ayarlarla Bot ile oyna'),
          ),
          const SizedBox(height: AppTokens.sm),
          TextButton(
            onPressed: _cancel,
            child: const Text('Aramadan vazgeç'),
          ),
        ],
      ),
    );
  }

  Widget _buildQueueCard(String? categoryTitle) {
    return CinemaCard(
      padding: const EdgeInsets.all(AppTokens.xxl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: AppTokens.accent.withValues(alpha: .10),
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppTokens.accent.withValues(alpha: .35),
                  width: 1.5,
                ),
              ),
              child: Icon(
                _failed ? Icons.error_outline_rounded : Icons.search_rounded,
                size: 44,
                color: AppTokens.accent,
              ),
            ),
          ),
          const SizedBox(height: AppTokens.xl),
          if (categoryTitle != null) ...[
            CinemaStatusPill(
              label: categoryTitle.toUpperCase(),
              color: AppTokens.accent,
              backgroundColor: AppTokens.accent.withValues(alpha: .12),
              useMono: true,
            ),
            const SizedBox(height: AppTokens.md),
          ],
          Text(
            _message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppTokens.lg),
          if (!_failed)
            const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: AppTokens.accent,
              ),
            ),
          const SizedBox(height: AppTokens.xl),
          if (widget.joinCode == null) ...[
            if (!_failed && _botHighlighted) ...[
              Text(
                'Kuyrukta şu an başka oyuncu yok. Beklemeden Akıllı Sinefil Botu ile 1v1 başlayabilirsin.',
                textAlign: TextAlign.center,
                style: AppTokens.serifItalic(
                  size: 13,
                  color: AppTokens.gold,
                ),
              ),
              const SizedBox(height: AppTokens.md),
            ] else if (!_failed) ...[
              Text(
                'İstersen beklemeden Akıllı Sinefil Botu ile hemen başlayabilirsin ($_botWaitSeconds sn).',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTokens.textSecondary,
                ),
              ),
              const SizedBox(height: AppTokens.md),
            ],
            SizedBox(
              width: double.infinity,
              child: _botHighlighted || _failed
                  ? FilledButton.icon(
                      onPressed: _startWithBot,
                      icon: const ExcludeSemantics(
                        child: Icon(Icons.smart_toy_rounded),
                      ),
                      label: const Text('Yapay Rakiple (Bot) Hemen Başla'),
                    )
                  : OutlinedButton.icon(
                      onPressed: _startWithBot,
                      icon: const ExcludeSemantics(
                        child: Icon(Icons.smart_toy_rounded),
                      ),
                      label: const Text('Yapay Rakiple (Bot) Hemen Başla'),
                    ),
            ),
            const SizedBox(height: AppTokens.sm),
          ],
          SizedBox(
            width: double.infinity,
            child: _failed
                ? OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Geri dön'),
                  )
                : TextButton(
                    onPressed: _cancel,
                    child: const Text('Aramadan vazgeç'),
                  ),
          ),
        ],
      ),
    );
  }
}
