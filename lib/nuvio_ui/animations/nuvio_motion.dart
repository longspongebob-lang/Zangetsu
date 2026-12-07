import 'package:flutter/material.dart';

import '../brand/streamx_brand.dart';
import '../theme/nuvio_tokens.dart';

/// Zero-lag GPU-friendly motion tokens for StreamX Nuvio UI.
abstract final class NuvioMotion {
  static const Duration splashDuration = Duration(milliseconds: 550);
  static const Duration focusScaleDuration = Duration(milliseconds: 150);
  static const Duration pillSlideDuration = Duration(milliseconds: 180);
  static const double focusScaleFactor = 1.04;
  static const Curve easeOutCubic = Curves.easeOutCubic;
}

/// Non-blocking ~550ms OLED splash overlay (`ScaleTransition` 0.92 -> 1.0 +
/// `FadeTransition` out into [child] Home without delaying startup).
class NuvioOledSplash extends StatefulWidget {
  const NuvioOledSplash({
    super.key,
    required this.child,
    this.enabled = true,
  });

  final Widget child;
  final bool enabled;

  @override
  State<NuvioOledSplash> createState() => _NuvioOledSplashState();
}

class _NuvioOledSplashState extends State<NuvioOledSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _fadeOut;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _done = !widget.enabled;
    _controller = AnimationController(
      vsync: this,
      duration: NuvioMotion.splashDuration,
    );
    _scale = Tween<double>(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.65, curve: NuvioMotion.easeOutCubic),
      ),
    );
    _fadeOut = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.55, 1.0, curve: NuvioMotion.easeOutCubic),
      ),
    );
    if (widget.enabled) {
      _controller.addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() => _done = true);
        }
      });
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_done) return widget.child;
    final tokens = NuvioTokens.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        IgnorePointer(
          child: FadeTransition(
            opacity: _fadeOut,
            child: RepaintBoundary(
              child: ColoredBox(
                color: tokens.background,
                child: Center(
                  child: ScaleTransition(
                    scale: _scale,
                    child: StreamXWordmark(
                      fontSize: 36,
                      accentColor: tokens.accent,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 150ms `easeOutCubic` GPU `Transform.scale` (`1.04x`) wrapper for focusable
/// TV/mobile cards.
class NuvioFocusScale extends StatefulWidget {
  const NuvioFocusScale({
    super.key,
    required this.focused,
    required this.child,
    this.scale = NuvioMotion.focusScaleFactor,
    this.duration = NuvioMotion.focusScaleDuration,
  });

  final bool focused;
  final Widget child;
  final double scale;
  final Duration duration;

  @override
  State<NuvioFocusScale> createState() => _NuvioFocusScaleState();
}

class _NuvioFocusScaleState extends State<NuvioFocusScale>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
      value: widget.focused ? 1.0 : 0.0,
    );
    _scaleAnim = Tween<double>(begin: 1.0, end: widget.scale).animate(
      CurvedAnimation(parent: _controller, curve: NuvioMotion.easeOutCubic),
    );
  }

  @override
  void didUpdateWidget(covariant NuvioFocusScale oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.focused != oldWidget.focused) {
      if (widget.focused) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _scaleAnim,
      builder: (context, child) => Transform.scale(
        scale: _scaleAnim.value,
        child: child,
      ),
      child: widget.child,
    );
  }
}
