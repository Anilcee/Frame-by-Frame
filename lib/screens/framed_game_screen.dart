import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../models/framed_movie.dart';
import '../models/local_stats.dart';
import '../services/feedback_service.dart';
import '../services/local_stats_service.dart';
import '../services/profile_service.dart';
import '../services/tmdb_service.dart';
import '../theme/app_tokens.dart';
import '../utils/game_rules.dart';
import '../widgets/cinema_widgets.dart';
import '../widgets/shareable_result_card.dart';

class FramedGameScreen extends StatefulWidget {
  const FramedGameScreen({super.key, this.uid});

  final String? uid;

  @override
  State<FramedGameScreen> createState() => _FramedGameScreenState();
}

class _FramedGameScreenState extends State<FramedGameScreen> {
  final _shareKey = GlobalKey();
  List<FramedMovie> _movies = const [];
  int _movieIndex = 0;
  int _frameIndex = 0; // 0..4 (5 frames)
  final Set<int> _wrongChoices = <int>{};
  int? _correctChoice;
  bool _roundDone = false;
  int _score = 0;
  int _solvedCount = 0;
  bool _solvedOnFirstFrame = false;
  bool _jokerUsed = false;
  Set<int> _eliminated = <int>{};
  bool _runRecorded = false;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initAndLoad();
  }

  Future<void> _initAndLoad() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    if (widget.uid != null && !TmdbService.hasApiKey) {
      try {
        final savedKey = await ProfileService.loadTmdbApiKey(widget.uid!);
        if (savedKey != null) {
          TmdbService.setRuntimeApiKey(savedKey);
        }
      } catch (_) {}
    }
    await _loadMovies();
  }

  Future<void> _loadMovies() async {
    try {
      final fetched = await TmdbService.fetchFramedMovies(count: 5);
      if (!mounted) return;
      setState(() {
        _movies = fetched;
        _movieIndex = 0;
        _frameIndex = 0;
        _wrongChoices.clear();
        _correctChoice = null;
        _roundDone = false;
        _score = 0;
        _solvedCount = 0;
        _solvedOnFirstFrame = false;
        _jokerUsed = false;
        _eliminated = <int>{};
        _runRecorded = false;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Filmler yüklenemedi: $e';
      });
    }
  }

  void _pickOption(int index) {
    if (_roundDone || _wrongChoices.contains(index) || _eliminated.contains(index)) {
      return;
    }
    final movie = _movies[_movieIndex];
    if (movie.options[index] == movie.title) {
      final earned = (5 - _frameIndex) * 100;
      FeedbackService.correct();
      setState(() {
        _correctChoice = index;
        _roundDone = true;
        _score += earned;
        _solvedCount++;
        if (_frameIndex == 0) _solvedOnFirstFrame = true;
      });
      return;
    }

    FeedbackService.wrong();
    setState(() {
      _wrongChoices.add(index);
      if (_frameIndex < 4) {
        _frameIndex++;
      } else {
        _roundDone = true;
      }
    });
  }

  void _useJoker() {
    if (_jokerUsed || _roundDone) return;
    final movie = _movies[_movieIndex];
    final correctIdx = movie.options.indexOf(movie.title);
    if (correctIdx < 0) return;
    FeedbackService.joker();
    setState(() {
      _jokerUsed = true;
      _eliminated = GameRules.eliminateTwoWrongOptions(
        optionCount: movie.options.length,
        correctIndex: correctIdx,
        seed: _movieIndex + movie.year,
      );
    });
  }

  void _revealNextFrame() {
    if (_roundDone) return;
    FeedbackService.tap();
    setState(() {
      if (_frameIndex < 4) {
        _frameIndex++;
      } else {
        _roundDone = true;
      }
    });
  }

  void _nextMovie() {
    if (_movieIndex >= _movies.length - 1) {
      if (!_runRecorded) {
        _runRecorded = true;
        LocalStatsService.recordFramedRun(
          score: _score,
          solved: _solvedCount,
          total: _movies.length,
          solvedOnFirstFrame: _solvedOnFirstFrame,
        );
      }
      setState(() => _movieIndex++);
      return;
    }
    setState(() {
      _movieIndex++;
      _frameIndex = 0;
      _wrongChoices.clear();
      _eliminated = <int>{};
      _correctChoice = null;
      _roundDone = false;
    });
  }

  Future<void> _openTmdbSheet() async {
    final controller =
        TextEditingController(text: TmdbService.effectiveApiKey);
    String? errorMsg;
    var validating = false;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTokens.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            AppTokens.xl,
            AppTokens.xl,
            AppTokens.xl,
            MediaQuery.viewInsetsOf(sheetContext).bottom + AppTokens.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'TMDB API BAĞLANTISI',
                style: AppTokens.mono(
                  size: 11,
                  color: AppTokens.accent,
                  letterSpacing: 1.6,
                ),
              ),
              const SizedBox(height: AppTokens.xs),
              const Text(
                'Gerçek film sahnelerini bağla',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: AppTokens.xs),
              const Text(
                'Ücretsiz TMDB v3 API anahtarını girersen her oyunda güncel dünya sinemasından 5 farklı sahne karesi otomatik çekilir.',
                style: TextStyle(color: AppTokens.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: AppTokens.lg),
              TextField(
                controller: controller,
                decoration: InputDecoration(
                  labelText: 'TMDB API Key (v3)',
                  hintText: 'Örn. a1b2c3d4...',
                  errorText: errorMsg,
                ),
              ),
              const SizedBox(height: AppTokens.md),
              FilledButton(
                onPressed: validating
                    ? null
                    : () async {
                        final key = controller.text.trim();
                        if (key.isEmpty) {
                          TmdbService.setRuntimeApiKey(null);
                          if (widget.uid != null) {
                            await ProfileService.saveTmdbApiKey(
                              widget.uid!,
                              '',
                            );
                          }
                          if (sheetContext.mounted) {
                            Navigator.pop(sheetContext, true);
                          }
                          return;
                        }
                        setSheetState(() {
                          validating = true;
                          errorMsg = null;
                        });
                        final ok = await TmdbService.validateApiKey(key);
                        if (!ok) {
                          setSheetState(() {
                            validating = false;
                            errorMsg = 'TMDB anahtarı doğrulanamadı.';
                          });
                          return;
                        }
                        TmdbService.setRuntimeApiKey(key);
                        if (widget.uid != null) {
                          try {
                            await ProfileService.saveTmdbApiKey(
                              widget.uid!,
                              key,
                            );
                          } catch (_) {}
                        }
                        if (sheetContext.mounted) {
                          Navigator.pop(sheetContext, true);
                        }
                      },
                child: validating
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Kaydet ve filmleri yenile'),
              ),
            ],
          ),
        ),
      ),
    );

    controller.dispose();
    if (saved == true && mounted) {
      setState(() => _loading = true);
      await _loadMovies();
    }
  }

  AnswerVisualState _optionState(int index, FramedMovie movie) {
    if (_roundDone) {
      if (movie.options[index] == movie.title) return AnswerVisualState.correct;
      if (_wrongChoices.contains(index)) return AnswerVisualState.wrong;
      return AnswerVisualState.dimmed;
    }
    if (_wrongChoices.contains(index)) return AnswerVisualState.wrong;
    return AnswerVisualState.idle;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'KAREDEN TAHMİN',
          style: AppTokens.mono(
            size: 13,
            weight: FontWeight.w800,
            color: AppTokens.textPrimary,
            letterSpacing: 1.6,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'TMDB API ayarla',
            onPressed: _openTmdbSheet,
            icon: Icon(
              Icons.vpn_key_rounded,
              color: TmdbService.hasApiKey
                  ? AppTokens.success
                  : AppTokens.textSecondary,
            ),
          ),
        ],
      ),
      body: CinemaSpotlightBackdrop(
        glowColor: AppTokens.gold,
        intensity: 0.16,
        child: SafeArea(
          top: false,
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: AppTokens.accent),
                )
              : _error != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppTokens.xxl),
                        child: CinemaCard(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(_error!, textAlign: TextAlign.center),
                              const SizedBox(height: AppTokens.lg),
                              FilledButton(
                                onPressed: _initAndLoad,
                                child: const Text('Tekrar dene'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  : _movieIndex >= _movies.length
                      ? _buildSummary()
                      : _buildGameStage(),
        ),
      ),
    );
  }

  Widget _buildGameStage() {
    final movie = _movies[_movieIndex];
    final isTmdb = movie.source == 'tmdb';
    final hasMultiFrames = movie.frameUrls.length > 1;
    final frameUrl = movie.frameUrls.isEmpty
        ? null
        : movie.frameUrls[_frameIndex.clamp(0, movie.frameUrls.length - 1)];

    // When a single still is used, progressively de-blur & zoom out per frame.
    final blurSigma =
        (_roundDone || hasMultiFrames) ? 0.0 : (4 - _frameIndex) * 1.4;
    final zoomScale =
        (_roundDone || hasMultiFrames) ? 1.0 : 1.0 + (4 - _frameIndex) * 0.16;

    final clues = <String>[
      if (_frameIndex >= 1 || _roundDone) '${movie.year} · ${movie.country}',
      if (_frameIndex >= 2 || _roundDone)
        '${movie.genre} · ★ ${movie.voteAverage.toStringAsFixed(1)}',
      if (_frameIndex >= 3 || _roundDone) 'Yönetmen: ${movie.director}',
      if ((_frameIndex >= 4 || _roundDone) && movie.tagline.isNotEmpty)
        '“${movie.tagline}”',
    ];

    final potentialPoints = (5 - _frameIndex) * 100;

    return CinemaResponsiveBody(
      builder: (context, padding) => ListView(
        padding: padding,
        children: [
          Row(
            children: [
              CinemaStatusPill(
                label: isTmdb ? 'TMDB CANLI' : 'KLASİK ARŞİV',
                icon: isTmdb ? Icons.cloud_done_rounded : Icons.movie_rounded,
                color: isTmdb ? AppTokens.success : AppTokens.gold,
                backgroundColor:
                    (isTmdb ? AppTokens.success : AppTokens.gold)
                        .withValues(alpha: .14),
                useMono: true,
              ),
              const Spacer(),
              Text(
                'FİLM ${_movieIndex + 1}/${_movies.length} · ${_score}P',
                style: AppTokens.mono(
                  size: 12,
                  weight: FontWeight.w800,
                  color: AppTokens.gold,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.md),
          Container(
            decoration: BoxDecoration(
              color: AppTokens.surfaceElevated,
              borderRadius: BorderRadius.circular(AppTokens.radiusXl),
              border: Border.all(color: AppTokens.borderStrong),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppTokens.lg,
                    AppTokens.sm,
                    AppTokens.lg,
                    AppTokens.sm,
                  ),
                  child: CinemaFilmStripBar(color: AppTokens.borderStrong),
                ),
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: ClipRect(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (frameUrl != null)
                          Transform.scale(
                            scale: zoomScale,
                            child: ImageFiltered(
                              imageFilter: ui.ImageFilter.blur(
                                sigmaX: blurSigma,
                                sigmaY: blurSigma,
                              ),
                              child: Image.network(
                                frameUrl,
                                fit: BoxFit.cover,
                                headers: const {
                                  'User-Agent': 'FrameByFrameQuiz/1.0',
                                },
                                loadingBuilder: (context, child, progress) {
                                  if (progress == null) return child;
                                  return const Center(
                                    child: CircularProgressIndicator(
                                      color: AppTokens.accent,
                                    ),
                                  );
                                },
                                errorBuilder: (_, __, ___) =>
                                    _FrameFallbackPlaceholder(movie: movie),
                              ),
                            ),
                          )
                        else
                          _FrameFallbackPlaceholder(movie: movie),
                        Positioned(
                          left: AppTokens.md,
                          top: AppTokens.md,
                          child: CinemaStatusPill(
                            label: 'KARE ${_frameIndex + 1} / 5',
                            color: AppTokens.textPrimary,
                            backgroundColor:
                                AppTokens.bg.withValues(alpha: .80),
                            useMono: true,
                          ),
                        ),
                        if (!_roundDone)
                          Positioned(
                            right: AppTokens.md,
                            top: AppTokens.md,
                            child: CinemaStatusPill(
                              label: '+$potentialPoints P',
                              color: AppTokens.gold,
                              backgroundColor:
                                  AppTokens.bg.withValues(alpha: .80),
                              useMono: true,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppTokens.md),
                  child: Row(
                    children: List.generate(5, (i) {
                      final active = i == _frameIndex;
                      final unlocked = i <= _frameIndex;
                      return Expanded(
                        child: GestureDetector(
                          onTap: unlocked
                              ? () => setState(() => _frameIndex = i)
                              : null,
                          child: Container(
                            height: 6,
                            margin: EdgeInsets.only(right: i == 4 ? 0 : 6),
                            decoration: BoxDecoration(
                              color: active
                                  ? AppTokens.accent
                                  : unlocked
                                      ? AppTokens.gold
                                      : AppTokens.surfaceSubtle,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ],
            ),
          ),
          if (clues.isNotEmpty) ...[
            const SizedBox(height: AppTokens.md),
            CinemaCard(
              padding: const EdgeInsets.all(AppTokens.md),
              child: Wrap(
                spacing: AppTokens.sm,
                runSpacing: AppTokens.xs,
                children: clues
                    .map(
                      (c) => CinemaStatusPill(
                        label: c,
                        color: AppTokens.textPrimary,
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
          const SizedBox(height: AppTokens.lg),
          ...List.generate(
            movie.options.length,
            (i) {
              final hidden = _eliminated.contains(i) && !_roundDone;
              return Padding(
                padding: const EdgeInsets.only(bottom: AppTokens.md),
                child: Opacity(
                  opacity: hidden ? 0.28 : 1,
                  child: CinemaAnswerOption(
                    index: i,
                    label: movie.options[i],
                    state: hidden
                        ? AnswerVisualState.dimmed
                        : _optionState(i, movie),
                    onTap: (hidden || _roundDone || _wrongChoices.contains(i))
                        ? null
                        : () => _pickOption(i),
                  ),
                ),
              );
            },
          ),
          if (!_roundDone)
            Wrap(
              spacing: AppTokens.sm,
              runSpacing: AppTokens.sm,
              alignment: WrapAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: _jokerUsed ? null : _useJoker,
                  icon: const ExcludeSemantics(
                    child: Icon(Icons.filter_2_rounded, size: 18),
                  ),
                  label: Text(_jokerUsed ? '50/50 kullanıldı' : '50/50 Joker'),
                ),
                if (_frameIndex < 4)
                  OutlinedButton.icon(
                    onPressed: _revealNextFrame,
                    icon: const ExcludeSemantics(
                      child: Icon(Icons.skip_next_rounded, size: 18),
                    ),
                    label: const Text('Sonraki kareyi aç'),
                  ),
              ],
            ),
          if (_roundDone) ...[
            const SizedBox(height: AppTokens.sm),
            _MovieDetailRevealCard(
              movie: movie,
              solved: _correctChoice != null,
              isLast: _movieIndex >= _movies.length - 1,
              onNext: _nextMovie,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSummary() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTokens.xxl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ShareableResultCard(
                boundaryKey: _shareKey,
                headline: '$_solvedCount / ${_movies.length} Film',
                subtitle: 'Kareden Film Tahmini (Framed)',
                myName: 'Sinefil Skorun',
                myScore: _score,
                badgeText: TmdbService.hasApiKey ? 'TMDB' : 'FRAMED',
                highlightGold: _solvedCount >= 4,
              ),
              const SizedBox(height: AppTokens.xl),
              OutlinedButton.icon(
                onPressed: () {
                  ShareableResultCard.shareCard(
                    _shareKey,
                    shareText:
                        'Frame by Frame — Kareden Tahmin (Framed): $_solvedCount/${_movies.length} film · $_score puan!',
                    context: context,
                  );
                },
                icon: const ExcludeSemantics(
                  child: Icon(Icons.share_rounded),
                ),
                label: const Text('Sonucu paylaş'),
              ),
              const SizedBox(height: AppTokens.sm),
              FilledButton.icon(
                onPressed: _initAndLoad,
                icon: const ExcludeSemantics(
                  child: Icon(Icons.replay_rounded),
                ),
                label: const Text('Yeni filmlerle oyna'),
              ),
              const SizedBox(height: AppTokens.sm),
              TextButton(
                onPressed: () =>
                    Navigator.of(context).popUntil((route) => route.isFirst),
                child: const Text('Ana sayfaya dön'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MovieDetailRevealCard extends StatelessWidget {
  const _MovieDetailRevealCard({
    required this.movie,
    required this.solved,
    required this.isLast,
    required this.onNext,
  });

  final FramedMovie movie;
  final bool solved;
  final bool isLast;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final poster = movie.posterUrl ??
        (movie.frameUrls.isNotEmpty ? movie.frameUrls.first : null);
    final accent = solved ? AppTokens.success : AppTokens.accent;

    return ValueListenableBuilder<LocalStatsSnapshot>(
      valueListenable: LocalStatsService.notifier,
      builder: (context, stats, _) {
        final saved = stats.isInWatchlist(movie.id);
        return CinemaCard(
          backgroundColor: AppTokens.surfaceElevated,
          borderColor: accent.withValues(alpha: .42),
          padding: const EdgeInsets.all(AppTokens.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (poster != null) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                      child: SizedBox(
                        width: 68,
                        height: 96,
                        child: Image.network(
                          poster,
                          fit: BoxFit.cover,
                          headers: const {
                            'User-Agent': 'FrameByFrameQuiz/1.0',
                          },
                          errorBuilder: (_, __, ___) => Container(
                            color: AppTokens.surfaceSubtle,
                            child: const Icon(
                              Icons.movie_rounded,
                              color: AppTokens.gold,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppTokens.md),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          solved
                              ? 'Tebrikler! ${movie.title}'
                              : 'Doğru film: ${movie.title}',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: accent,
                          ),
                        ),
                        const SizedBox(height: AppTokens.xs),
                        Text(
                          '${movie.director} · ${movie.year} · ${movie.country}',
                          style: AppTokens.mono(
                            size: 11,
                            color: AppTokens.gold,
                          ),
                        ),
                        const SizedBox(height: AppTokens.xs),
                        Wrap(
                          spacing: AppTokens.xs,
                          runSpacing: AppTokens.xs,
                          children: [
                            if (movie.voteAverage > 0)
                              CinemaStatusPill(
                                icon: Icons.star_rounded,
                                label: movie.voteAverage.toStringAsFixed(1),
                                color: AppTokens.gold,
                                backgroundColor:
                                    AppTokens.gold.withValues(alpha: .14),
                                useMono: true,
                              ),
                            CinemaStatusPill(
                              label: movie.genre,
                              color: AppTokens.textSecondary,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (movie.overview.isNotEmpty) ...[
                const SizedBox(height: AppTokens.md),
                Text(
                  movie.overview,
                  style: AppTokens.serifItalic(size: 14),
                ),
              ],
              const SizedBox(height: AppTokens.md),
              OutlinedButton.icon(
                onPressed: () async {
                  FeedbackService.tap();
                  final added = await LocalStatsService.toggleWatchlist(movie);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        added
                            ? '${movie.title} izleme listene eklendi.'
                            : '${movie.title} izleme listenden çıkarıldı.',
                      ),
                    ),
                  );
                },
                icon: ExcludeSemantics(
                  child: Icon(
                    saved
                        ? Icons.bookmark_added_rounded
                        : Icons.bookmark_add_outlined,
                    color: saved ? AppTokens.gold : null,
                  ),
                ),
                label: Text(
                  saved ? 'İzleme listemde ✓' : 'İzleme listeme ekle',
                ),
              ),
              const SizedBox(height: AppTokens.sm),
              FilledButton.icon(
                onPressed: onNext,
                icon: const ExcludeSemantics(
                  child: Icon(Icons.arrow_forward_rounded),
                ),
                label: Text(isLast ? 'Sonucu gör' : 'Sonraki film'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FrameFallbackPlaceholder extends StatelessWidget {
  const _FrameFallbackPlaceholder({required this.movie});

  final FramedMovie movie;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppTokens.heroStart, AppTokens.bg],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const ExcludeSemantics(
                child: Icon(
                  Icons.movie_filter_rounded,
                  size: 44,
                  color: AppTokens.gold,
                ),
              ),
              const SizedBox(height: AppTokens.sm),
              Text(
                movie.tagline.isNotEmpty ? '“${movie.tagline}”' : movie.genre,
                textAlign: TextAlign.center,
                style: AppTokens.serifItalic(size: 15),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
