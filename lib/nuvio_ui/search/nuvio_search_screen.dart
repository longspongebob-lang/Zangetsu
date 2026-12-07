import 'package:flutter/material.dart';

import '../../core/models/media_item.dart';
import '../../features/search/bloc/search_state.dart';
import '../adapters/nuvio_mode_adapter.dart';
import '../adapters/nuvio_route_bridge.dart';
import '../home/nuvio_poster_card.dart';
import '../theme/nuvio_tokens.dart';

/// Nuvio-styled Search view scoped automatically to the active Upper Bar tab
/// (`Anime` | `Movies` | `Series`) via [modeAdapter].
class NuvioSearchScreen extends StatefulWidget {
  const NuvioSearchScreen({
    super.key,
    required this.state,
    this.modeAdapter,
    this.initialQuery = '',
    this.onQuerySubmitted,
    this.onQueryChanged,
    this.onClear,
    this.onItemTap,
  });

  final SearchState state;
  final NuvioModeAdapter? modeAdapter;
  final String initialQuery;
  final ValueChanged<String>? onQuerySubmitted;
  final ValueChanged<String>? onQueryChanged;
  final VoidCallback? onClear;
  final ValueChanged<MediaItem>? onItemTap;

  @override
  State<NuvioSearchScreen> createState() => _NuvioSearchScreenState();
}

class _NuvioSearchScreenState extends State<NuvioSearchScreen> {
  late final TextEditingController _controller;
  late final NuvioModeAdapter _modeAdapter;
  late final bool _ownsModeAdapter;
  final FocusNode _inputFocusNode = FocusNode(debugLabel: 'nuvio-search-input');

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialQuery);
    _ownsModeAdapter = widget.modeAdapter == null;
    _modeAdapter = widget.modeAdapter ?? NuvioModeAdapter();
  }

  @override
  void dispose() {
    _controller.dispose();
    _inputFocusNode.dispose();
    if (_ownsModeAdapter) _modeAdapter.dispose();
    super.dispose();
  }

  List<MediaItem> _scopedItems(NuvioMediaFilter filter) {
    final base = widget.state.visibleResults.isNotEmpty
        ? widget.state.visibleResults
        : widget.state.trending;
    return NuvioRouteBridge.scopeItems(base, filter);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = NuvioTokens.of(context);
    final topInset = MediaQuery.paddingOf(context).top;

    return ColoredBox(
      color: tokens.background,
      child: ValueListenableBuilder<NuvioMediaFilter>(
        valueListenable: _modeAdapter.filterNotifier,
        builder: (context, activeFilter, _) {
          final items = _scopedItems(activeFilter);
          final isTrending = widget.state.visibleResults.isEmpty &&
              widget.state.query.trim().isEmpty;

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20, topInset + 64, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Search',
                            style: TextStyle(
                              color: tokens.textPrimary,
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(width: 10),
                          _ScopeBadge(label: activeFilter.label),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _SearchField(
                        controller: _controller,
                        focusNode: _inputFocusNode,
                        hintText: 'Search ${activeFilter.label.toLowerCase()}…',
                        onChanged: widget.onQueryChanged,
                        onSubmitted: widget.onQuerySubmitted,
                        onClear: () {
                          _controller.clear();
                          widget.onClear?.call();
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.only(bottom: 14),
                  child: NuvioQuickRoutesBar(),
                ),
              ),
              if (widget.state.status == SearchStatus.loading && items.isEmpty)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                )
              else if (items.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 36,
                    ),
                    child: Text(
                      widget.state.error ??
                          'No ${activeFilter.label.toLowerCase()} results found.',
                      style: TextStyle(color: tokens.textTertiary, fontSize: 14),
                    ),
                  ),
                )
              else ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                    child: Text(
                      isTrending
                          ? 'Trending in ${activeFilter.label}'
                          : 'Results (${items.length})',
                      style: TextStyle(
                        color: tokens.textSecondary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 152,
                      mainAxisSpacing: 14,
                      crossAxisSpacing: 12,
                      mainAxisExtent: 236,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final item = items[index];
                        return NuvioPosterCard(
                          item: item,
                          onTap: () {
                            if (widget.onItemTap != null) {
                              widget.onItemTap!(item);
                            } else {
                              NuvioRouteBridge.openDetails(context, item);
                            }
                          },
                        );
                      },
                      childCount: items.length,
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _ScopeBadge extends StatelessWidget {
  const _ScopeBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = NuvioTokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: tokens.accent.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: tokens.accent.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: tokens.accent,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.focusNode,
    required this.hintText,
    this.onChanged,
    this.onSubmitted,
    this.onClear,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String hintText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final tokens = NuvioTokens.of(context);
    return Container(
      height: 46,
      decoration: BoxDecoration(
        color: tokens.cardSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tokens.pillBorder),
      ),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        textInputAction: TextInputAction.search,
        style: TextStyle(color: tokens.textPrimary, fontSize: 14),
        cursorColor: tokens.accent,
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: TextStyle(color: tokens.textTertiary, fontSize: 14),
          prefixIcon: Icon(
            Icons.search_rounded,
            color: tokens.textSecondary,
            size: 20,
          ),
          suffixIcon: ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (_, value, _) {
              if (value.text.isEmpty) return const SizedBox.shrink();
              return IconButton(
                onPressed: onClear,
                icon: Icon(
                  Icons.close_rounded,
                  color: tokens.textTertiary,
                  size: 18,
                ),
              );
            },
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
        ),
      ),
    );
  }
}
