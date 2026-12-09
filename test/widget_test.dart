import 'package:flutter_test/flutter_test.dart';
import 'package:frame_by_frame/app.dart';
import 'package:frame_by_frame/models/category.dart';
import 'package:frame_by_frame/screens/bot_game_screen.dart';
import 'package:frame_by_frame/screens/category_screen.dart';
import 'package:frame_by_frame/screens/mistake_review_screen.dart';
import 'package:frame_by_frame/screens/profile_screen.dart';
import 'package:frame_by_frame/screens/quote_game_screen.dart';
import 'package:frame_by_frame/screens/solo_game_screen.dart';
import 'package:frame_by_frame/services/local_stats_service.dart';
import 'package:frame_by_frame/theme/app_tokens.dart';
import 'package:frame_by_frame/widgets/cinema_widgets.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('home shows multiplayer and solo modes without XP clutter',
      (tester) async {
    await tester.pumpWidget(const FrameByFrameApp(firebaseReady: false));
    await tester.pump();

    expect(find.text('FRAME BY FRAME'), findsOneWidget);
    expect(find.text('Rastgele rakip bul'), findsOneWidget);
    expect(find.text('Arkadaşınla oyna'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Tek kişilik oyna'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Tek kişilik oyna'), findsOneWidget);

    expect(find.textContaining('XP'), findsNothing);
    expect(find.textContaining('Seviye'), findsNothing);
    expect(find.textContaining('Günlük hedef'), findsNothing);
  });

  testWidgets('category screen groups countries under Ülke Sinemaları',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: const CategoryScreen(mode: PlayMode.random, uid: 'test-uid'),
      ),
    );

    expect(find.text('Genel Sinema'), findsOneWidget);
    expect(find.text('Yönetmenler'), findsOneWidget);
    expect(find.text('Oscar Ödülleri'), findsOneWidget);
    expect(find.text('Ülke Sinemaları'), findsOneWidget);
    expect(find.text('Replikler'), findsOneWidget);
    expect(find.text('Karışık'), findsOneWidget);

    expect(find.text('Türk Sineması'), findsNothing);
    expect(find.text('İran Sineması'), findsNothing);

    await tester.tap(find.text('Ülke Sinemaları'));
    await tester.pumpAndSettle();

    expect(find.text('Tüm Ülkeler (Karışık)'), findsOneWidget);
    expect(find.text('Türk Sineması'), findsOneWidget);
    expect(find.text('İran Sineması'), findsOneWidget);
  });

  testWidgets('small phone (375px) + 1.6x text scale renders without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(375, 667);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(1.6)),
        child: FrameByFrameApp(firebaseReady: false),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const CategoryScreen(mode: PlayMode.solo, uid: null),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: SoloGameScreen(category: CinemaCategory.primaryCategories.first),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('landscape and tablet widths constrain readable measure cleanly',
      (tester) async {
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // Landscape phone
    tester.view.physicalSize = const Size(844, 390);
    await tester.pumpWidget(const FrameByFrameApp(firebaseReady: false));
    await tester.pump();
    expect(tester.takeException(), isNull);

    // Tablet
    tester.view.physicalSize = const Size(1024, 768);
    await tester.pumpWidget(const FrameByFrameApp(firebaseReady: false));
    await tester.pump();
    expect(tester.takeException(), isNull);

    final heroBox = tester.getSize(find.text('Arkadaşınla oyna').first);
    expect(heroBox.width, lessThanOrEqualTo(AppTokens.maxContentWidth));
  });

  testWidgets('reduced motion disables AnimatedContainer transitions',
      (tester) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: Column(
              children: [
                const CinemaCard(child: Text('Kart')),
                CinemaAnswerOption(
                  index: 0,
                  label: 'Orson Welles',
                  state: AnswerVisualState.selected,
                  onTap: () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final containers = tester
        .widgetList<AnimatedContainer>(find.byType(AnimatedContainer))
        .toList();
    expect(containers, isNotEmpty);
    for (final c in containers) {
      expect(c.duration, Duration.zero);
    }
  });

  testWidgets('interactive targets meet 48dp Android touch target minimum',
      (tester) async {
    final semantics = tester.ensureSemantics();

    await tester.pumpWidget(const FrameByFrameApp(firebaseReady: false));
    await tester.pump();

    final profileSize = tester.getSize(find.byTooltip('Profili aç'));
    expect(profileSize.width, greaterThanOrEqualTo(48));
    expect(profileSize.height, greaterThanOrEqualTo(48));

    final buttonFinder = find.ancestor(
      of: find.text('Rastgele rakip bul'),
      matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
    );
    final buttonSize = tester.getSize(buttonFinder);
    expect(buttonSize.height, greaterThanOrEqualTo(48));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: CinemaAnswerOption(
            index: 1,
            label: 'Federico Fellini',
            state: AnswerVisualState.idle,
            onTap: () {},
          ),
        ),
      ),
    );
    final optionSize = tester.getSize(find.byType(CinemaAnswerOption));
    expect(optionSize.height, greaterThanOrEqualTo(48));
    semantics.dispose();
  });

  testWidgets('home shows quote mode and QuoteGameScreen renders at 375px + 1.6x',
      (tester) async {
    tester.view.physicalSize = const Size(375, 667);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const FrameByFrameApp(firebaseReady: false));
    await tester.pump();
    await tester.scrollUntilVisible(
      find.text('Replikten film bil'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Replikten film bil'), findsOneWidget);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const QuoteGameScreen(),
        ),
      ),
    );
    for (var i = 0;
        i < 30 && find.text('REPLİKTEN FİLM BİL').evaluate().isEmpty;
        i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    expect(tester.takeException(), isNull);
    expect(find.text('REPLİKTEN FİLM BİL'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Karakter (-30)'),
      160,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Karakter (-30)'));
    await tester.pump();
    expect(find.text('Karakter (-30)'), findsOneWidget);

    await tester.tap(find.text('Karakter (-30)'));
    await tester.pump();
    expect(find.text('Karakter açık'), findsOneWidget);
  });

  testWidgets(
      'ProfileScreen, MistakeReviewScreen, and BotGameScreen render at 375px + 1.6x',
      (tester) async {
    await LocalStatsService.resetForTesting();
    tester.view.physicalSize = const Size(375, 667);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const ProfileScreen(firebaseReady: false, uid: null),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('İZLEYİCİ'), findsOneWidget);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const MistakeReviewScreen(),
        ),
      ),
    );
    for (var i = 0;
        i < 20 && find.text('Hata defterin tertemiz!').evaluate().isEmpty;
        i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    expect(tester.takeException(), isNull);
    expect(find.text('Hata defterin tertemiz!'), findsOneWidget);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const BotGameScreen(categoryId: 'general'),
        ),
      ),
    );
    for (var i = 0;
        i < 20 && find.text('1V1 SİNEFİL BOT').evaluate().isEmpty;
        i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    expect(tester.takeException(), isNull);
    expect(find.text('1V1 SİNEFİL BOT'), findsOneWidget);
  });
}
