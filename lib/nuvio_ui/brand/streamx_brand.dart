import 'package:flutter/material.dart';

/// Brand constants and lightweight mark for StreamX.
abstract final class StreamXBrand {
  static const String appName = 'StreamX';
  static const String tagline = 'Stream Everything';
}

/// Compact, zero-allocation wordmark widget for headers and splash surfaces.
class StreamXWordmark extends StatelessWidget {
  const StreamXWordmark({
    super.key,
    this.fontSize = 20,
    this.accentColor = const Color(0xFFE50914),
  });

  final double fontSize;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final baseStyle = TextStyle(
      fontSize: fontSize,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.5,
      color: Theme.of(context).colorScheme.onSurface,
    );

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: 'Stream', style: baseStyle),
          TextSpan(
            text: 'X',
            style: baseStyle.copyWith(color: accentColor),
          ),
        ],
      ),
    );
  }
}
