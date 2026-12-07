import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/models/media_item.dart';
import '../../features/home/cubit/home_cubit.dart';
import '../adapters/nuvio_catalog_adapter.dart';
import '../adapters/nuvio_mode_adapter.dart';
import '../theme/nuvio_tokens.dart';
import 'nuvio_cinema_hero.dart';
import 'nuvio_poster_row.dart';

/// StreamX Nuvio Home screen combining [NuvioCinemaHero] and virtualized
/// [NuvioPosterRow]s driven by [HomeCubit] and [NuvioModeAdapter].
///
/// Debounces TV hero backdrop changes by 180ms during fast D-pad scrolling so
/// rapid navigation never drops frames.
class NuvioHomeScreen extends StatefulWidget {
  const NuvioHomeScreen({
    super.key,
    required this.modeAdapter,
    required this.onItemTap,
    this.onHeroPlayTap,
    this.onRowIndexFocusChanged,
  });

  final NuvioModeAdapter modeAdapter;
  final ValueChanged<MediaItem> onItemTap;
  final ValueChanged<MediaItem>? onHeroPlayTap;
  final ValueChanged<int>? onRowIndexFocusChanged;

  static const Duration heroDebounceDuration = Duration(milliseconds: 180);

  @override
  State<NuvioHomeScreen> createState() => _NuvioHomeScreenState();
}

class _NuvioHomeScreenState extends State<NuvioHomeScreen> {
  Timer? _heroDebounceTimer;
  MediaItem? _focusedHeroItem;

  @override
  void dispose() {
    _heroDebounceTimer?.cancel();
    super.dispose();
  }

  void _scheduleHeroUpdate(MediaItem item) {
    _heroDebounceTimer?.cancel();
    _heroDebounceTimer = Timer(NuvioHomeScreen.heroDebounceDuration, () {
      if (!mounted || _focusedHeroItem == item) return;
      setState(() => _focusedHeroItem = item);
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = NuvioTokens.of(context);

    return ColoredBox(
      color: tokens.background,
      child: BlocBuilder<HomeCubit, HomeState>(
        builder: (context, state) {
          return ValueListenableBuilder<NuvioMediaFilter>(
            valueListenable: widget.modeAdapter.filterNotifier,
            builder: (context, filter, _) {
              final sections =
                  NuvioCatalogAdapter.filterSections(state.sections, filter);
              final defaultHero =
                  NuvioCatalogAdapter.pickHeroItem(state, filter);
              final hero = _focusedHeroItem ?? defaultHero;

              if (state.loading && sections.isEmpty) {
                return Center(
                  child: CircularProgressIndicator(color: tokens.accent),
                );
              }

              if (sections.isEmpty) {
                return Center(
                  child: Text(
                    state.offline
                        ? 'Offline — check your connection'
                        : 'No titles available',
                    style: TextStyle(color: tokens.textSecondary),
                  ),
                );
              }

              final totalRows = (hero != null ? 1 : 0) + sections.length;

              return ListView.builder(
                padding: const EdgeInsets.only(bottom: 32),
                itemCount: totalRows,
                itemBuilder: (context, index) {
                  if (hero != null && index == 0) {
                    return NuvioCinemaHero(
                      item: hero,
                      onTap: () => widget.onItemTap(hero),
                      onPlayTap: widget.onHeroPlayTap != null
                          ? () => widget.onHeroPlayTap!(hero)
                          : null,
                    );
                  }
                  final sectionIndex = hero != null ? index - 1 : index;
                  final section = sections[sectionIndex];
                  return NuvioPosterRow(
                    section: section,
                    onItemTap: widget.onItemTap,
                    onItemFocusChange: (colIndex, focused) {
                      if (focused) {
                        widget.onRowIndexFocusChanged?.call(colIndex);
                        _scheduleHeroUpdate(section.items[colIndex]);
                      }
                    },
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
