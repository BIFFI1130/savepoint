import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savepoint/features/game_log/domain/game_log.dart';
import 'package:savepoint/features/game_log/presentation/providers/log_providers.dart';
import 'package:savepoint/features/game_log/presentation/screens/clear_card_screen.dart';
import 'package:savepoint/features/game_log/presentation/widgets/clear_share_card.dart';
import 'package:savepoint/features/game_search/domain/game.dart';
import 'package:savepoint/features/game_search/presentation/providers/game_search_providers.dart';

void main() {
  group('trimComment', () {
    test('空白だけの感想は無しとして扱い、改行は1つの空白にする', () {
      expect(ClearShareCard.trimComment(null), isNull);
      expect(ClearShareCard.trimComment(' \n '), isNull);
      expect(ClearShareCard.trimComment('最高\n\nだった'), '最高 だった');
    });

    test('60文字を超えたら省略し、絵文字を壊さない', () {
      expect(ClearShareCard.trimComment('あ' * 60), 'あ' * 60);
      final trimmed = ClearShareCard.trimComment('👨‍👩‍👧' * 61)!;
      expect(trimmed, '${'👨‍👩‍👧' * 59}…');
    });
  });

  Future<void> pumpScreen(
    WidgetTester tester, {
    required bool hasSpoiler,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = const Size(375, 667);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final at = DateTime(2026, 12, 26, 12);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          gameDetailsProvider(1).overrideWith(
            (ref) async => Game(id: 1, name: 'とても長いタイトルのゲーム名' * 5),
          ),
          existingLogProvider(1).overrideWith(
            (ref) async => GameLog(
              id: 'log',
              gameId: 1,
              status: GameLogStatus.played,
              rating: 4.5,
              reviewText: '泣いた。' * 30,
              hasSpoiler: hasSpoiler,
              isCleared: true,
              createdAt: at,
              updatedAt: at,
            ),
          ),
        ],
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: const ClearCardScreen(gameId: 1),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder commentOnCard() => find.descendant(
    of: find.byType(ClearShareCard),
    matching: find.textContaining('泣いた'),
  );

  testWidgets('長い内容・文字サイズ2倍でもはみ出さず、4:5で描画する', (tester) async {
    await pumpScreen(tester, hasSpoiler: false, textScale: 2);
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(ClearShareCard)), const Size(360, 450));
    expect(find.text('記録日 2026.12.26'), findsOneWidget);
    expect(commentOnCard(), findsOneWidget);
  });

  testWidgets('ネタバレありの感想は、選ぶまでカードに載せない', (tester) async {
    await pumpScreen(tester, hasSpoiler: true);
    expect(commentOnCard(), findsNothing);
    await tester.scrollUntilVisible(find.byType(Switch), 100);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(commentOnCard(), findsOneWidget);
  });
}
