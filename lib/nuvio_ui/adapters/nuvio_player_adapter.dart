import 'package:flutter/foundation.dart';

import '../../features/player/tv_exo_controller.dart';

/// Read-only snapshot of active player state for the Nuvio Player HUD.
@immutable
class NuvioPlayerSnapshot {
  const NuvioPlayerSnapshot({
    this.positionMs = 0,
    this.durationMs = 0,
    this.isPlaying = false,
    this.isBuffering = false,
    this.hasEnded = false,
    this.error,
  });

  final int positionMs;
  final int durationMs;
  final bool isPlaying;
  final bool isBuffering;
  final bool hasEnded;
  final String? error;

  double get progress =>
      durationMs > 0 ? (positionMs / durationMs).clamp(0.0, 1.0) : 0.0;
}

/// Thin adapter exposing [TvExoController] listenables without touching
/// `libmpv` or native player internals.
class NuvioPlayerAdapter {
  NuvioPlayerAdapter(this._controller);

  final TvExoController _controller;

  ValueListenable<int> get positionMs => _controller.position;
  ValueListenable<int> get durationMs => _controller.duration;
  ValueListenable<bool> get isPlaying => _controller.playing;
  ValueListenable<bool> get isBuffering => _controller.buffering;
  ValueListenable<bool> get hasEnded => _controller.ended;
  ValueListenable<String?> get error => _controller.playerError;

  NuvioPlayerSnapshot snapshot() => NuvioPlayerSnapshot(
        positionMs: _controller.position.value,
        durationMs: _controller.duration.value,
        isPlaying: _controller.playing.value,
        isBuffering: _controller.buffering.value,
        hasEnded: _controller.ended.value,
        error: _controller.playerError.value,
      );
}
