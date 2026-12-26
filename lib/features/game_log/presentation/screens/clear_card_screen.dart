import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/analytics/analytics_service.dart';
import '../../../../core/config/app_links.dart';
import '../../../../core/review/review_prompt_service.dart';
import '../../../../core/utils/share_card_capture.dart';
import '../../../../core/widgets/async_state_views.dart';
import '../../../game_search/domain/game.dart';
import '../../../game_search/presentation/providers/game_search_providers.dart';
import '../../domain/game_log.dart';
import '../providers/log_providers.dart';
import '../widgets/clear_share_card.dart';

/// クリアしたゲームのカード画像を確認し、載せる項目を選んでシェアする画面。
class ClearCardScreen extends ConsumerStatefulWidget {
  const ClearCardScreen({super.key, required this.gameId});

  final int gameId;

  @override
  ConsumerState<ClearCardScreen> createState() => _ClearCardScreenState();
}

class _ClearCardScreenState extends ConsumerState<ClearCardScreen> {
  final _cardKey = GlobalKey();
  bool _isSharing = false;

  /// nullの間は初期値を使う。ネタバレありの感想は、選ばない限り載せない。
  bool? _showComment;

  Future<void> _share(Game game) async {
    setState(() => _isSharing = true);
    try {
      final status = await shareBoundaryAsImage(
        boundaryKey: _cardKey,
        filePrefix: 'savepoint_clear',
        text: '『${game.displayName}』をクリア！\n${AppLinks.shareFooter}',
      );
      if (status == ShareResultStatus.success) {
        ref.read(reviewPromptServiceProvider).requestLater();
      }
      if (status != null) {
        await ref.read(appAnalyticsProvider).logShare(contentType: 'clear');
      }
    } catch (error, stackTrace) {
      debugPrint('clear card share failed: $error\n$stackTrace');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('カードのシェアに失敗しました')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gameAsync = ref.watch(gameDetailsProvider(widget.gameId));
    final logAsync = ref.watch(existingLogProvider(widget.gameId));
    final game = gameAsync.valueOrNull;
    final log = logAsync.valueOrNull;

    return Scaffold(
      appBar: AppBar(title: const Text('クリアカード')),
      body: game != null && log != null
          ? _buildBody(game, log)
          : gameAsync.isLoading || logAsync.isLoading
          ? const LoadingView()
          : ErrorView(
              message: '記録の取得に失敗しました',
              onRetry: () {
                ref.invalidate(gameDetailsProvider(widget.gameId));
                ref.invalidate(existingLogProvider(widget.gameId));
              },
            ),
    );
  }

  Widget _buildBody(Game game, GameLog log) {
    final hasComment = ClearShareCard.trimComment(log.reviewText) != null;
    final showComment = _showComment ?? !log.hasSpoiler;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: RepaintBoundary(
                  key: _cardKey,
                  child: ClearShareCard(
                    title: game.displayName,
                    recordedAt: log.updatedAt,
                    rating: log.rating,
                    comment: showComment ? log.reviewText : null,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (hasComment)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: showComment,
              onChanged: (value) => setState(() => _showComment = value),
              title: const Text('感想を載せる'),
              subtitle: Text(
                log.hasSpoiler
                    ? 'ネタバレありの感想です。載せる場合はご注意ください'
                    : '長い感想は${ClearShareCard.maxCommentLength}文字までになります',
              ),
            ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _isSharing ? null : () => _share(game),
            icon: const Icon(Icons.share_outlined),
            label: const Text('シェアする'),
          ),
        ],
      ),
    );
  }
}
