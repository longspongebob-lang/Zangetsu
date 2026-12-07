import 'package:flutter/material.dart';

import '../theme/nuvio_tokens.dart';

/// Descriptor for a single season pill in [NuvioSeasonSelector].
class NuvioSeasonOption {
  const NuvioSeasonOption({
    required this.seasonNumber,
    required this.label,
    this.episodeCount,
  });

  final int seasonNumber;
  final String label;
  final int? episodeCount;
}

/// Compact horizontal season selector for [NuvioDetailsScreen].
///
/// Focusable per pill for TV D-pad navigation and touch-friendly on mobile.
class NuvioSeasonSelector extends StatelessWidget {
  const NuvioSeasonSelector({
    super.key,
    required this.seasons,
    required this.selectedSeason,
    required this.onSelected,
  });

  final List<NuvioSeasonOption> seasons;
  final int selectedSeason;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    if (seasons.length <= 1) return const SizedBox.shrink();

    return RepaintBoundary(
      child: SizedBox(
        height: 44,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: seasons.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (context, index) {
            final option = seasons[index];
            return _SeasonPill(
              option: option,
              selected: option.seasonNumber == selectedSeason,
              onTap: () => onSelected(option.seasonNumber),
            );
          },
        ),
      ),
    );
  }
}

class _SeasonPill extends StatefulWidget {
  const _SeasonPill({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final NuvioSeasonOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_SeasonPill> createState() => _SeasonPillState();
}

class _SeasonPillState extends State<_SeasonPill> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final tokens = NuvioTokens.of(context);
    final count = widget.option.episodeCount;
    final text = count != null && count > 0
        ? '${widget.option.label} ($count)'
        : widget.option.label;

    return Focus(
      onFocusChange: (focused) {
        if (_focused != focused) setState(() => _focused = focused);
      },
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _focused ? 1.04 : 1.0,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOutCubic,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: widget.selected
                  ? tokens.accent
                  : (_focused ? tokens.elevatedSurface : tokens.cardSurface),
              borderRadius: BorderRadius.circular(999),
              border: _focused
                  ? tokens.focusBorder(focused: true)
                  : Border.all(
                      color: widget.selected
                          ? tokens.accent
                          : tokens.pillBorder,
                    ),
            ),
            alignment: Alignment.center,
            child: Text(
              text,
              style: TextStyle(
                color: widget.selected
                    ? Colors.black
                    : tokens.textPrimary,
                fontSize: 13,
                fontWeight: widget.selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
