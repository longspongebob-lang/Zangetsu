# StreamX Hard Rules

1. **UI Location**: ALL new UI widgets, themes, and adapters live in `lib/nuvio_ui/`.
2. **Protected Areas**: NEVER modify `providers/`, native Android/iOS bridges, CloudStream/Aniyomi/JS loaders, `libmpv`/native players, tracker sync (AniList/MAL/Simkl), or non-blocking startup code.
3. **Dependencies**: NO new `pubspec.yaml` packages without explicit approval.
4. **Zero-Lag Rules**:
   - No `BackdropFilter` / `ImageFilter.blur` in scrollables or headers.
   - Enforce `memCacheWidth` (360px posters, 1280px hero).
   - Wrap hero, rows, and focusable TV cards in `RepaintBoundary`.
   - No `Clip.antiAliasWithSaveLayer` or animating `Opacity` directly (use `FadeTransition` / `Transform`).
   - Use `ListView.builder` with `itemExtent` and `const` widgets.
5. **Verification**: Always run `flutter analyze` and fix all errors before finishing any prompt.
