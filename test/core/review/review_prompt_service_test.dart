import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savepoint/core/analytics/analytics_service.dart';
import 'package:savepoint/core/review/review_prompt_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAnalytics implements AppAnalytics {
  @override
  Future<void> logReviewPrompted() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dev.britannio.in_app_review');
  late int requests;
  late ReviewPromptService service;

  void setUpWith(Map<String, Object> values) {
    SharedPreferences.setMockInitialValues(values);
    requests = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'requestReview') requests++;
          return call.method == 'isAvailable' ? true : null;
        });
    final container = ProviderContainer(
      overrides: [appAnalyticsProvider.overrideWithValue(_FakeAnalytics())],
    );
    addTearDown(container.dispose);
    service = container.read(reviewPromptServiceProvider);
  }

  final eligible = <String, Object>{
    'review_first_launch_at': DateTime.now()
        .subtract(const Duration(days: 30))
        .toIso8601String(),
    'review_launch_count': 5,
  };

  test('予約がある時だけ依頼し、続けて予約しても90日は出さない', () async {
    setUpWith(eligible);
    await service.promptIfRequested();
    expect(requests, 0);

    service.requestLater();
    await service.promptIfRequested();
    service.requestLater();
    await service.promptIfRequested();
    expect(requests, 1);
  });

  test('旧方式で依頼済みの人には、更新直後に依頼しない', () async {
    setUpWith({...eligible, 'review_prompt_already_shown': true});
    await service.recordLaunch();
    service.requestLater();
    await service.promptIfRequested();
    expect(requests, 0);
  });

  test('設定からレビュー画面を開いた後は依頼しない', () async {
    setUpWith(eligible);
    await service.markReviewLinkOpened();
    service.requestLater();
    await service.promptIfRequested();
    expect(requests, 0);
  });
}
