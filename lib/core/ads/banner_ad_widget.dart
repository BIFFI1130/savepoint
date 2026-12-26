import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../config/env.dart';

/// 適応バナー広告。
///
/// 誤タップ（無効なトラフィック）を防ぐため、次の3点をこのウィジェットで保証する。
/// - 上下に[gap]の余白と区切り線を設け、タブバーやリストの操作要素と隣接させない。
/// - 広告が届く前から高さを確保し、後からレイアウトがずれてタップ位置に割り込まない
///   ようにする。読み込みに失敗しても、画面を開いている間は高さを変えない。
/// - キーボードの表示中は隠し、キーボードの直上に広告が来ないようにする。
///
/// サイズは画面全体の幅ではなく、自身が配置された場所で実際に使える幅
/// （[LayoutBuilder]の制約）を基準に決める。ホーム画面下部のような全幅の
/// 配置だけでなく、左右にパディングのあるコンテンツ内に埋め込んでも
/// 横にはみ出さない。
class BannerAdWidget extends StatefulWidget {
  const BannerAdWidget({super.key, this.onHeightChanged});

  /// 余白を含めて実際に占める高さ（論理ピクセル）を通知する。アダプティブ
  /// バナーは端末幅によって高さが変わるため、この上に浮かせて配置したい
  /// UI（「上に戻る」ボタン等）がある画面で、決め打ちの高さに頼らず正確な
  /// 値を使えるようにする。
  final ValueChanged<double>? onHeightChanged;

  /// 上下の操作要素との間隔。
  static const gap = 16.0;

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget>
    with WidgetsBindingObserver {
  /// 幅ごとの広告サイズ。2回目以降は最初のフレームから高さを確保できる。
  static final _sizes = <int, AdSize>{};

  AdSize? _size;
  BannerAd? _bannerAd;
  bool _isLoading = false;
  bool _isKeyboardVisible = false;
  double _reportedHeight = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  /// Scaffoldの内側ではMediaQueryからキーボードの高さが取り除かれるため、
  /// 画面全体の値を直接見る。
  @override
  void didChangeMetrics() {
    if (!mounted) return;
    final visible = View.of(context).viewInsets.bottom > 0;
    if (visible != _isKeyboardVisible) {
      setState(() => _isKeyboardVisible = visible);
    }
  }

  Future<void> _loadAd(int width) async {
    final size =
        _sizes[width] ??
        await AdSize.getLargeAnchoredAdaptiveBannerAdSize(width);
    if (size == null || !mounted) return;
    _sizes[width] = size;
    setState(() => _size = size);

    final ad = BannerAd(
      adUnitId: Env.admobBannerAdUnitId,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (loadedAd) {
          if (!mounted) {
            loadedAd.dispose();
            return;
          }
          setState(() => _bannerAd = loadedAd as BannerAd);
        },
        onAdFailedToLoad: (failedAd, error) {
          failedAd.dispose();
        },
      ),
    );
    await ad.load();
  }

  void _reportHeight(double height) {
    if (height == _reportedHeight) return;
    _reportedHeight = height;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onHeightChanged?.call(height);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 裏に隠れているタブ（IndexedStack）では、見えるようになるまで広告を
    // リクエストしない。見られない広告を読み込むと表示率が下がるため。
    final canLoad = Visibility.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.truncate();
        if (canLoad && !_isLoading) {
          _isLoading = true;
          WidgetsBinding.instance.addPostFrameCallback((_) => _loadAd(width));
        }
        final size = _size ?? _sizes[width];
        if (size == null) return const SizedBox.shrink();

        _reportHeight(
          _isKeyboardVisible ? 0 : size.height + BannerAdWidget.gap * 2,
        );
        final ad = _bannerAd;
        final colors = Theme.of(context).colorScheme;
        return Offstage(
          offstage: _isKeyboardVisible,
          child: Container(
            height: size.height + BannerAdWidget.gap * 2,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: colors.outlineVariant)),
            ),
            child: ad == null
                ? Text(
                    '広告',
                    style: Theme.of(
                      context,
                    ).textTheme.labelSmall?.copyWith(color: colors.outline),
                  )
                : SizedBox(
                    width: size.width.toDouble(),
                    height: size.height.toDouble(),
                    child: AdWidget(ad: ad),
                  ),
          ),
        );
      },
    );
  }
}
