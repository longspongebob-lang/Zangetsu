# StreamX (`lib/nuvio_ui/`) Implementation Plan

## Constraints
- All new UI widgets, themes, and adapters live in `lib/nuvio_ui/`.
- Do NOT modify `providers/`, native Android/iOS bridges, CloudStream/Aniyomi/JS loaders, `libmpv`/native players, tracker sync (AniList/MAL/Simkl), or non-blocking startup code.
- No new `pubspec.yaml` packages.
- Zero-Lag Rules: no `BackdropFilter`/`ImageFilter.blur` in scrollables/headers; `memCacheWidth` (360px posters, 1280px hero); `RepaintBoundary` on hero, rows, and focusable TV cards; no `Clip.antiAliasWithSaveLayer` or direct `Opacity` animations (use `FadeTransition`/`Transform`); `ListView.builder` with `itemExtent` and `const` widgets.

---

## 1. Rebrand (`Zangetsu` → `StreamX`)
- **Create**:
  - `lib/nuvio_ui/brand/streamx_brand.dart` — app display name (`StreamX`), brand constants, and mark/logo widget.
- **Edit (UI-safe / config only; no native bridges or tracker schemes)**:
  - `lib/core/app_config.dart` — update `kAppName` to `'StreamX'`, announcements/avatar URLs as needed.
  - `lib/core/update/update_service.dart` — update `_repo` and release URLs (remove `codeberg.org/api/v1/repos/VIP-Potato/Zangetsu/...`, point to `longspongebob-lang/Zangetsu` or StreamX repo).
  - `lib/l10n/*.arb` — replace user-facing `Zangetsu` strings with `StreamX` (after checking `l10n/` ARB files).
  - Note: Native `android/` (`com.spyou.watch_app`, `zangetsu://` deep links, `MethodChannel('zangetsu/...')`) and `lib/core/environment.dart` tracker schemes are **untouched** per `AGENTS.md` rule 2.

## 2. Theme & Design Tokens
- **Create**:
  - `lib/nuvio_ui/theme/nuvio_colors.dart` — dark-first palette adapted from `NuvioTV/ui/theme` & `NuvioMobile/core/ui`.
  - `lib/nuvio_ui/theme/nuvio_typography.dart` — typography scale.
  - `lib/nuvio_ui/theme/nuvio_theme.dart` — `ThemeData` builder + adapter integrating with `lib/core/theme/theme_controller.dart`.

## 3. Shell & Navigation
- **Create**:
  - `lib/nuvio_ui/shell/nuvio_shell.dart` — mobile/desktop adaptive navigation shell.
  - `lib/nuvio_ui/shell/nuvio_tv_rail.dart` — TV left navigation rail (D-pad focusable, `RepaintBoundary`).
- **Edit**:
  - `lib/features/shell/root_shell.dart` & `lib/features/shell/root_shell_tv.dart` — thin adapter delegating to `NuvioShell` / `NuvioTvRail`.

## 4. Home Screen
- **Create**:
  - `lib/nuvio_ui/home/nuvio_home_screen.dart` — hero banner (`memCacheWidth: 1280`, `RepaintBoundary`) + horizontal poster rows (`ListView.builder` with `itemExtent`, `memCacheWidth: 360`, `RepaintBoundary` on cards).
  - `lib/nuvio_ui/home/nuvio_poster_card.dart` — `const`-friendly, focusable TV/mobile poster card.
  - `lib/nuvio_ui/adapters/home_state_adapter.dart` — maps `HomeCubit` / `HomeRowsComposer` state to Nuvio UI models.
- **Edit**:
  - `lib/features/home/` screen entrypoints — wire to `NuvioHomeScreen`.

## 5. Details Screen
- **Create**:
  - `lib/nuvio_ui/details/nuvio_details_screen.dart` — backdrop hero (`memCacheWidth: 1280`, `RepaintBoundary`), metadata header, action bar, episodes/chapters list (`ListView.builder` with `itemExtent`).
  - `lib/nuvio_ui/adapters/detail_state_adapter.dart` — maps `DetailCubit` / `SourceSelectCubit` state.
- **Edit**:
  - `lib/features/detail/` screen entrypoints — wire to `NuvioDetailsScreen`.

## 6. Player HUD
- **Create**:
  - `lib/nuvio_ui/player/nuvio_player_hud.dart` — overlay controls, seek bar, episode/source quick-switch, TV D-pad focus handling (reads `PlayerController` / `TvExoController` without modifying `libmpv` or native player internals).
- **Edit**:
  - `lib/features/player/` HUD widget mount — swap in `NuvioPlayerHud`.

## 7. Animations
- **Create**:
  - `lib/nuvio_ui/animations/nuvio_transitions.dart` — `FadeTransition` / `Transform`-based focus scale and route/HUD transitions (no direct `Opacity` animation, no `Clip.antiAliasWithSaveLayer`).
