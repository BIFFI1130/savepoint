import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:savepoint/core/subscription/subscription_providers.dart';

class _Info extends Fake implements CustomerInfo {
  _Info(this.active);
  final bool active;

  @override
  EntitlementInfos get entitlements => _Entitlements(active);
}

class _Entitlements extends Fake implements EntitlementInfos {
  _Entitlements(this.isActive);
  final bool isActive;

  @override
  Map<String, EntitlementInfo> get active =>
      isActive ? {'ad_free': _Entitlement()} : const {};
}

class _Entitlement extends Fake implements EntitlementInfo {}

void main() {
  Future<bool> resolve(Stream<CustomerInfo?> stream) {
    final container = ProviderContainer(
      overrides: [customerInfoProvider.overrideWith((ref) => stream)],
    );
    addTearDown(container.dispose);
    return container.read(canShowLaunchAdProvider.future);
  }

  test('購入情報が遅れて届いても、購入済みの人には出さない', () async {
    final stream = Stream<CustomerInfo?>.fromFuture(
      Future.delayed(const Duration(milliseconds: 50), () => _Info(true)),
    );
    expect(await resolve(stream), isFalse);
  });

  test('未購入の人と、課金機能が無効な環境では今までどおり出す', () async {
    expect(await resolve(Stream.value(_Info(false))), isTrue);
    expect(await resolve(Stream.value(null)), isTrue);
  });

  test('購入情報を取得できない時は出さない', () async {
    expect(await resolve(Stream.error('offline')), isFalse);
  });
}
