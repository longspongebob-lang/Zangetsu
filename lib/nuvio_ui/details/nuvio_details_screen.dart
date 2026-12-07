import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/cache/app_image_cache.dart';
import '../../core/models/episode.dart';
import '../../core/models/media_detail.dart';
import '../../core/models/media_item.dart';
import '../../features/detail/cubit/detail_cubit.dart';
import '../adapters/nuvio_catalog_adapter.dart';
import '../theme/nuvio_tokens.dart';
import 'nuvio_episode_card.dart';
import 'nuvio_season_selector.dart';

/// Nuvio-style Details screen for StreamX:
/// - Full-bleed gradient-blended backdrop (`memCacheWidth: 1280`, zero `BackdropFilter`)
/// - Title logo (with crisp display-title fallback)
/// - Single primary Play / Resume CTA button
/// - Compact season selector
/// - Virtualized wide episode cards (`SliverFixedExtentList`)
class NuvioDetailsScreen extends StatefulWidget {
  const NuvioDetailsScreen({
    super.key,
    required this.item,
    required this.state,
    this.titleLogoUrl,
    this.resumeEpisode,
    this.episodeProgress = const <String, double>{},
    this.isSaved = false,
    this.onPlayOrResume,
    this.onEpisodeTap,
    this.onSeasonSelected,
    this.onToggleSaved,
    this.onBack,
    this.onOpenWatchParty,
    this.onOpenDownloads,
  });

  final MediaItem item;
  final DetailState state;
  final String? titleLogoUrl;
  final Episode? resumeEpisode;

  /// Map of `episode.id -> progress in [0.0, 1.0]`.
  final Map<String, double> episodeProgress;
  final bool isSaved;
  final VoidCallback? onPlayOrResume;
  final ValueChanged<Episode>? onEpisodeTap;
  final ValueChanged<int>? onSeasonSelected;
  final VoidCallback? onToggleSaved;
  final VoidCallback? onBack;
  final VoidCallback? onOpenWatchParty;
  final VoidCallback? onOpenDownloads;

  @override
  State<NuvioDetailsScreen> createState() => _NuvioDetailsScreenState();
}

class _NuvioDetailsScreenState extends State<NuvioDetailsScreen> {
  bool _synopsisExpanded = false;

  List<NuvioSeasonOption> _buildSeasonOptions(MediaDetail? detail) {
    if (detail == null || detail.episodes.isEmpty) {
      if (widget.state.seasons.length > 1) {
        return List<NuvioSeasonOption>.generate(
          widget.state.seasons.length,
          (i) => NuvioSeasonOption(
            seasonNumber: i + 1,
            label: 'S${i + 1}',
          ),
        );
      }
      return const [];
    }

    final counts = <int, int>{};
    for (final ep in detail.episodes) {
      final season = ep.season ?? 1;
      counts[season] = (counts[season] ?? 0) + 1;
    }
    if (counts.length <= 1) return const [];

    final sortedKeys = counts.keys.toList()..sort();
    return sortedKeys
        .map(
          (s) => NuvioSeasonOption(
            seasonNumber: s,
            label: 'S$s',
            episodeCount: counts[s],
          ),
        )
        .toList(growable: false);
  }

  List<Episode> _visibleEpisodes(
    MediaDetail? detail,
    List<NuvioSeasonOption> seasonOptions,
  ) {
    final all = detail?.episodes ?? const <Episode>[];
    if (seasonOptions.isEmpty) return all;
    return all
        .where((e) => (e.season ?? 1) == widget.state.selectedSeason)
        .toList(growable: false);
  }

  String _primaryButtonLabel(List<Episode> episodes) {
    final resume = widget.resumeEpisode;
    if (resume != null) {
      final n = resume.number;
      if (n != null) {
        final label = n == n.roundToDouble() ? '${n.toInt()}' : '$n';
        return 'Resume E$label';
      }
      return 'Resume';
    }
    if (episodes.isNotEmpty) return 'Play E1';
    return 'Play';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = NuvioTokens.of(context);
    final detail = widget.state.detail;
    final seasonOptions = _buildSeasonOptions(detail);
    final episodes = _visibleEpisodes(detail, seasonOptions);

    final backdropUrl = detail?.banner ??
        widget.item.banner ??
        detail?.cover ??
        widget.item.cover;
    final headers = detail?.coverHeaders ?? widget.item.coverHeaders;
    final logoUrl = widget.titleLogoUrl ?? widget.item.titleLogo;
    final displayTitle = detail?.englishTitle ??
        detail?.title ??
        widget.item.englishTitle ??
        widget.item.title;
    final synopsis = detail?.description?.trim();

    return Scaffold(
      backgroundColor: tokens.background,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: _DetailsBackdropHeader(
              backdropUrl: backdropUrl,
              headers: headers,
              logoUrl: logoUrl,
              displayTitle: displayTitle,
              detail: detail,
              item: widget.item,
              synopsis: synopsis,
              synopsisExpanded: _synopsisExpanded,
              onToggleSynopsis: () =>
                  setState(() => _synopsisExpanded = !_synopsisExpanded),
              primaryButtonLabel: _primaryButtonLabel(episodes),
              isSaved: widget.isSaved,
              onPlayOrResume: widget.onPlayOrResume ??
                  (episodes.isNotEmpty && widget.onEpisodeTap != null
                      ? () => widget.onEpisodeTap!(
                            widget.resumeEpisode ?? episodes.first,
                          )
                      : null),
              onToggleSaved: widget.onToggleSaved,
              onBack: widget.onBack ?? () => Navigator.of(context).maybePop(),
              onOpenWatchParty: widget.onOpenWatchParty,
              onOpenDownloads: widget.onOpenDownloads,
            ),
          ),
          if (seasonOptions.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 10),
                child: NuvioSeasonSelector(
                  seasons: seasonOptions,
                  selectedSeason: widget.state.selectedSeason,
                  onSelected: widget.onSeasonSelected ?? (_) {},
                ),
              ),
            ),
          if (widget.state.episodesLoading)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                child: Center(child: CircularProgressIndicator()),
              ),
            )
          else if (episodes.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 28,
                ),
                child: Text(
                  detail?.hasScheduledVideos == true
                      ? 'Not yet aired'
                      : 'No episodes available yet.',
                  style: TextStyle(color: tokens.textTertiary, fontSize: 14),
                ),
              ),
            )
          else
            SliverFixedExtentList(
              itemExtent: NuvioEpisodeCard.itemExtent,
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final ep = episodes[index];
                  final progress = widget.episodeProgress[ep.id] ?? 0.0;
                  final isCurrent = widget.resumeEpisode?.id == ep.id;
                  return NuvioEpisodeCard(
                    episode: ep,
                    index: index,
                    fallbackArtwork: backdropUrl,
                    artworkHeaders: headers,
                    progress: progress,
                    isCurrent: isCurrent,
                    onTap: widget.onEpisodeTap != null
                        ? () => widget.onEpisodeTap!(ep)
                        : null,
                  );
                },
                childCount: episodes.length,
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 36)),
        ],
      ),
    );
  }
}

class _DetailsBackdropHeader extends StatelessWidget {
  const _DetailsBackdropHeader({
    required this.backdropUrl,
    required this.headers,
    required this.logoUrl,
    required this.displayTitle,
    required this.detail,
    required this.item,
    required this.synopsis,
    required this.synopsisExpanded,
    required this.onToggleSynopsis,
    required this.primaryButtonLabel,
    required this.isSaved,
    required this.onPlayOrResume,
    required this.onToggleSaved,
    required this.onBack,
    required this.onOpenWatchParty,
    required this.onOpenDownloads,
  });

  final String? backdropUrl;
  final Map<String, String>? headers;
  final String? logoUrl;
  final String displayTitle;
  final MediaDetail? detail;
  final MediaItem item;
  final String? synopsis;
  final bool synopsisExpanded;
  final VoidCallback onToggleSynopsis;
  final String primaryButtonLabel;
  final bool isSaved;
  final VoidCallback? onPlayOrResume;
  final VoidCallback? onToggleSaved;
  final VoidCallback onBack;
  final VoidCallback? onOpenWatchParty;
  final VoidCallback? onOpenDownloads;

  @override
  Widget build(BuildContext context) {
    final tokens = NuvioTokens.of(context);
    final topInset = MediaQuery.paddingOf(context).top;

    return RepaintBoundary(
      child: SizedBox(
        width: double.infinity,
        child: Stack(
          children: [
            Positioned.fill(
              child: backdropUrl != null && backdropUrl!.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: backdropUrl!,
                      httpHeaders: headers,
                      cacheManager: AppImageCache.cacheManagerOrDefault,
                      memCacheWidth: NuvioCatalogAdapter.heroMemCacheWidth,
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                      fadeInDuration: const Duration(milliseconds: 160),
                      errorWidget: (_, _, _) =>
                          ColoredBox(color: tokens.cardSurface),
                    )
                  : ColoredBox(color: tokens.cardSurface),
            ),
            // Lightweight linear gradient blends (zero BackdropFilter).
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      tokens.background.withValues(alpha: 0.92),
                      tokens.background.withValues(alpha: 0.56),
                      tokens.background.withValues(alpha: 0.14),
                    ],
                    stops: const [0.0, 0.48, 1.0],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      tokens.background.withValues(alpha: 0.45),
                      Colors.transparent,
                      tokens.background,
                    ],
                    stops: const [0.0, 0.42, 1.0],
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(20, topInset + 12, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _CircleIconButton(
                        icon: Icons.arrow_back_rounded,
                        tooltip: 'Back',
                        onTap: onBack,
                      ),
                      const Spacer(),
                      if (onOpenWatchParty != null)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: _CircleIconButton(
                            icon: Icons.groups_rounded,
                            tooltip: 'Watch Party',
                            onTap: onOpenWatchParty!,
                          ),
                        ),
                      if (onOpenDownloads != null)
                        _CircleIconButton(
                          icon: Icons.download_rounded,
                          tooltip: 'Downloads',
                          onTap: onOpenDownloads!,
                        ),
                    ],
                  ),
                  const SizedBox(height: 88),
                  if (logoUrl != null && logoUrl!.isNotEmpty)
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: 320,
                        maxHeight: 84,
                      ),
                      child: CachedNetworkImage(
                        imageUrl: logoUrl!,
                        httpHeaders: headers,
                        cacheManager: AppImageCache.cacheManagerOrDefault,
                        memCacheWidth: 480,
                        fit: BoxFit.contain,
                        alignment: Alignment.centerLeft,
                        errorWidget: (_, _, _) => _TitleFallback(
                          title: displayTitle,
                          tokens: tokens,
                        ),
                      ),
                    )
                  else
                    _TitleFallback(title: displayTitle, tokens: tokens),
                  const SizedBox(height: 10),
                  _MetadataLine(detail: detail, item: item, tokens: tokens),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _PrimaryPlayButton(
                        label: primaryButtonLabel,
                        onTap: onPlayOrResume,
                      ),
                      if (onToggleSaved != null) ...[
                        const SizedBox(width: 10),
                        _CircleIconButton(
                          icon: isSaved
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                          tooltip: isSaved ? 'In Library' : 'Add to Library',
                          active: isSaved,
                          onTap: onToggleSaved!,
                        ),
                      ],
                    ],
                  ),
                  if (synopsis != null && synopsis!.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    GestureDetector(
                      onTap: onToggleSynopsis,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 680),
                        child: Text(
                          synopsis!,
                          maxLines: synopsisExpanded ? 12 : 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: tokens.textSecondary,
                            fontSize: 13.5,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TitleFallback extends StatelessWidget {
  const _TitleFallback({required this.title, required this.tokens});

  final String title;
  final NuvioTokens tokens;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 640),
      child: Text(
        title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: tokens.textPrimary,
          fontSize: 28,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
          height: 1.15,
        ),
      ),
    );
  }
}

class _MetadataLine extends StatelessWidget {
  const _MetadataLine({
    required this.detail,
    required this.item,
    required this.tokens,
  });

  final MediaDetail? detail;
  final MediaItem item;
  final NuvioTokens tokens;

  @override
  Widget build(BuildContext context) {
    final parts = <String>[];
    final year = detail?.year;
    if (year != null && year.isNotEmpty) parts.add(year);

    final format = detail?.format;
    if (format != null && format.isNotEmpty) parts.add(format);

    final score = detail?.score ?? item.score;
    if (score != null && score > 0) parts.add('★ $score%');

    final genres = (detail?.genres ?? item.genres).take(3);
    parts.addAll(genres);

    if (parts.isEmpty) return const SizedBox.shrink();

    return Text(
      parts.join('  •  '),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: tokens.textSecondary,
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}

class _PrimaryPlayButton extends StatefulWidget {
  const _PrimaryPlayButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  State<_PrimaryPlayButton> createState() => _PrimaryPlayButtonState();
}

class _PrimaryPlayButtonState extends State<_PrimaryPlayButton> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final tokens = NuvioTokens.of(context);
    return Focus(
      onFocusChange: (focused) {
        if (_focused != focused) setState(() => _focused = focused);
      },
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _focused ? 1.04 : 1.0,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOutCubic,
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 22),
            decoration: BoxDecoration(
              color: widget.onTap != null
                  ? tokens.accent
                  : tokens.elevatedSurface,
              borderRadius: BorderRadius.circular(999),
              border: _focused ? tokens.focusBorder(focused: true) : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.play_arrow_rounded,
                  color: widget.onTap != null
                      ? Colors.black
                      : tokens.textTertiary,
                  size: 22,
                ),
                const SizedBox(width: 6),
                Text(
                  widget.label,
                  style: TextStyle(
                    color: widget.onTap != null
                        ? Colors.black
                        : tokens.textTertiary,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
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

class _CircleIconButton extends StatefulWidget {
  const _CircleIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool active;

  @override
  State<_CircleIconButton> createState() => _CircleIconButtonState();
}

class _CircleIconButtonState extends State<_CircleIconButton> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final tokens = NuvioTokens.of(context);
    return Tooltip(
      message: widget.tooltip,
      child: Focus(
        onFocusChange: (focused) {
          if (_focused != focused) setState(() => _focused = focused);
        },
        child: GestureDetector(
          onTap: widget.onTap,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: widget.active
                  ? tokens.accent.withValues(alpha: 0.2)
                  : tokens.cardSurface.withValues(alpha: 0.84),
              shape: BoxShape.circle,
              border: _focused
                  ? tokens.focusBorder(focused: true)
                  : Border.all(
                      color: widget.active
                          ? tokens.accent
                          : tokens.pillBorder,
                    ),
            ),
            child: Icon(
              widget.icon,
              size: 20,
              color: widget.active ? tokens.accent : tokens.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
