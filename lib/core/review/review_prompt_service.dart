import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../ads/interstitial_ad_service.dart';
import '../analytics/analytics_service.dart';
import 'review_prompt_policy.dart';

const _firstLaunchAtKey = 'review_first_launch_at';
const _launchCountKey = 'review_launch_count';
const _lastPromptedAtKey = 'review_last_prompted_at';
const _linkOpenedKey = 'review_link_opened';

/// 1.0.8までの「一度だけ依頼する」方式で使っていた記録。
const _legacyPromptedKey = 'review_prompt_already_shown';

/// ストアレビュー依頼を、満足度の高い瞬間（クリアの記録・5件目の記録・シェア完了）の
/// 後に出す。入力の邪魔をしないよう、その場では[requestLater]で予約だけしておき、
/// ホーム（タブ画面）に戻ってから[promptIfRequested]で実際に依頼する。
/// 出してよい条件は[ReviewPromptPolicy]を参照。
class ReviewPromptService {
  ReviewPromptService(this._ref);

  final Ref _ref;
  bool _requested = false;

  /// アプリの起動ごとに1回呼ぶ。
  Future<void> recordLaunch() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now().toIso8601String();
    await prefs.setInt(_launchCountKey, (prefs.getInt(_launchCountKey) ?? 0) + 1);
    if (!prefs.containsKey(_firstLaunchAtKey)) {
      await prefs.setString(_firstLaunchAtKey, now);
    }
    // 旧方式で依頼済みの人は依頼日が分からないため、今日依頼したものとして間隔を空ける。
    if (prefs.getBool(_legacyPromptedKey) ?? false) {
      await prefs.setString(_lastPromptedAtKey, now);
      await prefs.remove(_legacyPromptedKey);
    }
  }

  void requestLater() => _requested = true;

  /// 予約があり、条件を満たしていれば依頼する。満たさない場合は予約を捨てる
  /// （時間が経ってから関係のない場面で出さないため）。
  Future<void> promptIfRequested() async {
    if (!_requested) return;
    _requested = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now();
      if (!ReviewPromptPolicy.canPrompt(
        now: now,
        firstLaunchAt: _readDate(prefs, _firstLaunchAtKey),
        launchCount: prefs.getInt(_launchCountKey) ?? 0,
        lastPromptedAt: _readDate(prefs, _lastPromptedAtKey),
        lastFullScreenAdAt: InterstitialAdService.lastClosedAt,
        hasOpenedReviewLink: prefs.getBool(_linkOpenedKey) ?? false,
      )) {
        return;
      }
      final inAppReview = InAppReview.instance;
      if (!await inAppReview.isAvailable()) return;
      await prefs.setString(_lastPromptedAtKey, now.toIso8601String());
      await _ref.read(appAnalyticsProvider).logReviewPrompted();
      await inAppReview.requestReview();
    } catch (error, stackTrace) {
      debugPrint('review prompt failed: $error\n$stackTrace');
    }
  }

  /// 設定画面からストアのレビュー画面を開いた人には、以後依頼しない。
  Future<void> markReviewLinkOpened() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_linkOpenedKey, true);
  }

  static DateTime? _readDate(SharedPreferences prefs, String key) =>
      DateTime.tryParse(prefs.getString(key) ?? '');
}

final reviewPromptServiceProvider = Provider<ReviewPromptService>((ref) {
  return ReviewPromptService(ref);
});
