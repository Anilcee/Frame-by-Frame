import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../theme/app_tokens.dart';
import 'cinema_widgets.dart';

class ShareableResultCard extends StatelessWidget {
  const ShareableResultCard({
    super.key,
    required this.boundaryKey,
    required this.headline,
    required this.subtitle,
    required this.myName,
    required this.myScore,
    this.opponentName,
    this.opponentScore,
    this.badgeText,
    this.highlightGold = false,
  });

  final GlobalKey boundaryKey;
  final String headline;
  final String subtitle;
  final String myName;
  final int myScore;
  final String? opponentName;
  final int? opponentScore;
  final String? badgeText;
  final bool highlightGold;

  static Future<void> shareCard(
    GlobalKey boundaryKey, {
    required String shareText,
    required BuildContext context,
  }) async {
    try {
      final renderObject = boundaryKey.currentContext?.findRenderObject();
      if (renderObject is RenderRepaintBoundary) {
        final image = await renderObject.toImage(pixelRatio: 2.5);
        final byteData =
            await image.toByteData(format: ui.ImageByteFormat.png);
        if (byteData != null) {
          final bytes = byteData.buffer.asUint8List();
          await Share.shareXFiles(
            [XFile.fromData(bytes, mimeType: 'image/png')],
            text: shareText,
            fileNameOverrides: ['frame_by_frame_sonuc.png'],
          );
          return;
        }
      }
    } catch (_) {
      // Fallback to plain text sharing / clipboard on unsupported platforms.
    }

    try {
      await Share.share(shareText);
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: shareText));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Maç sonucu panoya kopyalandı.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final accentColor = highlightGold ? AppTokens.gold : AppTokens.accent;

    return RepaintBoundary(
      key: boundaryKey,
      child: Container(
        padding: const EdgeInsets.all(AppTokens.xl),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              accentColor.withValues(alpha: .16),
              AppTokens.surface,
              AppTokens.bg,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(AppTokens.radiusXl),
          border: Border.all(
            color: accentColor.withValues(alpha: .45),
            width: 1.2,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const CinemaFilmStripBar(color: AppTokens.borderStrong),
            const SizedBox(height: AppTokens.md),
            Row(
              children: [
                const CinemaBrandMark(size: 32),
                const SizedBox(width: AppTokens.sm),
                Expanded(
                  child: Text(
                    'FRAME BY FRAME',
                    style: AppTokens.mono(
                      size: 11,
                      weight: FontWeight.w800,
                      color: AppTokens.textPrimary,
                      letterSpacing: 1.8,
                    ),
                  ),
                ),
                if (badgeText != null)
                  CinemaStatusPill(
                    label: badgeText!,
                    color: accentColor,
                    backgroundColor: accentColor.withValues(alpha: .16),
                    useMono: true,
                  ),
              ],
            ),
            const SizedBox(height: AppTokens.lg),
            Text(
              headline,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: AppTokens.xs),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: AppTokens.serifItalic(size: 13),
            ),
            const SizedBox(height: AppTokens.lg),
            Container(
              padding: const EdgeInsets.all(AppTokens.lg),
              decoration: BoxDecoration(
                color: AppTokens.bg.withValues(alpha: .75),
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                border: Border.all(color: AppTokens.border),
              ),
              child: opponentName == null
                  ? Column(
                      children: [
                        Text(
                          myName,
                          style: const TextStyle(
                            color: AppTokens.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$myScore',
                          style: AppTokens.mono(
                            size: 36,
                            weight: FontWeight.w800,
                            color: accentColor,
                            letterSpacing: 0,
                          ),
                        ),
                        Text(
                          'PUAN',
                          style: AppTokens.mono(
                            size: 10,
                            color: AppTokens.textMuted,
                          ),
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                myName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppTokens.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '$myScore',
                                style: AppTokens.mono(
                                  size: 28,
                                  weight: FontWeight.w800,
                                  color: highlightGold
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
                                opponentName!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppTokens.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${opponentScore ?? 0}',
                                style: AppTokens.mono(
                                  size: 28,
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
            const SizedBox(height: AppTokens.md),
            const CinemaFilmStripBar(color: AppTokens.borderStrong),
          ],
        ),
      ),
    );
  }
}
