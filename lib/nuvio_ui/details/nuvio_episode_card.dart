import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/cache/app_image_cache.dart';
import '../../core/models/episode.dart';
import '../../core/models/episode_title.dart';
import '../adapters/nuvio_catalog_adapter.dart';
import '../theme/nuvio_tokens.dart';

/// Wide Nuvio-style episode card with 16:9 thumbnail (`memCacheWidth: 360`),
/// compact metadata, progress bar, and [RepaintBoundary] isolation.
class NuvioEpisodeCard extends StatefulWidget {
  const NuvioEpisodeCard({
    super.key,
    required this.episode,
    required this.index,
    this.fallbackArtwork,
    this.artworkHeaders,
    this.progress = 0.0,
    this.isCurrent = false,
    this.onTap,
    this.focusNode,
  });

  final Episode episode;
  final int index;
  final String? fallbackArtwork;
  final Map<String, String>? artworkHeaders;

  /// Normalized watch progress in `[0.0, 1.0]`.
  final double progress;
  final bool isCurrent;
  final VoidCallback? onTap;
  final FocusNode? focusNode;

  static const double cardHeight = 104;
  static const double itemExtent = 116;

  @override
  State<NuvioEpisodeCard> createState() => _NuvioEpisodeCardState();
}

class _NuvioEpisodeCardState extends State<NuvioEpisodeCard> {
  bool _focused = false;

  String _formatEpisodeNumber() {
    final n = widget.episode.number;
    if (n == null) return 'E${widget.index + 1}';
    if (n == n.roundToDouble()) return 'E${n.toInt()}';
    return 'E$n';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = NuvioTokens.of(context);
    final ep = widget.episode;
    final thumb = (ep.thumbnail != null && ep.thumbnail!.isNotEmpty)
        ? ep.thumbnail
        : widget.fallbackArtwork;
    final rawTitle = ep.metaTitle ?? ep.title;
    final displayTitle = cleanTitle(rawTitle).isNotEmpty
        ? cleanTitle(rawTitle)
        : _formatEpisodeNumber();
    final clampedProgress = widget.progress.clamp(0.0, 1.0);

    return RepaintBoundary(
      child: Focus(
        focusNode: widget.focusNode,
        onFocusChange: (focused) {
          if (_focused != focused) setState(() => _focused = focused);
        },
        child: GestureDetector(
          onTap: ep.available ? widget.onTap : null,
          child: AnimatedScale(
            scale: _focused ? 1.02 : 1.0,
            duration: const Duration(milliseconds: 130),
            curve: Curves.easeOutCubic,
            child: Container(
              height: NuvioEpisodeCard.cardHeight,
              margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              decoration: BoxDecoration(
                color: _focused ? tokens.elevatedSurface : tokens.cardSurface,
                borderRadius: BorderRadius.circular(14),
                border: _focused
                    ? tokens.focusBorder(focused: true)
                    : Border.all(
                        color: widget.isCurrent
                            ? tokens.accent.withValues(alpha: 0.6)
                            : tokens.pillBorder,
                      ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Row(
                children: [
                  SizedBox(
                    width: 164,
                    height: double.infinity,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (thumb != null && thumb.isNotEmpty)
                          CachedNetworkImage(
                            imageUrl: thumb,
                            httpHeaders: widget.artworkHeaders,
                            cacheManager: AppImageCache.cacheManagerOrDefault,
                            memCacheWidth:
                                NuvioCatalogAdapter.posterMemCacheWidth,
                            fit: BoxFit.cover,
                            fadeInDuration: const Duration(milliseconds: 120),
                            errorWidget: (_, _, _) => _ThumbPlaceholder(
                              tokens: tokens,
                            ),
                          )
                        else
                          _ThumbPlaceholder(tokens: tokens),
                        Positioned(
                          left: 8,
                          top: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              _formatEpisodeNumber(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        if (clampedProgress > 0)
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            child: LinearProgressIndicator(
                              value: clampedProgress,
                              minHeight: 3,
                              backgroundColor: Colors.white24,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                tokens.accent,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  displayTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: ep.available
                                        ? tokens.textPrimary
                                        : tokens.textTertiary,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              if (ep.filler)
                                Container(
                                  margin: const EdgeInsets.only(left: 8),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: tokens.elevatedSurface,
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(
                                      color: tokens.pillBorder,
                                    ),
                                  ),
                                  child: Text(
                                    'FILLER',
                                    style: TextStyle(
                                      color: tokens.textTertiary,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          _MetaRow(episode: ep, tokens: tokens),
                          if (ep.description != null &&
                              ep.description!.trim().isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              ep.description!.trim(),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: tokens.textSecondary,
                                fontSize: 12,
                                height: 1.3,
                              ),
                            ),
                          ] else if (ep.unavailable != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              ep.unavailable!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: tokens.textTertiary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.episode, required this.tokens});

  final Episode episode;
  final NuvioTokens tokens;

  @override
  Widget build(BuildContext context) {
    final parts = <String>[];
    if (episode.runtimeMinutes != null && episode.runtimeMinutes! > 0) {
      parts.add('${episode.runtimeMinutes}m');
    }
    if (episode.rating != null && episode.rating! > 0) {
      parts.add('★ ${episode.rating!.toStringAsFixed(1)}');
    }
    if (episode.date != null && episode.date!.trim().isNotEmpty) {
      parts.add(episode.date!.trim());
    }
    if (parts.isEmpty) return const SizedBox.shrink();

    return Text(
      parts.join('  •  '),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: tokens.textTertiary,
        fontSize: 11.5,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}

class _ThumbPlaceholder extends StatelessWidget {
  const _ThumbPlaceholder({required this.tokens});

  final NuvioTokens tokens;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: tokens.elevatedSurface,
      child: Center(
        child: Icon(
          Icons.play_circle_outline_rounded,
          color: tokens.textTertiary,
          size: 28,
        ),
      ),
    );
  }
}
