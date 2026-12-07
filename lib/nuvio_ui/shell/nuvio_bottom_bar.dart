import 'package:flutter/material.dart';

import '../theme/nuvio_tokens.dart';
import 'nuvio_left_rail.dart';

/// Slim OLED bottom navigation bar for portrait phones.
class NuvioBottomBar extends StatelessWidget {
  const NuvioBottomBar({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final tokens = NuvioTokens.of(context);

    return RepaintBoundary(
      child: Container(
        decoration: BoxDecoration(
          color: tokens.cardSurface,
          border: Border(top: BorderSide(color: tokens.pillBorder)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 58,
            child: Row(
              children: [
                for (int i = 0; i < NuvioNavDestination.values.length; i++)
                  Expanded(
                    child: _BottomBarItem(
                      destination: NuvioNavDestination.values[i],
                      selected: i == selectedIndex,
                      tokens: tokens,
                      onTap: () => onSelected(i),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomBarItem extends StatelessWidget {
  const _BottomBarItem({
    required this.destination,
    required this.selected,
    required this.tokens,
    required this.onTap,
  });

  final NuvioNavDestination destination;
  final bool selected;
  final NuvioTokens tokens;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? tokens.accent : tokens.textSecondary;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(destination.icon, size: 20, color: color),
          const SizedBox(height: 2),
          Text(
            destination.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
