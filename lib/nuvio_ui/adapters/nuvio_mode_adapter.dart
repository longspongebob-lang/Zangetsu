import 'package:flutter/foundation.dart';

import '../../core/di/injector.dart';
import '../../core/mode/content_mode.dart';
import '../../core/mode/content_mode_cubit.dart';
import '../../core/zmode/zmode_prefs.dart';
import '../../features/home/cubit/home_cubit.dart';

/// Top-level media filter pills shown in the Upper Bar.
enum NuvioMediaFilter { anime, movies, series }

extension NuvioMediaFilterX on NuvioMediaFilter {
  String get label => switch (this) {
        NuvioMediaFilter.anime => 'Anime',
        NuvioMediaFilter.movies => 'Movies',
        NuvioMediaFilter.series => 'Series',
      };

  StreamKind get streamKind => switch (this) {
        NuvioMediaFilter.anime => StreamKind.anime,
        NuvioMediaFilter.movies => StreamKind.movie,
        NuvioMediaFilter.series => StreamKind.movie,
      };
}

/// Thin adapter bridging the Upper Bar (`Anime | Movies | Series`) to the
/// existing [ContentModeCubit], [ZModePrefs], and [HomeCubit] state.
class NuvioModeAdapter {
  NuvioModeAdapter({NuvioMediaFilter? initialFilter})
      : filterNotifier = ValueNotifier<NuvioMediaFilter>(
          initialFilter ?? _readCurrentFilter(),
        );

  /// When true, inner screens should hide their duplicate mode tabs because
  /// the global Upper Bar owns mode/type switching.
  static const bool hideDuplicateInnerModeTabs = true;

  final ValueNotifier<NuvioMediaFilter> filterNotifier;

  NuvioMediaFilter get currentFilter => filterNotifier.value;

  static NuvioMediaFilter _readCurrentFilter() {
    if (ZModePrefs.streamKind == StreamKind.anime) {
      return NuvioMediaFilter.anime;
    }
    return NuvioMediaFilter.movies;
  }

  /// Applies [filter] to global mode & stream-kind state, then refreshes home
  /// rows if [HomeCubit] is registered.
  Future<void> selectFilter(NuvioMediaFilter filter) async {
    if (filterNotifier.value == filter) return;
    filterNotifier.value = filter;

    if (sl.isRegistered<ContentModeCubit>()) {
      await sl<ContentModeCubit>().setMode(ContentMode.anime);
    }
    await ZModePrefs.setStreamKind(filter.streamKind);

    if (sl.isRegistered<HomeCubit>()) {
      await sl<HomeCubit>().loadForStreamKindChange();
    }
  }

  void dispose() {
    filterNotifier.dispose();
  }
}
