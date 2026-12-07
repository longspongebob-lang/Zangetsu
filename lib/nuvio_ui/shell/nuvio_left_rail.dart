import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/nuvio_tokens.dart';

/// Destinations for the StreamX Nuvio navigation shell.
enum NuvioNavDestination {
  home('Home', Icons.home_rounded),
  search('Search', Icons.search_rounded),
  library('Library', Icons.bookmark_rounded),
  sources('Sources', Icons.extension_rounded),
  downloads('Downloads', Icons.download_rounded),
  settings('Settings', Icons.settings_rounded);

  const NuvioNavDestination(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// Collapsible TV Left Bar icon rail (6 destinations).
///
/// Expands to show labels when any rail item holds focus and collapses to a
/// slim icon strip when focus moves into content.
class NuvioLeftRail extends StatefulWidget {
  const NuvioLeftRail({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.railFocusNode,
    this.onMoveRightToContent,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final FocusNode railFocusNode;
  final VoidCallback? onMoveRightToContent;

  static const double collapsedWidth = 68;
  static const double expandedWidth = 216;
  static const double itemExtent = 52;

  @override
  State<NuvioLeftRail> createState() => _NuvioLeftRailState();
}

class _NuvioLeftRailState extends State<NuvioLeftRail> {
  late final List<FocusNode> _itemNodes;
  bool _expanded = false;

  @override
  void initState() {
    super.initState();
    _itemNodes = List.generate(
      NuvioNavDestination.values.length,
      (i) => FocusNode(debugLabel: 'nuvio-rail-$i'),
    );
    widget.railFocusNode.addListener(_handleRailFocusChange);
  }

  @override
  void dispose() {
    widget.railFocusNode.removeListener(_handleRailFocusChange);
    for (final node in _itemNodes) {
      node.dispose();
    }
    super.dispose();
  }

  void _handleRailFocusChange() {
    final hasFocus = widget.railFocusNode.hasFocus;
    if (hasFocus != _expanded) {
      setState(() => _expanded = hasFocus);
    }
    if (hasFocus && !_itemNodes.any((n) => n.hasFocus)) {
      final idx = widget.selectedIndex.clamp(0, _itemNodes.length - 1);
      _itemNodes[idx].requestFocus();
    }
  }

  KeyEventResult _handleItemKey(int index, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      widget.onMoveRightToContent?.call();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp && index > 0) {
      _itemNodes[index - 1].requestFocus();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowDown &&
        index < _itemNodes.length - 1) {
      _itemNodes[index + 1].requestFocus();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = NuvioTokens.of(context);
    final width =
        _expanded ? NuvioLeftRail.expandedWidth : NuvioLeftRail.collapsedWidth;

    return RepaintBoundary(
      child: Focus(
        focusNode: widget.railFocusNode,
        skipTraversal: true,
        child: FocusTraversalGroup(
          policy: OrderedTraversalPolicy(),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOutCubic,
            width: width,
            color: tokens.cardSurface,
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 10),
            child: ListView.builder(
              itemCount: NuvioNavDestination.values.length,
              itemExtent: NuvioLeftRail.itemExtent,
              itemBuilder: (context, index) {
                final dest = NuvioNavDestination.values[index];
                final selected = index == widget.selectedIndex;
                return _RailTile(
                  destination: dest,
                  selected: selected,
                  expanded: _expanded,
                  focusNode: _itemNodes[index],
                  tokens: tokens,
                  onTap: () => widget.onSelected(index),
                  onKeyEvent: (_, event) => _handleItemKey(index, event),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _RailTile extends StatefulWidget {
  const _RailTile({
    required this.destination,
    required this.selected,
    required this.expanded,
    required this.focusNode,
    required this.tokens,
    required this.onTap,
    required this.onKeyEvent,
  });

  final NuvioNavDestination destination;
  final bool selected;
  final bool expanded;
  final FocusNode focusNode;
  final NuvioTokens tokens;
  final VoidCallback onTap;
  final FocusOnKeyEventCallback onKeyEvent;

  @override
  State<_RailTile> createState() => _RailTileState();
}

class _RailTileState extends State<_RailTile> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final tokens = widget.tokens;
    final fg = widget.selected || _focused
        ? tokens.textPrimary
        : tokens.textSecondary;

    return Focus(
      focusNode: widget.focusNode,
      onFocusChange: (f) => setState(() => _focused = f),
      onKeyEvent: widget.onKeyEvent,
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: widget.selected
                ? tokens.accent.withValues(alpha: 0.18)
                : (_focused ? tokens.elevatedSurface : Colors.transparent),
            borderRadius: BorderRadius.circular(12),
            border: tokens.focusBorder(focused: _focused),
          ),
          child: Row(
            children: [
              Icon(
                widget.destination.icon,
                size: 20,
                color: widget.selected ? tokens.accent : fg,
              ),
              if (widget.expanded) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.destination.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: fg,
                      fontSize: 14,
                      fontWeight:
                          widget.selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
