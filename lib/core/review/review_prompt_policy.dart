/// ストアレビュー依頼を出してよいかの判定（保存先やプラグインに依存しない純粋関数）。
class ReviewPromptPolicy {
  const ReviewPromptPolicy._();

  static const minDaysSinceFirstLaunch = 7;
  static const minLaunchCount = 3;
  static const minDaysBetweenPrompts = 90;

  /// 全画面広告を閉じた直後は、広告への不満がそのまま評価に向かいやすいため避ける。
  static const quietAfterAd = Duration(minutes: 1);

  static bool canPrompt({
    required DateTime now,
    required DateTime? firstLaunchAt,
    required int launchCount,
    required DateTime? lastPromptedAt,
    required DateTime? lastFullScreenAdAt,
    required bool hasOpenedReviewLink,
  }) {
    if (hasOpenedReviewLink || firstLaunchAt == null) return false;
    if (launchCount < minLaunchCount) return false;
    if (now.difference(firstLaunchAt).inDays < minDaysSinceFirstLaunch) {
      return false;
    }
    if (lastPromptedAt != null &&
        now.difference(lastPromptedAt).inDays < minDaysBetweenPrompts) {
      return false;
    }
    return lastFullScreenAdAt == null ||
        now.difference(lastFullScreenAdAt) >= quietAfterAd;
  }
}
