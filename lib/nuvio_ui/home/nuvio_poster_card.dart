import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/cache/app_image_cache.dart';
import '../../core/models/media_item.dart';
import '../adapters/nuvio_catalog_adapter.dart';
import '../animations/nuvio_motion.dart';
import '../theme/nuvio_tokens.dart';

/// Focusable TV/mobile poster card with `memCacheWidth: 360` and
/// [RepaintBoundary] isolation.
class NuvioPosterCard extends StatefulWidget {
  const NuvioPosterCard({
    super.key,
    required this.item,
    this.focusNode,
    this.onTap,
    this.onFocusChange,
    this.width = 132,
    this.posterHeight = 192,
  });

  final MediaItem item;
  final FocusNode? focusNode;
  final VoidCallback? onTap;
  final ValueChanged<bool>? onFocusChange;
  final double width;
  final double posterHeight;

  @override
  State<NuvioPosterCard> createState() => _NuvioPosterCardState();
}

class _NuvioPosterCardState extends State<NuvioPosterCard> {
  bool _focused = false;

  void _handleFocus(bool focused) {
    if (_focused != focused) {
      setState(() => _focused = focused);
    }
    widget.onFocusChange?.call(focused);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = NuvioTokens.of(context);
    final cover = widget.item.cover;
    final title = widget.item.englishTitle ?? widget.item.title;

    return RepaintBoundary(
      child: Focus(
        focusNode: widget.focusNode,
        onFocusChange: _handleFocus,
        child: GestureDetector(
          onTap: widget.onTap,
          child: NuvioFocusScale(
            focused: _focused,
            child: SizedBox(
              width: widget.width,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: widget.posterHeight,
                    width: widget.width,
                    decoration: BoxDecoration(
                      color: tokens.cardSurface,
                      borderRadius: BorderRadius.circular(12),
                      border: _focused
                          ? Border.all(
                              color: tokens.accent,
                              width: tokens.focusRingWidth,
                            )
                          : Border.all(
                              color: Colors.transparent,
                              width: tokens.focusRingWidth,
                            ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: cover != null && cover.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: cover,
                            httpHeaders: widget.item.coverHeaders,
                            cacheManager: AppImageCache.cacheManagerOrDefault,
                            memCacheWidth:
                                NuvioCatalogAdapter.posterMemCacheWidth,
                            fit: BoxFit.cover,
                            fadeInDuration: const Duration(milliseconds: 120),
                            placeholder: (_, _) =>
                                ColoredBox(color: tokens.cardSurface),
                            errorWidget: (_, _, _) => ColoredBox(
                              color: tokens.cardSurface,
                              child: Icon(
                                Icons.movie_outlined,
                                color: tokens.textTertiary,
                              ),
                            ),
                          )
                        : ColoredBox(
                            color: tokens.cardSurface,
                            child: Icon(
                              Icons.movie_outlined,
                              color: tokens.textTertiary,
                            ),
                          ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color:
                          _focused ? tokens.textPrimary : tokens.textSecondary,
                      fontSize: 12,
                      fontWeight: _focused ? FontWeight.w700 : FontWeight.w500,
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
