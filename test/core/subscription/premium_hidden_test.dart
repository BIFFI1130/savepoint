import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savepoint/core/preferences/content_filter_prefs.dart';
import 'package:savepoint/core/subscription/subscription_providers.dart';
import 'package:savepoint/core/widgets/advanced_filters_section.dart';
import 'package:savepoint/core/widgets/genre_filter_section.dart';
import 'package:savepoint/features/favorites/domain/favorite_game.dart';
import 'package:savepoint/features/favorites/presentation/providers/favorite_providers.dart';
import 'package:savepoint/features/favorites/presentation/screens/favorite_games_edit_screen.dart';
import 'package:savepoint/features/game_log/domain/game_log.dart';
import 'package:savepoint/features/game_log/presentation/providers/log_providers.dart';
import 'package:savepoint/features/game_search/domain/game.dart';
import 'package:savepoint/features/game_search/presentation/screens/game_search_screen.dart';
import 'package:savepoint/features/settings/presentation/screens/settings_screen.dart';
import 'package:savepoint/features/summary/presentation/screens/summary_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 販売を見送っている間、未購入の人にプレミアムの案内を一切出さないこと、
/// すでに権利を持つ人は今までどおり使えることを確かめる。
void main() {
  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    required bool premium,
    List<Override> overrides = const [],
  }) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    tester.view.physicalSize = const Size(400, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          isAdFreeProvider.overrideWithValue(premium),
          ...overrides,
        ],
        child: MaterialApp(home: child),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  void expectNoPremiumHints() {
    expect(find.textContaining('サブスク'), findsNothing);
    expect(find.textContaining('プレミアム'), findsNothing);
    expect(find.byIcon(Icons.lock_outline), findsNothing);
    expect(find.byIcon(Icons.workspace_premium_outlined), findsNothing);
  }

  test('販売は止めてある', () => expect(premiumSalesEnabled, isFalse));

  testWidgets('設定: 未購入なら「プレミアム」を出さない', (tester) async {
    await pump(tester, const SettingsScreen(), premium: false);
    expect(find.text('通知'), findsOneWidget);
    expectNoPremiumHints();
  });

  testWidgets('設定: 権利を持つ人には出す', (tester) async {
    await pump(tester, const SettingsScreen(), premium: true);
    expect(find.text('プレミアム'), findsOneWidget);
  });

  for (final premium in [false, true]) {
    testWidgets('ジャンル絞り込み: premium=$premium', (tester) async {
      await pump(
        tester,
        Scaffold(
          body: SingleChildScrollView(
            child: GenreFilterSection(
              selectedGenres: const {},
              onToggle: (_) {},
            ),
          ),
        ),
        premium: premium,
      );
      expect(
        find.text('ジャンルから探す'),
        premium ? findsOneWidget : findsNothing,
      );
      expectNoPremiumHints();
    });

    testWidgets('検索の並べ替え: premium=$premium', (tester) async {
      await pump(tester, const GameSearchScreen(), premium: premium);
      await tester.tap(find.text('発売時期順').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('辞書順'), findsWidgets);
      expect(find.text('人気順'), premium ? findsWidgets : findsNothing);
      expectNoPremiumHints();
    });

    testWidgets('まとめの詳細統計: premium=$premium', (tester) async {
      final now = DateTime.now();
      await pump(
        tester,
        const SummaryScreen(),
        premium: premium,
        overrides: [
          myLogsProvider.overrideWith(
            (ref) async => [
              GameLogWithGame(
                log: GameLog(
                  id: 'a',
                  gameId: 1,
                  status: GameLogStatus.played,
                  rating: 4,
                  createdAt: now,
                  updatedAt: now,
                ),
                game: const Game(id: 1, name: 'Game', genres: ['Adventure']),
              ),
            ],
          ),
        ],
      );
      expect(find.text('この期間に記録した作品'), findsOneWidget);
      expect(find.text('詳細統計'), premium ? findsOneWidget : findsNothing);
      expectNoPremiumHints();
    });
  }

  testWidgets('推しゲー: 上限に達しても加入の案内を出さない', (tester) async {
    await pump(
      tester,
      const FavoriteGamesEditScreen(),
      premium: false,
      overrides: [
        myFavoritesProvider.overrideWith(
          (ref) async => [
            for (var i = 1; i <= 5; i++)
              FavoriteGameEntry(
                userId: 'u',
                gameId: i,
                gameName: 'Game $i',
                position: i,
                favoritesRanked: true,
                createdAt: DateTime(2026, 1, i),
              ),
          ],
        ),
      ],
    );
    expect(find.text('最大5件まで登録できます'), findsOneWidget);
    expectNoPremiumHints();
  });

  testWidgets('出せる条件が無い時は「詳しい条件」を出さない', (tester) async {
    await pump(
      tester,
      Scaffold(
        body: AdvancedFiltersSection(
          includeAdult: false,
          onIncludeAdultChanged: (_) {},
          showAdultOption: false,
        ),
      ),
      premium: false,
    );
    expect(find.text('詳しい条件'), findsNothing);
  });
}
