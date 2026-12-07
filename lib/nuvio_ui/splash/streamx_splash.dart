import 'package:flutter/material.dart';

/// Non-blocking ~600ms GPU-composited StreamX opening animation overlay.
///
/// Renders [child] (Home) underneath immediately so startup is never blocked,
/// while playing a 3-stage OLED `#000000` intro:
/// - Stage 1 (`0–260ms`, `easeOutCubic`): White interlocking `X` scales
///   `0.90 -> 1.0` ([ScaleTransition]) + fades in ([FadeTransition]).
/// - Stage 2 (`220–420ms`, `easeOutCubic`): Crimson `#E50914` play-triangle
///   slides `10px` from the left ([SlideTransition]) + fades in.
/// - Stage 3 (`440–600ms`): Smooth [FadeTransition] out into [child].
class StreamXSplash extends StatefulWidget {
  const StreamXSplash({
    super.key,
    required this.child,
    this.enabled = true,
  });

  final Widget child;
  final bool enabled;

  @override
  State<StreamXSplash> createState() => _StreamXSplashState();
}

class _StreamXSplashState extends State<StreamXSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _xScale;
  late final Animation<double> _xFade;
  late final Animation<Offset> _playSlide;
  late final Animation<double> _playFade;
  late final Animation<double> _overlayFadeOut;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _done = !widget.enabled;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    // Stage 1: 0-260ms (0.0 .. 0.433)
    const stage1 = Interval(0.0, 260 / 600, curve: Curves.easeOutCubic);
    _xScale = Tween<double>(begin: 0.90, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: stage1),
    );
    _xFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: stage1),
    );

    // Stage 2: 220-420ms (0.367 .. 0.700)
    const stage2 = Interval(220 / 600, 420 / 600, curve: Curves.easeOutCubic);
    _playSlide = Tween<Offset>(
      begin: const Offset(-10 / 108, 0),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _controller, curve: stage2),
    );
    _playFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: stage2),
    );

    // Stage 3: 440-600ms (0.733 .. 1.0)
    const stage3 = Interval(440 / 600, 1.0, curve: Curves.easeOutCubic);
    _overlayFadeOut = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _controller, curve: stage3),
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

    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        IgnorePointer(
          child: RepaintBoundary(
            child: FadeTransition(
              opacity: _overlayFadeOut,
              child: ColoredBox(
                color: const Color(0xFF000000),
                child: Center(
                  child: SizedBox(
                    width: 108,
                    height: 108,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        FadeTransition(
                          opacity: _xFade,
                          child: ScaleTransition(
                            scale: _xScale,
                            child: const CustomPaint(
                              painter: _StreamXMarkPainter(),
                            ),
                          ),
                        ),
                        FadeTransition(
                          opacity: _playFade,
                          child: SlideTransition(
                            position: _playSlide,
                            child: const CustomPaint(
                              painter: _StreamXPlayTrianglePainter(),
                            ),
                          ),
                        ),
                      ],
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

class _StreamXMarkPainter extends CustomPainter {
  const _StreamXMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 108.0;
    final sy = size.height / 108.0;

    Offset p(double x, double y) => Offset(x * sx, y * sy);

    final whitePaint = Paint()
      ..color = const Color(0xFFFFFFFF)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final blackPaint = Paint()
      ..color = const Color(0xFF000000)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    // Back slash (\)
    final backSlash = Path()
      ..moveTo(p(27, 28).dx, p(27, 28).dy)
      ..lineTo(p(38, 28).dx, p(38, 28).dy)
      ..lineTo(p(80, 80).dx, p(80, 80).dy)
      ..lineTo(p(69, 80).dx, p(69, 80).dy)
      ..close();
    canvas.drawPath(backSlash, whitePaint);

    // Interlock knockout diamond
    final interlock = Path()
      ..moveTo(p(48, 54).dx, p(48, 54).dy)
      ..lineTo(p(54, 47).dx, p(54, 47).dy)
      ..lineTo(p(60, 54).dx, p(60, 54).dy)
      ..lineTo(p(54, 61).dx, p(54, 61).dy)
      ..close();
    canvas.drawPath(interlock, blackPaint);

    // Forward slash (/)
    final forwardSlash = Path()
      ..moveTo(p(27, 80).dx, p(27, 80).dy)
      ..lineTo(p(38, 80).dx, p(38, 80).dy)
      ..lineTo(p(80, 28).dx, p(80, 28).dy)
      ..lineTo(p(69, 28).dx, p(69, 28).dy)
      ..close();
    canvas.drawPath(forwardSlash, whitePaint);
  }

  @override
  bool shouldRepaint(covariant _StreamXMarkPainter oldDelegate) => false;
}

class _StreamXPlayTrianglePainter extends CustomPainter {
  const _StreamXPlayTrianglePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 108.0;
    final sy = size.height / 108.0;

    final crimsonPaint = Paint()
      ..color = const Color(0xFFE50914)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final triangle = Path()
      ..moveTo(66 * sx, 44 * sy)
      ..lineTo(84 * sx, 54 * sy)
      ..lineTo(66 * sx, 64 * sy)
      ..close();
    canvas.drawPath(triangle, crimsonPaint);
  }

  @override
  bool shouldRepaint(covariant _StreamXPlayTrianglePainter oldDelegate) =>
      false;
}
