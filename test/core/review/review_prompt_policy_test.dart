import 'package:flutter_test/flutter_test.dart';
import 'package:savepoint/core/review/review_prompt_policy.dart';

void main() {
  final now = DateTime(2026, 12, 26, 12);

  bool canPrompt({
    Duration sinceFirstLaunch = const Duration(days: 7),
    int launches = 3,
    Duration? sinceLastPrompt,
    Duration? sinceAd,
    bool openedLink = false,
  }) => ReviewPromptPolicy.canPrompt(
    now: now,
    firstLaunchAt: now.subtract(sinceFirstLaunch),
    launchCount: launches,
    lastPromptedAt: sinceLastPrompt == null
        ? null
        : now.subtract(sinceLastPrompt),
    lastFullScreenAdAt: sinceAd == null ? null : now.subtract(sinceAd),
    hasOpenedReviewLink: openedLink,
  );

  test('7日・3回をちょうど満たすと依頼できる', () => expect(canPrompt(), isTrue));

  test('初回起動から7日未満、または起動3回未満では依頼しない', () {
    expect(
      canPrompt(sinceFirstLaunch: const Duration(days: 6, hours: 23)),
      isFalse,
    );
    expect(canPrompt(launches: 2), isFalse);
  });

  test('前回の依頼から90日空ける', () {
    expect(canPrompt(sinceLastPrompt: const Duration(days: 89)), isFalse);
    expect(canPrompt(sinceLastPrompt: const Duration(days: 90)), isTrue);
  });

  test('全画面広告を閉じた直後は依頼しない', () {
    expect(canPrompt(sinceAd: const Duration(seconds: 59)), isFalse);
    expect(canPrompt(sinceAd: const Duration(seconds: 60)), isTrue);
  });

  test('ストアのレビュー画面を開いた人には依頼しない', () {
    expect(canPrompt(openedLink: true), isFalse);
  });

  test('初回起動の記録が無ければ依頼しない', () {
    expect(
      ReviewPromptPolicy.canPrompt(
        now: now,
        firstLaunchAt: null,
        launchCount: 10,
        lastPromptedAt: null,
        lastFullScreenAdAt: null,
        hasOpenedReviewLink: false,
      ),
      isFalse,
    );
  });
}
