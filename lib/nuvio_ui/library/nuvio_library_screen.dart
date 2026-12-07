import 'package:flutter/material.dart';

import '../../core/models/media_item.dart';
import '../../core/models/provider_info.dart';
import '../../core/playback/watch_history.dart';
import '../adapters/nuvio_mode_adapter.dart';
import '../adapters/nuvio_route_bridge.dart';
import '../home/nuvio_poster_card.dart';
import '../theme/nuvio_tokens.dart';

/// Nuvio-styled Library view scoped automatically to the active Upper Bar tab
/// (`Anime` | `Movies` | `Series`) via [modeAdapter].
///
/// Manga, Light Novels, Downloads, and Watch Party stay one tap away via
/// [NuvioQuickRoutesBar], routing cleanly to their existing screens.
class NuvioLibraryScreen extends StatefulWidget {
  const NuvioLibraryScreen({
    super.key,
    required this.savedItems,
    this.historyEntries = const <HistoryEntry>[],
    this.modeAdapter,
    this.onItemTap,
    this.onHistoryTap,
  });

  final List<MediaItem> savedItems;
  final List<HistoryEntry> historyEntries;
  final NuvioModeAdapter? modeAdapter;
  final ValueChanged<MediaItem>? onItemTap;
  final ValueChanged<HistoryEntry>? onHistoryTap;

  @override
  State<NuvioLibraryScreen> createState() => _NuvioLibraryScreenState();
}

class _NuvioLibraryScreenState extends State<NuvioLibraryScreen> {
  late final NuvioModeAdapter _modeAdapter;
  late final bool _ownsModeAdapter;

  @override
  void initState() {
    super.initState();
    _ownsModeAdapter = widget.modeAdapter == null;
    _modeAdapter = widget.modeAdapter ?? NuvioModeAdapter();
  }

  @override
  void dispose() {
    if (_ownsModeAdapter) _modeAdapter.dispose();
    super.dispose();
  }

  MediaItem _historyToMediaItem(HistoryEntry entry, NuvioMediaFilter filter) {
    return MediaItem(
      id: entry.showId,
      title: entry.showTitle,
      cover: entry.cover,
      coverHeaders: entry.coverHeaders,
      url: entry.showUrl,
      type: filter == NuvioMediaFilter.anime
          ? ProviderType.anime
          : ProviderType.movie,
      sourceId: entry.sourceId,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = NuvioTokens.of(context);
    final topInset = MediaQuery.paddingOf(context).top;

    return ColoredBox(
      color: tokens.background,
      child: ValueListenableBuilder<NuvioMediaFilter>(
        valueListenable: _modeAdapter.filterNotifier,
        builder: (context, activeFilter, _) {
          final scopedSaved = NuvioRouteBridge.scopeItems(
            widget.savedItems,
            activeFilter,
          );
          final scopedHistory = widget.historyEntries
              .where((e) => !e.finished)
              .take(16)
              .toList(growable: false);

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20, topInset + 64, 20, 12),
                  child: Row(
                    children: [
                      Text(
                        'Library',
                        style: TextStyle(
                          color: tokens.textPrimary,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.accent.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: tokens.accent.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Text(
                          activeFilter.label,
                          style: TextStyle(
                            color: tokens.accent,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.only(bottom: 16),
                  child: NuvioQuickRoutesBar(),
                ),
              ),
              if (scopedHistory.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                    child: Text(
                      'Continue Watching',
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: RepaintBoundary(
                    child: SizedBox(
                      height: 236,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemExtent: 144,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: scopedHistory.length,
                        itemBuilder: (context, index) {
                          final entry = scopedHistory[index];
                          final item =
                              _historyToMediaItem(entry, activeFilter);
                          return Padding(
                            padding: const EdgeInsets.only(right: 12),
                            child: NuvioPosterCard(
                              item: item,
                              onTap: () {
                                if (widget.onHistoryTap != null) {
                                  widget.onHistoryTap!(entry);
                                } else if (widget.onItemTap != null) {
                                  widget.onItemTap!(item);
                                } else {
                                  NuvioRouteBridge.openDetails(context, item);
                                }
                              },
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 14)),
              ],
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                  child: Text(
                    'Saved ${activeFilter.label} (${scopedSaved.length})',
                    style: TextStyle(
                      color: tokens.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              if (scopedSaved.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 28,
                    ),
                    child: Text(
                      'No saved ${activeFilter.label.toLowerCase()} yet.',
                      style: TextStyle(color: tokens.textTertiary, fontSize: 14),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 152,
                      mainAxisSpacing: 14,
                      crossAxisSpacing: 12,
                      mainAxisExtent: 236,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final item = scopedSaved[index];
                        return NuvioPosterCard(
                          item: item,
                          onTap: () {
                            if (widget.onItemTap != null) {
                              widget.onItemTap!(item);
                            } else {
                              NuvioRouteBridge.openDetails(context, item);
                            }
                          },
                        );
                      },
                      childCount: scopedSaved.length,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
