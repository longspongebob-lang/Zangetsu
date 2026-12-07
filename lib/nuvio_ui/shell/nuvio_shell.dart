import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/theme_controller.dart';
import '../adapters/nuvio_mode_adapter.dart';
import '../theme/nuvio_tokens.dart';
import 'nuvio_bottom_bar.dart';
import 'nuvio_left_rail.dart';
import 'nuvio_upper_bar.dart';

/// StreamX Two-Bar Navigation Shell:
/// - **Left Bar**: Collapsible Nuvio icon rail on TV / wide screens; slim
///   bottom bar on portrait phones.
/// - **Upper Bar**: Centered floating pill switcher (`Anime | Movies | Series`).
/// - **TV D-Pad Focus Contract**:
///   - Up from Hero / Row 1 -> Upper Bar
///   - Down from Upper Bar -> Hero / Row 1
///   - Left from leftmost card or `Anime` pill -> Left Bar
///   - Back inside a row -> item 0 first (via [onBackToRowStart]), then Left Bar
class NuvioShell extends StatefulWidget {
  const NuvioShell({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.child,
    this.modeAdapter,
    this.isTv = false,
    this.showUpperBar = true,
    this.isAtRowStart = true,
    this.onBackToRowStart,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final Widget child;
  final NuvioModeAdapter? modeAdapter;
  final bool isTv;
  final bool showUpperBar;

  /// Whether the currently focused card in content is at column index 0.
  final bool isAtRowStart;

  /// Moves focus to item 0 of the current row before backing out to Left Bar.
  final VoidCallback? onBackToRowStart;

  @override
  State<NuvioShell> createState() => _NuvioShellState();
}

class _NuvioShellState extends State<NuvioShell> {
  late final NuvioModeAdapter _modeAdapter;
  late final bool _ownsModeAdapter;

  final FocusNode _leftBarFocusNode = FocusNode(debugLabel: 'nuvio-left-bar');
  final FocusNode _upperBarFocusNode = FocusNode(debugLabel: 'nuvio-upper-bar');
  final FocusNode _contentFocusNode = FocusNode(debugLabel: 'nuvio-content');

  @override
  void initState() {
    super.initState();
    _ownsModeAdapter = widget.modeAdapter == null;
    _modeAdapter = widget.modeAdapter ?? NuvioModeAdapter();
  }

  @override
  void dispose() {
    if (_ownsModeAdapter) _modeAdapter.dispose();
    _leftBarFocusNode.dispose();
    _upperBarFocusNode.dispose();
    _contentFocusNode.dispose();
    super.dispose();
  }

  void _focusLeftBar() => _leftBarFocusNode.requestFocus();
  void _focusUpperBar() => _upperBarFocusNode.requestFocus();
  void _focusContent() => _contentFocusNode.requestFocus();

  KeyEventResult _handleContentKey(FocusNode node, KeyEvent event) {
    if (!widget.isTv || event is! KeyDownEvent) return KeyEventResult.ignored;

    if (event.logicalKey == LogicalKeyboardKey.arrowUp && widget.showUpperBar) {
      // Only intercept if focus is at the top content boundary when caller
      // hasn't handled vertical movement within rows.
      _focusUpperBar();
      return KeyEventResult.handled;
    }

    if (event.logicalKey == LogicalKeyboardKey.arrowLeft && widget.isAtRowStart) {
      _focusLeftBar();
      return KeyEventResult.handled;
    }

    if (event.logicalKey == LogicalKeyboardKey.goBack ||
        event.logicalKey == LogicalKeyboardKey.escape) {
      if (!widget.isAtRowStart && widget.onBackToRowStart != null) {
        widget.onBackToRowStart!();
      } else {
        _focusLeftBar();
      }
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: ThemeController.revision,
      builder: (context, _, _) {
        final tokens = NuvioTokens.fromAccent(AppColors.accent);
        final baseTheme = Theme.of(context);
        final themed = baseTheme.copyWith(
          scaffoldBackgroundColor: tokens.background,
          extensions: [
            ...baseTheme.extensions.values
                .where((ext) => ext is! NuvioTokens),
            tokens,
          ],
        );

        final useRail =
            widget.isTv || MediaQuery.sizeOf(context).width >= 600;

        return Theme(
          data: themed,
          child: Scaffold(
            backgroundColor: tokens.background,
            bottomNavigationBar: useRail
                ? null
                : NuvioBottomBar(
                    selectedIndex: widget.selectedIndex,
                    onSelected: widget.onDestinationSelected,
                  ),
            body: FocusTraversalGroup(
              policy: OrderedTraversalPolicy(),
              child: Row(
                children: [
                  if (useRail)
                    NuvioLeftRail(
                      selectedIndex: widget.selectedIndex,
                      onSelected: widget.onDestinationSelected,
                      railFocusNode: _leftBarFocusNode,
                      onMoveRightToContent: _focusContent,
                    ),
                  Expanded(
                    child: Stack(
                      children: [
                        Focus(
                          focusNode: _contentFocusNode,
                          onKeyEvent: _handleContentKey,
                          child: FocusTraversalGroup(
                            policy: OrderedTraversalPolicy(),
                            child: widget.child,
                          ),
                        ),
                        if (widget.showUpperBar)
                          Positioned(
                            top: MediaQuery.paddingOf(context).top + 12,
                            left: 0,
                            right: 0,
                            child: NuvioUpperBar(
                              modeAdapter: _modeAdapter,
                              upperBarFocusNode: _upperBarFocusNode,
                              onMoveLeftToRail: useRail ? _focusLeftBar : null,
                              onMoveDownToContent: _focusContent,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
