import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/analytics/analytics_service.dart';
import '../../../../core/subscription/entitlements.dart';
import '../../../../core/subscription/subscription_providers.dart';
import '../../../../core/subscription/subscription_service.dart';
import '../../../../core/widgets/async_state_views.dart';
import '../../domain/plan_labels.dart';

const _privacyPolicyUrl =
    'https://biffi1130.github.io/savepoint/privacy-policy.html';
const _termsOfServiceUrl =
    'https://biffi1130.github.io/savepoint/terms-of-service.html';

Future<void> _openUrl(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null) return;
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}

/// 「広告を非表示にする」等の課金プランを提示し、購入・復元を行う画面。
/// RevenueCatのAPIキーが未設定の間（事前準備が未完了の間）は、クラッシュせず
/// 「準備中」の無効化状態を表示する。
class PaywallScreen extends ConsumerStatefulWidget {
  const PaywallScreen({super.key, this.source = 'unknown'});

  /// 遷移元の画面・導線を表す識別子(例: 'favorites_limit'、'genre_filter')。
  /// どの導線が購読に繋がりやすいかを計測するためAnalyticsイベントに添える。
  final String source;

  @override
  ConsumerState<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends ConsumerState<PaywallScreen> {
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    ref.read(appAnalyticsProvider).logPaywallShown(source: widget.source);
  }

  Future<void> _purchase(Package package) async {
    setState(() => _isProcessing = true);
    final productId = package.storeProduct.identifier;
    unawaited(
      ref.read(appAnalyticsProvider).logPaywallPurchaseTapped(
            source: widget.source,
            productId: productId,
          ),
    );
    try {
      await Purchases.purchase(PurchaseParams.package(package));
      ref.invalidate(customerInfoProvider);
      unawaited(
        ref.read(appAnalyticsProvider).logPaywallPurchaseSucceeded(
              source: widget.source,
              productId: productId,
            ),
      );
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('購入が完了しました')));
      }
    } on PlatformException catch (e) {
      final isCancelled =
          PurchasesErrorHelper.getErrorCode(e) ==
          PurchasesErrorCode.purchaseCancelledError;
      if (!isCancelled && mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('購入に失敗しました')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('購入に失敗しました')));
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _restore() async {
    setState(() => _isProcessing = true);
    unawaited(
      ref.read(appAnalyticsProvider).logPaywallRestoreTapped(source: widget.source),
    );
    try {
      final info = await Purchases.restorePurchases();
      final restored = info.entitlements.active.containsKey(Entitlements.adFree);
      ref.invalidate(customerInfoProvider);
      if (restored) {
        unawaited(
          ref
              .read(appAnalyticsProvider)
              .logPaywallRestoreSucceeded(source: widget.source),
        );
      }
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(
          SnackBar(
            content: Text(restored ? '購入情報を復元しました' : '復元できる購入が見つかりませんでした'),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('復元に失敗しました')));
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  /// 無料トライアル期間のバッジ文言。App Store Connect / Google Play側で
  /// 導入価格・無料トライアルが設定されている商品のみ表示される
  /// （未設定の商品は`introductoryPrice`がnullのため何も表示しない）。
  String? _trialLabel(StoreProduct product) {
    final intro = product.introductoryPrice;
    if (intro == null || intro.price != 0) return null;
    final unitLabel = switch (intro.periodUnit) {
      PeriodUnit.day => '日間',
      PeriodUnit.week => '週間',
      PeriodUnit.month => 'ヶ月間',
      PeriodUnit.year => '年間',
      PeriodUnit.unknown => '',
    };
    final totalUnits = intro.periodNumberOfUnits * intro.cycles;
    return '$totalUnits$unitLabel無料でお試しいただけます';
  }

  bool _isTrial(Package package) => _trialLabel(package.storeProduct) != null;

  @override
  Widget build(BuildContext context) {
    final isAdFree = ref.watch(isAdFreeProvider);
    final offeringsAsync = ref.watch(offeringsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('プレミアムプラン')),
      body: !SubscriptionService.isConfigured
          ? const EmptyView(
              message: '準備中です。もうしばらくお待ちください。',
              icon: Icons.hourglass_empty,
            )
          : isAdFree
          ? const EmptyView(
              message: 'プレミアムプランをご利用中です。\n設定の「プレミアム」から確認できます。',
              icon: Icons.check_circle_outline,
            )
          : offeringsAsync.when(
              data: (offerings) {
                final packages = offerings?.current?.availablePackages ?? [];
                if (packages.isEmpty) {
                  return const EmptyView(message: '現在購入可能なプランがありません');
                }
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    const Text('購入すると、次の特典が使えるようになります。'),
                    const SizedBox(height: 12),
                    const ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.block),
                      title: Text('アプリ内の広告がすべて非表示になる'),
                      dense: true,
                    ),
                    const ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.query_stats_outlined),
                      title: Text('プロフィール・レビューの閲覧数を確認できる'),
                      dense: true,
                    ),
                    const ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.category_outlined),
                      title: Text('「ジャンルから探す」で絞り込み検索ができる'),
                      dense: true,
                    ),
                    const ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.favorite_outline),
                      title: Text('「オレの推しゲー」の登録上限がなくなる'),
                      dense: true,
                    ),
                    const ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.insert_chart_outlined),
                      title: Text('「まとめ」で詳細な統計グラフが見られる'),
                      dense: true,
                    ),
                    const SizedBox(height: 16),
                    for (final package in packages) ...[
                      Card(
                        child: ListTile(
                          title: Text(package.storeProduct.title),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(package.storeProduct.description),
                              if (package.packageType == PackageType.lifetime)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    '買い切り・自動更新なし',
                                    style: TextStyle(
                                      color: Theme.of(context).colorScheme.primary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                )
                              else if (_trialLabel(package.storeProduct) != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    _trialLabel(package.storeProduct)!,
                                    style: TextStyle(
                                      color: Theme.of(context).colorScheme.primary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          isThreeLine: package.packageType == PackageType.lifetime ||
                              _trialLabel(package.storeProduct) != null,
                          trailing: FilledButton(
                            onPressed: _isProcessing
                                ? null
                                : () => _purchase(package),
                            child: Text(
                              priceLabel(
                                package.storeProduct.priceString,
                                package.packageType,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    const SizedBox(height: 16),
                    Center(
                      child: TextButton(
                        onPressed: _isProcessing ? null : _restore,
                        child: const Text('購入を復元'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      planDisclaimer(
                        hasSubscription: packages.any(
                          (p) => p.packageType != PackageType.lifetime,
                        ),
                        hasTrial: packages.any(_isTrial),
                        hasLifetime: packages.any(
                          (p) => p.packageType == PackageType.lifetime,
                        ),
                      ),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.outline,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        TextButton(
                          onPressed: () => _openUrl(_termsOfServiceUrl),
                          child: const Text('利用規約'),
                        ),
                        TextButton(
                          onPressed: () => _openUrl(_privacyPolicyUrl),
                          child: const Text('プライバシーポリシー'),
                        ),
                      ],
                    ),
                  ],
                );
              },
              loading: () => const LoadingView(),
              error: (error, _) => ErrorView(
                message: 'プランの取得に失敗しました',
                onRetry: () => ref.invalidate(offeringsProvider),
              ),
            ),
    );
  }
}
