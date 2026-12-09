import 'package:material_ui/material_ui.dart';

import '../models/category.dart';
import '../models/room_settings.dart';
import '../theme/app_tokens.dart';
import '../widgets/cinema_widgets.dart';
import 'solo_game_screen.dart';
import 'waiting_screen.dart';

class CategoryScreen extends StatelessWidget {
  const CategoryScreen({
    super.key,
    required this.mode,
    this.uid,
    this.roomSettings = const RoomSettings(),
  });

  final PlayMode mode;
  final String? uid;
  final RoomSettings roomSettings;

  @override
  Widget build(BuildContext context) {
    final title = switch (mode) {
      PlayMode.random => 'Rakip bul',
      PlayMode.friendCreate => 'Oda oluştur',
      PlayMode.solo => 'Tek kişilik oyna',
    };
    final eyebrow = switch (mode) {
      PlayMode.random => 'RASTGELE EŞLEŞME',
      PlayMode.friendCreate => 'ARKADAŞ ODASI',
      PlayMode.solo => 'TEK KİŞİLİK MOD',
    };
    final subtitle = switch (mode) {
      PlayMode.random => 'Aynı kategoriyi seçen başka bir oyuncuyla eşleş.',
      PlayMode.friendCreate => 'Arkadaşınla yarışacağın kategoriyi seç.',
      PlayMode.solo => 'İnternet gerekmez · 10 soru · Açıklamalı pratik',
    };

    final posterCategories = CinemaCategory.primaryCategories;

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: CinemaSpotlightBackdrop(
        intensity: 0.14,
        child: SafeArea(
          top: false,
          child: CinemaResponsiveBody(
            builder: (context, padding) => ListView(
              padding: padding,
              children: [
                CinemaSectionHeader(
                  eyebrow: eyebrow,
                  title: 'Kategori seç',
                ),
                const SizedBox(height: AppTokens.xs),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppTokens.textSecondary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: AppTokens.xl),
                _CountrySpotlightBanner(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => CountryCategoryScreen(
                          mode: mode,
                          uid: uid,
                          roomSettings: roomSettings,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppTokens.md),
                _FeaturedPosterBanner(
                  category: CinemaCategory.quotesCategory,
                  badgeLabel: '30 REPLİK · TR & DÜNYA',
                  onTap: () => _openCategoryForMode(
                    context,
                    mode: mode,
                    uid: uid,
                    category: CinemaCategory.quotesCategory,
                    roomSettings: roomSettings,
                  ),
                ),
                const SizedBox(height: AppTokens.lg),
                _PosterGrid(
                  categories: posterCategories,
                  onSelect: (category) => _openCategoryForMode(
                    context,
                    mode: mode,
                    uid: uid,
                    category: category,
                    roomSettings: roomSettings,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class CountryCategoryScreen extends StatelessWidget {
  const CountryCategoryScreen({
    super.key,
    required this.mode,
    this.uid,
    this.roomSettings = const RoomSettings(),
  });

  final PlayMode mode;
  final String? uid;
  final RoomSettings roomSettings;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ülke Sinemaları')),
      body: CinemaSpotlightBackdrop(
        glowColor: CinemaCategory.countriesGroup.color,
        intensity: 0.14,
        child: SafeArea(
          top: false,
          child: CinemaResponsiveBody(
            builder: (context, padding) => ListView(
              padding: padding,
              children: [
                const CinemaSectionHeader(
                  eyebrow: 'DÜNYA SİNEMASI',
                  title: 'Bir ülke sineması seç',
                ),
                const SizedBox(height: AppTokens.xs),
                const Text(
                  'İster tek bir ülkenin klasiklerini, ister tüm ülkelerden karma soruları seç.',
                  style: TextStyle(
                    color: AppTokens.textSecondary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: AppTokens.xl),
                _FeaturedPosterBanner(
                  category: CinemaCategory.countriesMixed,
                  badgeLabel: '12 ÜLKEDEN KARMA',
                  onTap: () => _openCategoryForMode(
                    context,
                    mode: mode,
                    uid: uid,
                    category: CinemaCategory.countriesMixed,
                    roomSettings: roomSettings,
                  ),
                ),
                const SizedBox(height: AppTokens.lg),
                _PosterGrid(
                  categories: CinemaCategory.countryCategories,
                  onSelect: (category) => _openCategoryForMode(
                    context,
                    mode: mode,
                    uid: uid,
                    category: category,
                    roomSettings: roomSettings,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CountrySpotlightBanner extends StatelessWidget {
  const _CountrySpotlightBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final category = CinemaCategory.countriesGroup;
    const sampleCodes = ['TR', 'IR', 'JP', 'KR', 'FR', 'IT', '+6'];

    return Semantics(
      button: true,
      label: '${category.title}. ${category.subtitle}',
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTokens.radiusXl),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(AppTokens.xl),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                category.color.withValues(alpha: .20),
                AppTokens.surface,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(AppTokens.radiusXl),
            border: Border.all(
              color: category.color.withValues(alpha: .42),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: category.color.withValues(alpha: .16),
                        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                        border: Border.all(
                          color: category.color.withValues(alpha: .35),
                        ),
                      ),
                      child: Icon(category.icon, color: category.color),
                    ),
                  ),
                  const SizedBox(width: AppTokens.sm),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: CinemaStatusPill(
                        label: '12 ÜLKE · KARMA',
                        color: category.color,
                        backgroundColor: category.color.withValues(alpha: .14),
                        useMono: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTokens.sm),
                  const ExcludeSemantics(
                    child: Icon(
                      Icons.chevron_right_rounded,
                      color: AppTokens.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.lg),
              Text(
                category.title,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              Text(
                category.subtitle,
                style: const TextStyle(
                  color: AppTokens.textSecondary,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: AppTokens.md),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: sampleCodes
                    .map(
                      (code) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppTokens.bg.withValues(alpha: .65),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppTokens.borderStrong),
                        ),
                        child: Text(
                          code,
                          style: AppTokens.mono(
                            size: 10,
                            color: AppTokens.textPrimary,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeaturedPosterBanner extends StatelessWidget {
  const _FeaturedPosterBanner({
    required this.category,
    required this.badgeLabel,
    required this.onTap,
  });

  final CinemaCategory category;
  final String badgeLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CinemaCard(
      onTap: onTap,
      semanticsLabel: '${category.title}. $badgeLabel',
      backgroundColor: AppTokens.surfaceElevated,
      borderColor: category.color.withValues(alpha: .42),
      padding: const EdgeInsets.all(AppTokens.lg),
      child: Row(
        children: [
          ExcludeSemantics(
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: category.color.withValues(alpha: .16),
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                border: Border.all(
                  color: category.color.withValues(alpha: .35),
                ),
              ),
              child: Icon(category.icon, color: category.color),
            ),
          ),
          const SizedBox(width: AppTokens.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  badgeLabel,
                  style: AppTokens.mono(
                    size: 10,
                    color: category.color,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  category.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: AppTokens.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  category.subtitle,
                  style: const TextStyle(
                    color: AppTokens.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppTokens.sm),
          const ExcludeSemantics(
            child: Icon(
              Icons.chevron_right_rounded,
              color: AppTokens.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _PosterGrid extends StatelessWidget {
  const _PosterGrid({
    required this.categories,
    required this.onSelect,
  });

  final List<CinemaCategory> categories;
  final ValueChanged<CinemaCategory> onSelect;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return LayoutBuilder(
      builder: (context, constraints) {
        final singleColumn = constraints.maxWidth < 330 || textScale > 1.45;
        if (singleColumn) {
          return Column(
            children: categories
                .map(
                  (category) => Padding(
                    padding: const EdgeInsets.only(bottom: AppTokens.md),
                    child: _PosterTile(
                      category: category,
                      onTap: () => onSelect(category),
                    ),
                  ),
                )
                .toList(),
          );
        }

        final rows = <Widget>[];
        for (var i = 0; i < categories.length; i += 2) {
          final first = categories[i];
          final second = i + 1 < categories.length ? categories[i + 1] : null;
          rows.add(
            Padding(
              padding: EdgeInsets.only(
                bottom: i + 2 < categories.length ? AppTokens.md : 0,
              ),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _PosterTile(
                        category: first,
                        onTap: () => onSelect(first),
                      ),
                    ),
                    const SizedBox(width: AppTokens.md),
                    Expanded(
                      child: second == null
                          ? const SizedBox.shrink()
                          : _PosterTile(
                              category: second,
                              onTap: () => onSelect(second),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        return Column(children: rows);
      },
    );
  }
}

class _PosterTile extends StatelessWidget {
  const _PosterTile({
    required this.category,
    required this.onTap,
  });

  final CinemaCategory category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${category.title}. ${category.subtitle}',
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(AppTokens.lg),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                category.color.withValues(alpha: .16),
                AppTokens.surface,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(AppTokens.radiusLg),
            border: Border.all(
              color: category.color.withValues(alpha: .30),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: category.color.withValues(alpha: .18),
                        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                        border: Border.all(
                          color: category.color.withValues(alpha: .35),
                        ),
                      ),
                      child: Icon(category.icon, color: category.color, size: 20),
                    ),
                  ),
                  const Spacer(),
                  if (category.shortCode != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppTokens.bg.withValues(alpha: .60),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: category.color.withValues(alpha: .35),
                        ),
                      ),
                      child: Text(
                        category.shortCode!,
                        style: AppTokens.mono(
                          size: 10,
                          color: category.color,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppTokens.lg),
              Text(
                category.title,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  height: 1.2,
                  color: AppTokens.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                category.subtitle,
                style: const TextStyle(
                  color: AppTokens.textSecondary,
                  fontSize: 12,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void _openCategoryForMode(
  BuildContext context, {
  required PlayMode mode,
  required String? uid,
  required CinemaCategory category,
  RoomSettings roomSettings = const RoomSettings(),
}) {
  if (mode == PlayMode.solo) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SoloGameScreen(category: category),
      ),
    );
    return;
  }

  if (uid == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Çevrim içi oyun için Firebase oturumu gerekli.'),
      ),
    );
    return;
  }

  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => WaitingScreen(
        categoryId: category.id,
        uid: uid,
        createRoom: mode == PlayMode.friendCreate,
        roomSettings: roomSettings,
      ),
    ),
  );
}
