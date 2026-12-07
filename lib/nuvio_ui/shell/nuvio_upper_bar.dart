import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../adapters/nuvio_mode_adapter.dart';
import '../animations/nuvio_motion.dart';
import '../theme/nuvio_tokens.dart';

/// Centered floating pill switcher (`Anime | Movies | Series`) for the
/// StreamX Upper Bar.
class NuvioUpperBar extends StatefulWidget {
  const NuvioUpperBar({
    super.key,
    required this.modeAdapter,
    required this.upperBarFocusNode,
    this.onMoveLeftToRail,
    this.onMoveDownToContent,
  });

  final NuvioModeAdapter modeAdapter;
  final FocusNode upperBarFocusNode;
  final VoidCallback? onMoveLeftToRail;
  final VoidCallback? onMoveDownToContent;

  @override
  State<NuvioUpperBar> createState() => _NuvioUpperBarState();
}

class _NuvioUpperBarState extends State<NuvioUpperBar> {
  late final List<FocusNode> _pillNodes;

  @override
  void initState() {
    super.initState();
    _pillNodes = List.generate(
      NuvioMediaFilter.values.length,
      (i) => FocusNode(debugLabel: 'nuvio-pill-$i'),
    );
    widget.upperBarFocusNode.addListener(_handleBarFocus);
  }

  @override
  void dispose() {
    widget.upperBarFocusNode.removeListener(_handleBarFocus);
    for (final node in _pillNodes) {
      node.dispose();
    }
    super.dispose();
  }

  void _handleBarFocus() {
    if (widget.upperBarFocusNode.hasFocus &&
        !_pillNodes.any((n) => n.hasFocus)) {
      final idx = widget.modeAdapter.currentFilter.index
          .clamp(0, _pillNodes.length - 1);
      _pillNodes[idx].requestFocus();
    }
  }

  KeyEventResult _handlePillKey(int index, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      if (index == 0) {
        widget.onMoveLeftToRail?.call();
      } else {
        _pillNodes[index - 1].requestFocus();
      }
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowRight &&
        index < _pillNodes.length - 1) {
      _pillNodes[index + 1].requestFocus();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      widget.onMoveDownToContent?.call();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = NuvioTokens.of(context);

    return RepaintBoundary(
      child: Focus(
        focusNode: widget.upperBarFocusNode,
        skipTraversal: true,
        child: FocusTraversalGroup(
          policy: OrderedTraversalPolicy(),
          child: Center(
            child: ValueListenableBuilder<NuvioMediaFilter>(
              valueListenable: widget.modeAdapter.filterNotifier,
              builder: (context, activeFilter, _) {
                const pillWidth = 86.0;
                const pillHeight = 34.0;
                return Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: tokens.cardSurface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: tokens.pillBorder),
                  ),
                  child: SizedBox(
                    width: pillWidth * NuvioMediaFilter.values.length,
                    height: pillHeight,
                    child: Stack(
                      children: [
                        AnimatedPositioned(
                          duration: NuvioMotion.pillSlideDuration,
                          curve: NuvioMotion.easeOutCubic,
                          left: activeFilter.index * pillWidth,
                          top: 0,
                          bottom: 0,
                          width: pillWidth,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: tokens.accent,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (int i = 0;
                                i < NuvioMediaFilter.values.length;
                                i++)
                              SizedBox(
                                width: pillWidth,
                                height: pillHeight,
                                child: _ModePill(
                                  label: NuvioMediaFilter.values[i].label,
                                  selected: activeFilter ==
                                      NuvioMediaFilter.values[i],
                                  focusNode: _pillNodes[i],
                                  tokens: tokens,
                                  onTap: () => widget.modeAdapter
                                      .selectFilter(NuvioMediaFilter.values[i]),
                                  onKeyEvent: (_, event) =>
                                      _handlePillKey(i, event),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _ModePill extends StatefulWidget {
  const _ModePill({
    required this.label,
    required this.selected,
    required this.focusNode,
    required this.tokens,
    required this.onTap,
    required this.onKeyEvent,
  });

  final String label;
  final bool selected;
  final FocusNode focusNode;
  final NuvioTokens tokens;
  final VoidCallback onTap;
  final FocusOnKeyEventCallback onKeyEvent;

  @override
  State<_ModePill> createState() => _ModePillState();
}

class _ModePillState extends State<_ModePill> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final tokens = widget.tokens;
    return Focus(
      focusNode: widget.focusNode,
      onFocusChange: (f) => setState(() => _focused = f),
      onKeyEvent: widget.onKeyEvent,
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: _focused && !widget.selected
                ? tokens.elevatedSurface.withValues(alpha: 0.65)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            border: tokens.focusBorder(focused: _focused),
          ),
          alignment: Alignment.center,
          child: Text(
            widget.label,
            style: TextStyle(
              color: widget.selected || _focused
                  ? tokens.textPrimary
                  : tokens.textSecondary,
              fontSize: 13,
              fontWeight: widget.selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
