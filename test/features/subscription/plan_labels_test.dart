import 'package:flutter_test/flutter_test.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:savepoint/features/subscription/domain/plan_labels.dart';

void main() {
  test('自動更新のプランは価格に周期を添え、買い切りは価格だけにする', () {
    expect(priceLabel('¥300', PackageType.monthly), '¥300 / 月');
    expect(priceLabel('¥1,000', PackageType.lifetime), '¥1,000');
  });

  test('注意書きは、表示しているプランと無料トライアルの有無に合わせる', () {
    final both = planDisclaimer(
      hasSubscription: true,
      hasTrial: false,
      hasLifetime: true,
    );
    expect(both, contains('自動更新されます'));
    expect(both, contains('自動更新は止まりません'));
    expect(both, isNot(contains('無料トライアル')));

    expect(
      planDisclaimer(hasSubscription: true, hasTrial: true, hasLifetime: false),
      contains('無料トライアル終了後'),
    );
    expect(
      planDisclaimer(hasSubscription: false, hasTrial: false, hasLifetime: true),
      isNot(contains('解約')),
    );
  });
}
