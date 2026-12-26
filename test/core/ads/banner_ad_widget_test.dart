import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
// ignore: implementation_imports
import 'package:google_mobile_ads/src/ad_instance_manager.dart';
import 'package:savepoint/core/ads/banner_ad_widget.dart';

void main() {
  final calls = <String>[];

  setUp(() {
    calls.clear();
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(instanceManager.channel, (call) async {
          calls.add(call.method);
          return call.method == 'AdSize#getLargeAnchoredAdaptiveBannerAdSize'
              ? 60
              : null;
        });
  });

  Widget app(int index, {ValueChanged<double>? onHeight}) => MaterialApp(
    home: Scaffold(
      body: IndexedStack(
        index: index,
        children: [
          const SizedBox.expand(),
          Column(
            children: [
              const Expanded(child: SizedBox.expand()),
              BannerAdWidget(onHeightChanged: onHeight),
            ],
          ),
        ],
      ),
    ),
  );

  testWidgets('隠れているタブでは広告をリクエストしない', (tester) async {
    await tester.pumpWidget(app(0));
    await tester.pumpAndSettle();
    expect(calls, isNot(contains('loadBannerAd')));

    await tester.pumpWidget(app(1));
    await tester.pumpAndSettle();
    expect(calls, contains('loadBannerAd'));
  });

  testWidgets('広告が届く前から高さを確保し、キーボード表示中は隠す', (tester) async {
    addTearDown(tester.view.reset);
    var height = 0.0;
    await tester.pumpWidget(app(1, onHeight: (h) => height = h));
    await tester.pumpAndSettle();

    expect(find.byType(AdWidget), findsNothing);
    expect(tester.getSize(find.byType(BannerAdWidget)).height, 92);
    expect(height, 92);

    tester.view.viewInsets = const FakeViewPadding(bottom: 600);
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(BannerAdWidget)).height, 0);
    expect(height, 0);
  });
}
