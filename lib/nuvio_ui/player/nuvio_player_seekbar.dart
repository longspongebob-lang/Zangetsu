import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/nuvio_tokens.dart';

/// Minimalist Nuvio-style player seekbar with scrub preview and D-pad
/// left/right 10-second seek support.
class NuvioPlayerSeekbar extends StatefulWidget {
  const NuvioPlayerSeekbar({
    super.key,
    required this.positionMs,
    required this.durationMs,
    required this.onSeekMs,
    this.focusNode,
  });

  final int positionMs;
  final int durationMs;
  final ValueChanged<int> onSeekMs;
  final FocusNode? focusNode;

  @override
  State<NuvioPlayerSeekbar> createState() => _NuvioPlayerSeekbarState();
}

class _NuvioPlayerSeekbarState extends State<NuvioPlayerSeekbar> {
  double? _dragFraction;
  bool _focused = false;

  String _formatMs(int ms) {
    final totalSeconds = (ms / 1000).floor().clamp(0, 86400 * 10);
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    final mm = minutes.toString().padLeft(2, '0');
    final ss = seconds.toString().padLeft(2, '0');
    if (hours > 0) return '$hours:$mm:$ss';
    return '$mm:$ss';
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent || widget.durationMs <= 0) {
      return KeyEventResult.ignored;
    }
    const stepMs = 10000;
    if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      final target = (widget.positionMs - stepMs).clamp(0, widget.durationMs);
      widget.onSeekMs(target);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      final target = (widget.positionMs + stepMs).clamp(0, widget.durationMs);
      widget.onSeekMs(target);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = NuvioTokens.of(context);
    final duration = widget.durationMs;
    final liveFraction = duration > 0
        ? (widget.positionMs / duration).clamp(0.0, 1.0)
        : 0.0;
    final shownFraction = _dragFraction ?? liveFraction;
    final shownMs = duration > 0 ? (shownFraction * duration).round() : 0;

    return RepaintBoundary(
      child: Focus(
        focusNode: widget.focusNode,
        onFocusChange: (f) {
          if (_focused != f) setState(() => _focused = f);
        },
        onKeyEvent: _handleKey,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: _focused ? tokens.focusBorder(focused: true) : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SliderTheme(
                data: SliderThemeData(
                  trackHeight: _focused ? 5.0 : 3.5,
                  activeTrackColor: tokens.accent,
                  inactiveTrackColor: Colors.white24,
                  thumbColor: tokens.accent,
                  overlayColor: tokens.accent.withValues(alpha: 0.18),
                  thumbShape: RoundSliderThumbShape(
                    enabledThumbRadius: _focused ? 7.5 : 6.0,
                  ),
                ),
                child: Slider(
                  value: shownFraction,
                  onChangeStart: duration > 0
                      ? (v) => setState(() => _dragFraction = v)
                      : null,
                  onChanged: duration > 0
                      ? (v) => setState(() => _dragFraction = v)
                      : null,
                  onChangeEnd: duration > 0
                      ? (v) {
                          setState(() => _dragFraction = null);
                          widget.onSeekMs((v * duration).round());
                        }
                      : null,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _formatMs(shownMs),
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Text(
                      _formatMs(duration),
                      style: TextStyle(
                        color: tokens.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        fontFeatures: const [FontFeature.tabularFigures()],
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
  }
}
