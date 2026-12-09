import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';

enum AnswerVisualState {
  idle,
  selected,
  correct,
  wrong,
  dimmed,
}

/// Top OLED radial spotlight vignette for cinema screens.
class CinemaSpotlightBackdrop extends StatelessWidget {
  const CinemaSpotlightBackdrop({
    super.key,
    required this.child,
    this.glowColor = AppTokens.accent,
    this.intensity = 0.22,
  });

  final Widget child;
  final Color glowColor;
  final double intensity;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppTokens.bg,
        gradient: RadialGradient(
          center: const Alignment(0, -0.85),
          radius: 1.15,
          colors: [
            glowColor.withValues(alpha: intensity),
            AppTokens.bg,
          ],
          stops: const [0.0, 0.78],
        ),
      ),
      child: child,
    );
  }
}

/// Constrains scrollable page content to a readable measure with adaptive gutters.
class CinemaResponsiveBody extends StatelessWidget {
  const CinemaResponsiveBody({
    super.key,
    required this.builder,
    this.maxWidth = AppTokens.maxContentWidth,
    this.bottomInset = AppTokens.xxxl,
  });

  final Widget Function(BuildContext context, EdgeInsets padding) builder;
  final double maxWidth;
  final double bottomInset;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final gutter = AppTokens.horizontalGutter(constraints.maxWidth);
        final horizontalExtra = constraints.maxWidth > maxWidth
            ? (constraints.maxWidth - maxWidth) / 2
            : 0.0;
        final horizontalPadding =
            horizontalExtra > gutter ? horizontalExtra : gutter;
        final padding = EdgeInsets.fromLTRB(
          horizontalPadding,
          AppTokens.lg,
          horizontalPadding,
          bottomInset,
        );
        return builder(context, padding);
      },
    );
  }
}

/// Subtle 35mm film perforation strip used in hero posters and scene cards.
class CinemaFilmStripBar extends StatelessWidget {
  const CinemaFilmStripBar({
    super.key,
    this.color = AppTokens.borderStrong,
    this.height = 10,
  });

  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(
          painter: _FilmStripPainter(color: color),
        ),
      ),
    );
  }
}

class _FilmStripPainter extends CustomPainter {
  const _FilmStripPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color.withValues(alpha: .55);
    const holeWidth = 10.0;
    const holeHeight = 5.0;
    const gap = 12.0;
    final y = (size.height - holeHeight) / 2;

    for (double x = 0; x + holeWidth <= size.width; x += holeWidth + gap) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, holeWidth, holeHeight),
          const Radius.circular(1.5),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _FilmStripPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Perforated cinema ticket stub with notched sides and dashed tear line.
class CinemaTicketCard extends StatelessWidget {
  const CinemaTicketCard({
    super.key,
    required this.topChild,
    required this.bottomChild,
    this.accentColor = AppTokens.accent,
  });

  final Widget topChild;
  final Widget bottomChild;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTokens.surface,
        borderRadius: BorderRadius.circular(AppTokens.radiusXl),
        border: Border.all(color: accentColor.withValues(alpha: .35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppTokens.xl),
            child: topChild,
          ),
          ExcludeSemantics(
            child: SizedBox(
              height: 24,
              child: CustomPaint(
                painter: _TicketTearPainter(
                  notchColor: AppTokens.bg,
                  borderColor: accentColor.withValues(alpha: .35),
                  dashColor: AppTokens.borderStrong,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.xl,
              AppTokens.sm,
              AppTokens.xl,
              AppTokens.xl,
            ),
            child: bottomChild,
          ),
        ],
      ),
    );
  }
}

class _TicketTearPainter extends CustomPainter {
  const _TicketTearPainter({
    required this.notchColor,
    required this.borderColor,
    required this.dashColor,
  });

  final Color notchColor;
  final Color borderColor;
  final Color dashColor;

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    const radius = 11.0;

    final notchPaint = Paint()..color = notchColor;
    canvas.drawCircle(Offset(0, cy), radius, notchPaint);
    canvas.drawCircle(Offset(size.width, cy), radius, notchPaint);

    final arcPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawArc(
      Rect.fromCircle(center: Offset(0, cy), radius: radius),
      -math.pi / 2,
      math.pi,
      false,
      arcPaint,
    );
    canvas.drawArc(
      Rect.fromCircle(center: Offset(size.width, cy), radius: radius),
      math.pi / 2,
      math.pi,
      false,
      arcPaint,
    );

    final dashPaint = Paint()
      ..color = dashColor
      ..strokeWidth = 1.2;
    const dashWidth = 6.0;
    const dashGap = 5.0;
    for (double x = radius + 6;
        x + dashWidth < size.width - radius - 6;
        x += dashWidth + dashGap) {
      canvas.drawLine(Offset(x, cy), Offset(x + dashWidth, cy), dashPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _TicketTearPainter oldDelegate) => false;
}

/// Radial countdown ring for Broadcast VS HUD and Solo mode.
class CinemaCircularTimer extends StatelessWidget {
  const CinemaCircularTimer({
    super.key,
    required this.seconds,
    required this.totalSeconds,
    this.color = AppTokens.accent,
    this.size = 56,
  });

  final int seconds;
  final int totalSeconds;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final progress = totalSeconds <= 0
        ? 0.0
        : (seconds / totalSeconds).clamp(0.0, 1.0);
    return Semantics(
      label: '$seconds saniye kaldı',
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _CircularTimerPainter(
            progress: progress,
            color: color,
            trackColor: AppTokens.surfaceSubtle,
          ),
          child: Center(
            child: ExcludeSemantics(
              child: Text(
                seconds.toString().padLeft(2, '0'),
                style: AppTokens.mono(
                  size: size * 0.30,
                  weight: FontWeight.w800,
                  color: color,
                  letterSpacing: 0,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CircularTimerPainter extends CustomPainter {
  const _CircularTimerPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
  });

  final double progress;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 3.5;
    final rect = Offset.zero & size;
    final arcRect = rect.deflate(strokeWidth);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawArc(arcRect, 0, math.pi * 2, false, trackPaint);

    final progressPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      arcRect,
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _CircularTimerPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

/// Floating OLED bottom dock replacing the stock rectangular Material bar.
class CinemaFloatingNavBar extends StatelessWidget {
  const CinemaFloatingNavBar({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    const items = [
      (icon: Icons.movie_rounded, label: 'Oyna'),
      (icon: Icons.leaderboard_rounded, label: 'Sıralama'),
      (icon: Icons.person_rounded, label: 'Profil'),
    ];

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppTokens.xl,
          AppTokens.sm,
          AppTokens.xl,
          AppTokens.md,
        ),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppTokens.surfaceElevated,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: AppTokens.borderStrong, width: 1),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: .70),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                children: List.generate(items.length, (i) {
                  final selected = selectedIndex == i;
                  final item = items[i];
                  return Expanded(
                    child: Semantics(
                      button: true,
                      selected: selected,
                      label: item.label,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(22),
                        onTap: () => onSelected(i),
                        child: AnimatedContainer(
                          duration: AppTokens.motionDuration(context),
                          constraints: const BoxConstraints(minHeight: 48),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppTokens.sm,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppTokens.accent.withValues(alpha: .18)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: selected
                                  ? AppTokens.accent.withValues(alpha: .45)
                                  : Colors.transparent,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              ExcludeSemantics(
                                child: Icon(
                                  item.icon,
                                  size: 20,
                                  color: selected
                                      ? AppTokens.accent
                                      : AppTokens.textSecondary,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  item.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: selected
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color: selected
                                        ? AppTokens.textPrimary
                                        : AppTokens.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CinemaBrandMark extends StatelessWidget {
  const CinemaBrandMark({super.key, this.size = 42});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppTokens.accent, AppTokens.accentDark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(size * 0.3),
          boxShadow: [
            BoxShadow(
              color: AppTokens.accent.withValues(alpha: .35),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(
          Icons.local_movies_rounded,
          color: Colors.white,
          size: size * 0.54,
        ),
      ),
    );
  }
}

class CinemaCard extends StatelessWidget {
  const CinemaCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(AppTokens.lg),
    this.backgroundColor,
    this.borderColor,
    this.semanticsLabel,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;
  final Color? borderColor;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppTokens.radiusLg);
    final card = AnimatedContainer(
      duration: AppTokens.motionDuration(context),
      decoration: BoxDecoration(
        color: backgroundColor ?? AppTokens.surface,
        borderRadius: radius,
        border: Border.all(
          color: borderColor ?? AppTokens.border,
          width: 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: onTap == null
            ? Padding(padding: padding, child: child)
            : InkWell(
                borderRadius: radius,
                onTap: onTap,
                child: Padding(padding: padding, child: child),
              ),
      ),
    );

    if (semanticsLabel == null) return card;
    return Semantics(
      button: onTap != null,
      label: semanticsLabel,
      child: card,
    );
  }
}

class CinemaSectionHeader extends StatelessWidget {
  const CinemaSectionHeader({
    super.key,
    required this.title,
    this.eyebrow,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? eyebrow;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (eyebrow != null) ...[
                Text(
                  eyebrow!,
                  style: AppTokens.mono(
                    size: 11,
                    color: AppTokens.accent,
                    letterSpacing: 1.6,
                  ),
                ),
                const SizedBox(height: AppTokens.xs),
              ],
              Text(
                title,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ],
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(
            onPressed: onAction,
            child: Text(actionLabel!),
          ),
      ],
    );
  }
}

class CinemaStatusPill extends StatelessWidget {
  const CinemaStatusPill({
    super.key,
    required this.label,
    this.icon,
    this.color = AppTokens.textPrimary,
    this.backgroundColor = AppTokens.surfaceElevated,
    this.borderColor,
    this.useMono = false,
  });

  final String label;
  final IconData? icon;
  final Color color;
  final Color backgroundColor;
  final Color? borderColor;
  final bool useMono;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.md,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: borderColor ?? color.withValues(alpha: .30),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            ExcludeSemantics(
              child: Icon(icon, size: 14, color: color),
            ),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: useMono
                  ? AppTokens.mono(
                      size: 11,
                      color: color,
                      letterSpacing: 0.8,
                    )
                  : TextStyle(
                      color: color,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class CinemaAnswerOption extends StatelessWidget {
  const CinemaAnswerOption({
    super.key,
    required this.index,
    required this.label,
    required this.state,
    this.onTap,
  });

  final int index;
  final String label;
  final AnswerVisualState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final letter = String.fromCharCode(65 + index);

    final Color bg;
    final Color border;
    final Color badgeBg;
    final Color badgeFg;
    final Color textColor;
    IconData? trailingIcon;
    Color? trailingColor;
    String? stateSuffix;

    switch (state) {
      case AnswerVisualState.idle:
        bg = AppTokens.surface;
        border = AppTokens.border;
        badgeBg = AppTokens.surfaceElevated;
        badgeFg = AppTokens.textSecondary;
        textColor = AppTokens.textPrimary;
      case AnswerVisualState.selected:
        bg = AppTokens.accent.withValues(alpha: .16);
        border = AppTokens.accent;
        badgeBg = AppTokens.accent;
        badgeFg = Colors.white;
        textColor = AppTokens.textPrimary;
        stateSuffix = ', seçili';
      case AnswerVisualState.correct:
        bg = AppTokens.success.withValues(alpha: .14);
        border = AppTokens.success;
        badgeBg = AppTokens.success;
        badgeFg = AppTokens.bg;
        textColor = AppTokens.textPrimary;
        trailingIcon = Icons.check_circle_rounded;
        trailingColor = AppTokens.success;
        stateSuffix = ', doğru cevap';
      case AnswerVisualState.wrong:
        bg = AppTokens.accent.withValues(alpha: .18);
        border = AppTokens.accent;
        badgeBg = AppTokens.accent;
        badgeFg = Colors.white;
        textColor = AppTokens.textPrimary;
        trailingIcon = Icons.cancel_rounded;
        trailingColor = AppTokens.accent;
        stateSuffix = ', yanlış cevap';
      case AnswerVisualState.dimmed:
        bg = AppTokens.surface.withValues(alpha: .60);
        border = AppTokens.border.withValues(alpha: .60);
        badgeBg = AppTokens.surfaceElevated;
        badgeFg = AppTokens.textMuted;
        textColor = AppTokens.textSecondary;
    }

    final radius = BorderRadius.circular(AppTokens.radiusMd);

    return Semantics(
      button: true,
      enabled: onTap != null,
      selected: state == AnswerVisualState.selected,
      label: 'Seçenek $letter: $label${stateSuffix ?? ''}',
      child: AnimatedContainer(
        duration: AppTokens.motionDuration(context),
        constraints: const BoxConstraints(minHeight: 58),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: radius,
          border: Border.all(
            color: border,
            width: state == AnswerVisualState.idle ||
                    state == AnswerVisualState.dimmed
                ? 1
                : 1.5,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.lg,
                vertical: AppTokens.md,
              ),
              child: Row(
                children: [
                  ExcludeSemantics(
                    child: AnimatedContainer(
                      duration: AppTokens.motionDuration(context),
                      width: 34,
                      height: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                      ),
                      child: Text(
                        letter,
                        style: AppTokens.mono(
                          size: 13,
                          weight: FontWeight.w800,
                          color: badgeFg,
                          letterSpacing: 0,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTokens.md),
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                  ),
                  if (trailingIcon != null) ...[
                    const SizedBox(width: AppTokens.sm),
                    ExcludeSemantics(
                      child: Icon(
                        trailingIcon,
                        color: trailingColor,
                        size: 22,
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
}
