import 'package:flutter/material.dart';

import '../../core/di/injector.dart';
import '../../core/mode/content_mode.dart';
import '../../core/mode/content_mode_cubit.dart';
import '../../core/models/media_item.dart';
import '../../core/models/provider_info.dart';
import '../../features/detail/detail_screen.dart';
import '../../features/downloads/downloads_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/watch_together/ui/watch_party_lobby_screen.dart';
import '../theme/nuvio_tokens.dart';
import 'nuvio_mode_adapter.dart';

/// Clean navigation bridge from `lib/nuvio_ui/` to existing app screens for
/// Manga, Light Novels, Downloads, Watch Party, and Details.
abstract final class NuvioRouteBridge {
  /// Filters [items] to match the active Upper Bar [filter]
  /// (`Anime` | `Movies` | `Series`).
  static List<MediaItem> scopeItems(
    List<MediaItem> items,
    NuvioMediaFilter filter,
  ) {
    if (items.isEmpty) return const [];
    return items.where((item) {
      return switch (filter) {
        NuvioMediaFilter.anime => item.type == ProviderType.anime,
        NuvioMediaFilter.movies => item.type == ProviderType.movie,
        NuvioMediaFilter.series => item.type == ProviderType.movie,
      };
    }).toList(growable: false);
  }

  /// Switches to Manga mode and routes to the existing [HomeScreen].
  static Future<void> openManga(BuildContext context) async {
    if (sl.isRegistered<ContentModeCubit>()) {
      await sl<ContentModeCubit>().setMode(ContentMode.manga);
    }
    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const HomeScreen()),
    );
  }

  /// Switches to Light Novel mode and routes to the existing [HomeScreen].
  static Future<void> openLightNovels(BuildContext context) async {
    if (sl.isRegistered<ContentModeCubit>()) {
      await sl<ContentModeCubit>().setMode(ContentMode.novel);
    }
    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const HomeScreen()),
    );
  }

  /// Routes to the existing [DownloadsScreen].
  static Future<void> openDownloads(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const DownloadsScreen()),
    );
  }

  /// Routes to the existing [WatchPartyLobbyScreen].
  static Future<void> openWatchParty(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const WatchPartyLobbyScreen(),
      ),
    );
  }

  /// Routes to the existing [DetailScreen] for [item].
  static Future<void> openDetails(BuildContext context, MediaItem item) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => DetailScreen(item: item)),
    );
  }
}

/// Compact horizontal strip keeping Manga, Light Novels, Downloads, and
/// Watch Party one click/D-pad tap away while routing to existing screens.
class NuvioQuickRoutesBar extends StatelessWidget {
  const NuvioQuickRoutesBar({
    super.key,
    this.onManga,
    this.onLightNovels,
    this.onDownloads,
    this.onWatchParty,
  });

  final VoidCallback? onManga;
  final VoidCallback? onLightNovels;
  final VoidCallback? onDownloads;
  final VoidCallback? onWatchParty;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        height: 40,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          children: [
            _QuickRouteChip(
              icon: Icons.menu_book_rounded,
              label: 'Manga',
              onTap: onManga ?? () => NuvioRouteBridge.openManga(context),
            ),
            const SizedBox(width: 8),
            _QuickRouteChip(
              icon: Icons.auto_stories_rounded,
              label: 'Light Novels',
              onTap: onLightNovels ??
                  () => NuvioRouteBridge.openLightNovels(context),
            ),
            const SizedBox(width: 8),
            _QuickRouteChip(
              icon: Icons.download_rounded,
              label: 'Downloads',
              onTap:
                  onDownloads ?? () => NuvioRouteBridge.openDownloads(context),
            ),
            const SizedBox(width: 8),
            _QuickRouteChip(
              icon: Icons.groups_rounded,
              label: 'Watch Party',
              onTap: onWatchParty ??
                  () => NuvioRouteBridge.openWatchParty(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickRouteChip extends StatefulWidget {
  const _QuickRouteChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  State<_QuickRouteChip> createState() => _QuickRouteChipState();
}

class _QuickRouteChipState extends State<_QuickRouteChip> {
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
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: _focused ? tokens.elevatedSurface : tokens.cardSurface,
            borderRadius: BorderRadius.circular(999),
            border: _focused
                ? tokens.focusBorder(focused: true)
                : Border.all(color: tokens.pillBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(widget.icon, size: 15, color: tokens.textSecondary),
              const SizedBox(width: 6),
              Text(
                widget.label,
                style: TextStyle(
                  color: tokens.textPrimary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
