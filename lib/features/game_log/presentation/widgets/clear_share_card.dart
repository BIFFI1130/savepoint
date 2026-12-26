import 'package:flutter/material.dart';

import '../../../../core/widgets/share_install_footer.dart';
import '../../../../core/widgets/star_rating.dart';

/// ゲームをクリアした時のシェア用画像カード（4:5、360x450。3倍で1080x1350）。
///
/// 主役はユーザー自身の記録で、著作権に配慮してジャケット画像は載せない。
class ClearShareCard extends StatelessWidget {
  const ClearShareCard({
    super.key,
    required this.title,
    required this.recordedAt,
    this.rating,
    this.comment,
  });

  static const width = 360.0;
  static const height = 450.0;
  static const maxCommentLength = 60;

  final String title;

  /// 記録を保存した日。クリア日そのものは記録していないため「記録日」と表示する。
  final DateTime recordedAt;
  final double? rating;
  final String? comment;

  static const _bgLight = Color(0xFF5A74FF);
  static const _bgDark = Color(0xFF2836C8);
  static const _accent = Color(0xFFFFD54F);

  /// 感想をカードに載る長さの1段落にする。絵文字の途中では切らない。
  static String? trimComment(String? text) {
    final line = text?.replaceAll(RegExp(r'\s+'), ' ').trim() ?? '';
    if (line.isEmpty) return null;
    final chars = line.characters;
    return chars.length <= maxCommentLength
        ? line
        : '${chars.take(maxCommentLength - 1)}…';
  }

  String get _dateLabel {
    String pad(int n) => n.toString().padLeft(2, '0');
    final d = recordedAt.toLocal();
    return '記録日 ${d.year}.${pad(d.month)}.${pad(d.day)}';
  }

  @override
  Widget build(BuildContext context) {
    final body = trimComment(comment);
    return SizedBox(
      width: width,
      height: height,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_bgLight, _bgDark],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 32, 28, 24),
          // 端末の文字サイズ設定で画像のレイアウトが変わらないようにする。
          child: MediaQuery.withNoTextScaling(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.emoji_events, color: _accent, size: 22),
                    SizedBox(width: 6),
                    Text(
                      'GAME CLEAR!',
                      style: TextStyle(
                        color: _accent,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  _dateLabel,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 24),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    height: 1.25,
                  ),
                ),
                if (rating != null) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      StarRating(rating: rating!, size: 26),
                      const SizedBox(width: 8),
                      Text(
                        rating!.toStringAsFixed(1),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
                if (body != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    body,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      height: 1.5,
                    ),
                  ),
                ],
                const Spacer(),
                const ShareInstallFooter(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
