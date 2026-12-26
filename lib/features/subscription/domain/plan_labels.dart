import 'package:purchases_flutter/purchases_flutter.dart';

/// 価格に添える課金周期（例: 「月」）。買い切りや周期が不明な場合はnull。
String? billingPeriodLabel(PackageType type) => switch (type) {
  PackageType.weekly => '週',
  PackageType.monthly => '月',
  PackageType.twoMonth => '2か月',
  PackageType.threeMonth => '3か月',
  PackageType.sixMonth => '6か月',
  PackageType.annual => '年',
  PackageType.lifetime || PackageType.custom || PackageType.unknown => null,
};

/// 購入ボタンの文言。自動更新のプランは、いくらがどの周期でかかるかを必ず示す。
String priceLabel(String price, PackageType type) {
  final period = billingPeriodLabel(type);
  return period == null ? price : '$price / $period';
}

/// プラン一覧の下に表示する注意書き。実際に表示しているプランの種類と、
/// 無料トライアルの有無に応じて文言を出し分ける。
String planDisclaimer({
  required bool hasSubscription,
  required bool hasTrial,
  required bool hasLifetime,
}) => [
  if (hasSubscription)
    '自動更新のプランは、期間終了の24時間前までに解約しない限り、同じ価格で自動更新されます。'
        '${hasTrial ? '無料トライアル終了後は自動的に課金が開始されます。' : ''}'
        'iOSではApp Storeの「サブスクリプション」、AndroidではGoogle Playの'
        '「お支払いと定期購入」から、いつでも解約できます。',
  if (hasLifetime) '「買い切り」プランは一度のお支払いで、以降自動更新・追加課金は発生しません。',
  if (hasSubscription && hasLifetime)
    '自動更新のプランをご利用中に「買い切り」を購入しても、自動更新は止まりません。'
        '別途、解約の手続きをしてください。',
].join('\n');
