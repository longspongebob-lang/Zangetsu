import 'package:flutter/material.dart';

import '../../core/models/home_section.dart';
import '../../core/models/media_item.dart';
import '../theme/nuvio_tokens.dart';
import 'nuvio_poster_card.dart';

/// Virtualized horizontal poster row using [ListView.builder] with fixed
/// [itemExtent] and [RepaintBoundary] isolation.
class NuvioPosterRow extends StatelessWidget {
  const NuvioPosterRow({
    super.key,
    required this.section,
    required this.onItemTap,
    this.onItemFocusChange,
    this.cardWidth = 132,
    this.cardSpacing = 12,
    this.posterHeight = 192,
  });

  final HomeSection section;
  final ValueChanged<MediaItem> onItemTap;
  final void Function(int index, bool focused)? onItemFocusChange;
  final double cardWidth;
  final double cardSpacing;
  final double posterHeight;

  static const double rowHeight = 264;

  @override
  Widget build(BuildContext context) {
    final tokens = NuvioTokens.of(context);
    final itemExtent = cardWidth + cardSpacing;

    return RepaintBoundary(
      child: SizedBox(
        height: rowHeight,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                section.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: tokens.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: section.items.length,
                itemExtent: itemExtent,
                itemBuilder: (context, index) {
                  final item = section.items[index];
                  return Padding(
                    padding: EdgeInsets.only(right: cardSpacing),
                    child: NuvioPosterCard(
                      item: item,
                      width: cardWidth,
                      posterHeight: posterHeight,
                      onTap: () => onItemTap(item),
                      onFocusChange: (focused) =>
                          onItemFocusChange?.call(index, focused),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
