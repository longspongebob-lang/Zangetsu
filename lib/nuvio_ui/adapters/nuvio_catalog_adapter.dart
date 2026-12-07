import '../../core/models/home_section.dart';
import '../../core/models/media_item.dart';
import '../../core/models/provider_info.dart';
import '../../features/home/cubit/home_cubit.dart';
import 'nuvio_mode_adapter.dart';

/// Thin catalog adapter transforming [HomeState] / [HomeSection] into
/// filtered Nuvio UI lists while enforcing zero-lag image decode caps.
abstract final class NuvioCatalogAdapter {
  static const int posterMemCacheWidth = 360;
  static const int heroMemCacheWidth = 1280;

  /// Filters [sections] according to the active [NuvioMediaFilter].
  ///
  /// When [NuvioMediaFilter.movies] or [NuvioMediaFilter.series] is selected,
  /// sections are narrowed by title/item hints while preserving non-empty rows.
  static List<HomeSection> filterSections(
    List<HomeSection>? sections,
    NuvioMediaFilter filter,
  ) {
    if (sections == null || sections.isEmpty) return const [];
    if (filter == NuvioMediaFilter.anime) return sections;

    final wantSeries = filter == NuvioMediaFilter.series;
    final filtered = <HomeSection>[];

    for (final section in sections) {
      final titleLower = section.title.toLowerCase();
      final isExplicitSeriesRow =
          titleLower.contains('series') || titleLower.contains('tv');
      final isExplicitMovieRow = titleLower.contains('movie');

      if (wantSeries && isExplicitMovieRow && !isExplicitSeriesRow) continue;
      if (!wantSeries && isExplicitSeriesRow && !isExplicitMovieRow) continue;

      final items = section.items.where((item) {
        if (item.type == ProviderType.anime) return !wantSeries;
        return true;
      }).toList(growable: false);

      if (items.isNotEmpty) {
        filtered.add(
          HomeSection(
            title: section.title,
            items: items,
            more: section.more,
            lazyFallback: section.lazyFallback,
          ),
        );
      }
    }

    return filtered.isEmpty ? sections : filtered;
  }

  /// Picks the best hero item from [state] for the active [filter].
  static MediaItem? pickHeroItem(HomeState state, NuvioMediaFilter filter) {
    final sections = filterSections(state.sections, filter);
    for (final section in sections) {
      if (section.items.isNotEmpty) return section.items.first;
    }
    return null;
  }
}
