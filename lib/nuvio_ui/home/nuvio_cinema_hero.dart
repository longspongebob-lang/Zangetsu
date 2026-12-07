import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/cache/app_image_cache.dart';
import '../../core/models/media_item.dart';
import '../adapters/nuvio_catalog_adapter.dart';
import '../theme/nuvio_tokens.dart';

/// Split cinema hero for StreamX Home:
/// - Left: title logo (or title fallback), compact metadata pills, and synopsis.
/// - Right: full-bleed artwork blending via lightweight [LinearGradient]s
///   (zero [BackdropFilter]), capped at `memCacheWidth: 1280` and wrapped in
///   [RepaintBoundary].
class NuvioCinemaHero extends StatefulWidget {
  const NuvioCinemaHero({
    super.key,
    required this.item,
    this.synopsis,
    this.focusNode,
    this.onTap,
    this.onPlayTap,
    this.height = 360,
  });

  final MediaItem item;
  final String? synopsis;
  final FocusNode? focusNode;
  final VoidCallback? onTap;
  final VoidCallback? onPlayTap;
  final double height;

  @override
  State<NuvioCinemaHero> createState() => _NuvioCinemaHeroState();
}

class _NuvioCinemaHeroState extends State<NuvioCinemaHero> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final tokens = NuvioTokens.of(context);
    final artUrl = widget.item.banner ?? widget.item.cover;
    final logoUrl = widget.item.titleLogo;
    final displayTitle = widget.item.englishTitle ?? widget.item.title;

    return RepaintBoundary(
      child: Focus(
        focusNode: widget.focusNode,
        onFocusChange: (f) => setState(() => _focused = f),
        child: GestureDetector(
          onTap: widget.onTap,
          child: Container(
            height: widget.height,
            margin: const EdgeInsets.fromLTRB(16, 68, 16, 16),
            decoration: BoxDecoration(
              color: tokens.cardSurface,
              borderRadius: BorderRadius.circular(18),
              border: tokens.focusBorder(focused: _focused),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (artUrl != null && artUrl.isNotEmpty)
                  Positioned.fill(
                    left: 120,
                    child: CachedNetworkImage(
                      imageUrl: artUrl,
                      httpHeaders: widget.item.coverHeaders,
                      cacheManager: AppImageCache.cacheManagerOrDefault,
                      memCacheWidth: NuvioCatalogAdapter.heroMemCacheWidth,
                      fit: BoxFit.cover,
                      alignment: Alignment.centerRight,
                      fadeInDuration: const Duration(milliseconds: 150),
                      errorWidget: (_, _, _) =>
                          ColoredBox(color: tokens.cardSurface),
                    ),
                  ),
                // Left-to-right blend from OLED/card surface into artwork.
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        tokens.background,
                        tokens.background.withValues(alpha: 0.92),
                        tokens.background.withValues(alpha: 0.45),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 0.36, 0.62, 1.0],
                    ),
                  ),
                ),
                // Bottom edge vignette into scaffold background.
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        tokens.background,
                        tokens.background.withValues(alpha: 0.35),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 0.25, 0.6],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: FractionallySizedBox(
                    widthFactor: 0.56,
                    alignment: Alignment.bottomLeft,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (logoUrl != null && logoUrl.isNotEmpty)
                          ConstrainedBox(
                            constraints: const BoxConstraints(
                              maxHeight: 68,
                              maxWidth: 280,
                            ),
                            child: CachedNetworkImage(
                              imageUrl: logoUrl,
                              cacheManager: AppImageCache.cacheManagerOrDefault,
                              memCacheWidth: 560,
                              fit: BoxFit.contain,
                              alignment: Alignment.centerLeft,
                              errorWidget: (_, _, _) => _HeroTitleText(
                                title: displayTitle,
                                tokens: tokens,
                              ),
                            ),
                          )
                        else
                          _HeroTitleText(title: displayTitle, tokens: tokens),
                        const SizedBox(height: 10),
                        _HeroMetadataRow(item: widget.item, tokens: tokens),
                        if (widget.synopsis != null &&
                            widget.synopsis!.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            widget.synopsis!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: tokens.textSecondary,
                              fontSize: 13,
                              height: 1.35,
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _HeroActionButton(
                              icon: Icons.play_arrow_rounded,
                              label: 'Play',
                              primary: true,
                              tokens: tokens,
                              onTap: widget.onPlayTap ?? widget.onTap,
                            ),
                            const SizedBox(width: 10),
                            _HeroActionButton(
                              icon: Icons.info_outline_rounded,
                              label: 'Details',
                              primary: false,
                              tokens: tokens,
                              onTap: widget.onTap,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroTitleText extends StatelessWidget {
  const _HeroTitleText({required this.title, required this.tokens});

  final String title;
  final NuvioTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: tokens.textPrimary,
        fontSize: 26,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
        height: 1.15,
      ),
    );
  }
}

class _HeroMetadataRow extends StatelessWidget {
  const _HeroMetadataRow({required this.item, required this.tokens});

  final MediaItem item;
  final NuvioTokens tokens;

  @override
  Widget build(BuildContext context) {
    final chips = <String>[
      if (item.score != null && item.score! > 0) '${item.score}%',
      if (item.quality != null && item.quality!.isNotEmpty) item.quality!,
      if (item.dubBadge != null && item.dubBadge!.isNotEmpty) item.dubBadge!,
      ...item.genres.take(2),
    ];

    if (chips.isEmpty) return const SizedBox.shrink();

    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final label in chips)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: tokens.elevatedSurface,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: tokens.pillBorder),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: tokens.textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }
}

class _HeroActionButton extends StatelessWidget {
  const _HeroActionButton({
    required this.icon,
    required this.label,
    required this.primary,
    required this.tokens,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final bool primary;
  final NuvioTokens tokens;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: primary ? tokens.accent : tokens.elevatedSurface,
          borderRadius: BorderRadius.circular(999),
          border: primary ? null : Border.all(color: tokens.pillBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: tokens.textPrimary),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: tokens.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
