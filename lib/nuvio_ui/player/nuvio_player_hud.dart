import 'dart:async';

import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart' show AudioTrack, SubtitleTrack;

import '../../core/models/video_source.dart';
import '../../features/player/player_controller.dart';
import '../../features/player/tv_exo_controller.dart';
import '../theme/nuvio_tokens.dart';
import 'nuvio_player_seekbar.dart';

/// Unified track/source item shown in the Nuvio Player HUD selector sheet.
@immutable
class NuvioHudOption {
  const NuvioHudOption({
    required this.id,
    required this.label,
    this.selected = false,
  });

  final String id;
  final String label;
  final bool selected;
}

/// Minimalist Nuvio-style Player HUD overlay wired strictly to existing
/// [TvExoController] (native TV ExoPlayer) or [PlayerCubit] (`libmpv`).
///
/// Uses [FadeTransition] (no direct `Opacity` animation), zero
/// `BackdropFilter`, and [RepaintBoundary] isolation.
class NuvioPlayerHud extends StatefulWidget {
  const NuvioPlayerHud({
    super.key,
    required this.title,
    this.subtitle,
    this.exoController,
    this.mpvController,
    this.visible = true,
    this.onBack,
    this.onSourcePillTap,
  }) : assert(
          exoController != null || mpvController != null,
          'Provide either exoController or mpvController',
        );

  final String title;
  final String? subtitle;
  final TvExoController? exoController;
  final PlayerCubit? mpvController;
  final bool visible;
  final VoidCallback? onBack;
  final VoidCallback? onSourcePillTap;

  @override
  State<NuvioPlayerHud> createState() => _NuvioPlayerHudState();
}

class _NuvioPlayerHudState extends State<NuvioPlayerHud>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fadeController;
  late final Animation<double> _fadeAnimation;

  StreamSubscription<Duration>? _mpvPosSub;
  StreamSubscription<Duration>? _mpvDurSub;
  StreamSubscription<bool>? _mpvPlaySub;
  StreamSubscription<bool>? _mpvBufSub;

  int _mpvPositionMs = 0;
  int _mpvDurationMs = 0;
  bool _mpvPlaying = false;
  bool _mpvBuffering = false;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
      value: widget.visible ? 1.0 : 0.0,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOutCubic,
    );
    _attachMpvStreams();
  }

  @override
  void didUpdateWidget(covariant NuvioPlayerHud oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible != oldWidget.visible) {
      if (widget.visible) {
        _fadeController.forward();
      } else {
        _fadeController.reverse();
      }
    }
    if (widget.mpvController != oldWidget.mpvController) {
      _detachMpvStreams();
      _attachMpvStreams();
    }
  }

  void _attachMpvStreams() {
    final mpv = widget.mpvController;
    if (mpv == null) return;
    _mpvPositionMs = mpv.player.state.position.inMilliseconds;
    _mpvDurationMs = mpv.player.state.duration.inMilliseconds;
    _mpvPlaying = mpv.player.state.playing;
    _mpvBuffering = mpv.player.state.buffering;

    _mpvPosSub = mpv.player.stream.position.listen((d) {
      final ms = d.inMilliseconds;
      if (ms != _mpvPositionMs && mounted) {
        setState(() => _mpvPositionMs = ms);
      }
    });
    _mpvDurSub = mpv.player.stream.duration.listen((d) {
      final ms = d.inMilliseconds;
      if (ms != _mpvDurationMs && mounted) {
        setState(() => _mpvDurationMs = ms);
      }
    });
    _mpvPlaySub = mpv.player.stream.playing.listen((p) {
      if (p != _mpvPlaying && mounted) {
        setState(() => _mpvPlaying = p);
      }
    });
    _mpvBufSub = mpv.player.stream.buffering.listen((b) {
      if (b != _mpvBuffering && mounted) {
        setState(() => _mpvBuffering = b);
      }
    });
  }

  void _detachMpvStreams() {
    _mpvPosSub?.cancel();
    _mpvDurSub?.cancel();
    _mpvPlaySub?.cancel();
    _mpvBufSub?.cancel();
    _mpvPosSub = null;
    _mpvDurSub = null;
    _mpvPlaySub = null;
    _mpvBufSub = null;
  }

  @override
  void dispose() {
    _detachMpvStreams();
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _togglePlayPause(bool currentlyPlaying) async {
    final exo = widget.exoController;
    if (exo != null) {
      if (currentlyPlaying) {
        await exo.pause();
      } else {
        await exo.play();
      }
      return;
    }
    await widget.mpvController?.player.playOrPause();
  }

  Future<void> _seekToMs(int targetMs) async {
    final exo = widget.exoController;
    if (exo != null) {
      await exo.seek(targetMs);
      return;
    }
    await widget.mpvController?.player.seek(Duration(milliseconds: targetMs));
  }

  Future<void> _openAudioPicker() async {
    final exo = widget.exoController;
    if (exo != null) {
      final tracks = exo.audioTracks.value;
      final options = tracks
          .map(
            (t) => NuvioHudOption(
              id: t.id,
              label: t.label ?? (t.language.isNotEmpty ? t.language : t.id),
              selected: t.selected,
            ),
          )
          .toList(growable: false);
      final chosen = await _showOptionSheet('Audio Track', options);
      if (chosen != null) await exo.selectAudioTrack(chosen);
      return;
    }

    final mpv = widget.mpvController;
    if (mpv == null) return;
    final tracks = mpv.state.tracks.audio
        .where((t) => t.id != 'auto' && t.id != 'no')
        .toList(growable: false);
    final activeId = mpv.player.state.track.audio.id;
    final options = tracks
        .map(
          (t) => NuvioHudOption(
            id: t.id,
            label: t.title ?? t.language ?? t.id,
            selected: t.id == activeId,
          ),
        )
        .toList(growable: false);
    final chosen = await _showOptionSheet('Audio Track', options);
    if (chosen == null) return;
    final match = tracks.cast<AudioTrack?>().firstWhere(
          (t) => t?.id == chosen,
          orElse: () => null,
        );
    if (match != null) await mpv.setAudioTrack(match);
  }

  Future<void> _openSubtitlePicker() async {
    final exo = widget.exoController;
    if (exo != null) {
      final tracks = exo.textTracks.value;
      final anySelected = tracks.any((t) => t.selected);
      final options = <NuvioHudOption>[
        NuvioHudOption(id: '__off__', label: 'Off', selected: !anySelected),
        ...tracks.map(
          (t) => NuvioHudOption(
            id: t.id,
            label: t.label ?? (t.language.isNotEmpty ? t.language : t.id),
            selected: t.selected,
          ),
        ),
      ];
      final chosen = await _showOptionSheet('Subtitles', options);
      if (chosen != null) {
        await exo.selectTextTrack(chosen == '__off__' ? null : chosen);
      }
      return;
    }

    final mpv = widget.mpvController;
    if (mpv == null) return;
    final tracks = mpv.state.tracks.subtitle
        .where((t) => t.id != 'auto' && t.id != 'no')
        .toList(growable: false);
    final activeId = mpv.player.state.track.subtitle.id;
    final options = <NuvioHudOption>[
      NuvioHudOption(
        id: '__off__',
        label: 'Off',
        selected: activeId == 'no' || activeId.isEmpty,
      ),
      ...tracks.map(
        (t) => NuvioHudOption(
          id: t.id,
          label: t.title ?? t.language ?? t.id,
          selected: t.id == activeId,
        ),
      ),
    ];
    final chosen = await _showOptionSheet('Subtitles', options);
    if (chosen == null) return;
    if (chosen == '__off__') {
      await mpv.player.setSubtitleTrack(SubtitleTrack.no());
      return;
    }
    final match = tracks.cast<SubtitleTrack?>().firstWhere(
          (t) => t?.id == chosen,
          orElse: () => null,
        );
    if (match != null) await mpv.player.setSubtitleTrack(match);
  }

  Future<void> _openSourcePicker() async {
    if (widget.onSourcePillTap != null) {
      widget.onSourcePillTap!();
      return;
    }
    final mpv = widget.mpvController;
    if (mpv == null) return;
    final sources = mpv.state.sources;
    final activeUrl = mpv.state.active?.url;
    final options = sources
        .map(
          (s) => NuvioHudOption(
            id: s.url,
            label: (s.quality != null && s.quality!.isNotEmpty)
                ? s.quality!
                : s.url,
            selected: s.url == activeUrl,
          ),
        )
        .toList(growable: false);
    final chosen = await _showOptionSheet('Source', options);
    if (chosen == null) return;
    final match = sources.cast<VideoSource?>().firstWhere(
          (s) => s?.url == chosen,
          orElse: () => null,
        );
    if (match != null) await mpv.selectSource(match);
  }

  Future<String?> _showOptionSheet(
    String heading,
    List<NuvioHudOption> options,
  ) {
    final tokens = NuvioTokens.of(context);
    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: tokens.cardSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  heading,
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                if (options.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'No options available.',
                      style: TextStyle(
                        color: tokens.textTertiary,
                        fontSize: 13.5,
                      ),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 280),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemExtent: 46,
                      itemCount: options.length,
                      itemBuilder: (_, index) {
                        final opt = options[index];
                        return ListTile(
                          dense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 8,
                          ),
                          title: Text(
                            opt.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: opt.selected
                                  ? tokens.accent
                                  : tokens.textPrimary,
                              fontWeight: opt.selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                          trailing: opt.selected
                              ? Icon(
                                  Icons.check_rounded,
                                  color: tokens.accent,
                                  size: 18,
                                )
                              : null,
                          onTap: () => Navigator.of(ctx).pop(opt.id),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final exo = widget.exoController;
    if (exo != null) {
      return AnimatedBuilder(
        animation: Listenable.merge([
          exo.position,
          exo.duration,
          exo.playing,
          exo.buffering,
        ]),
        builder: (context, _) => _buildOverlay(
          positionMs: exo.position.value,
          durationMs: exo.duration.value,
          playing: exo.playing.value,
          buffering: exo.buffering.value,
        ),
      );
    }
    return _buildOverlay(
      positionMs: _mpvPositionMs,
      durationMs: _mpvDurationMs,
      playing: _mpvPlaying,
      buffering: _mpvBuffering,
    );
  }

  Widget _buildOverlay({
    required int positionMs,
    required int durationMs,
    required bool playing,
    required bool buffering,
  }) {
    final tokens = NuvioTokens.of(context);
    final padding = MediaQuery.paddingOf(context);

    return IgnorePointer(
      ignoring: !widget.visible,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: RepaintBoundary(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  tokens.background.withValues(alpha: 0.72),
                  Colors.transparent,
                  Colors.transparent,
                  tokens.background.withValues(alpha: 0.86),
                ],
                stops: const [0.0, 0.25, 0.65, 1.0],
              ),
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                padding.left + 20,
                padding.top + 14,
                padding.right + 20,
                padding.bottom + 16,
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      _HudIconButton(
                        icon: Icons.arrow_back_rounded,
                        onTap: widget.onBack ??
                            () => Navigator.of(context).maybePop(),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: tokens.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (widget.subtitle != null &&
                                widget.subtitle!.isNotEmpty)
                              Text(
                                widget.subtitle!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: tokens.textSecondary,
                                  fontSize: 12.5,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (buffering)
                        const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.2),
                        ),
                    ],
                  ),
                  const Spacer(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _HudIconButton(
                        icon: Icons.replay_10_rounded,
                        size: 48,
                        iconSize: 26,
                        onTap: () => _seekToMs(
                          (positionMs - 10000).clamp(0, durationMs),
                        ),
                      ),
                      const SizedBox(width: 22),
                      _HudIconButton(
                        icon: playing
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        size: 62,
                        iconSize: 34,
                        primary: true,
                        onTap: () => _togglePlayPause(playing),
                      ),
                      const SizedBox(width: 22),
                      _HudIconButton(
                        icon: Icons.forward_10_rounded,
                        size: 48,
                        iconSize: 26,
                        onTap: () => _seekToMs(
                          (positionMs + 10000).clamp(0, durationMs),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  NuvioPlayerSeekbar(
                    positionMs: positionMs,
                    durationMs: durationMs,
                    onSeekMs: _seekToMs,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _HudPill(
                        icon: Icons.audiotrack_rounded,
                        label: 'Audio',
                        onTap: _openAudioPicker,
                      ),
                      const SizedBox(width: 8),
                      _HudPill(
                        icon: Icons.subtitles_rounded,
                        label: 'Subtitles',
                        onTap: _openSubtitlePicker,
                      ),
                      const SizedBox(width: 8),
                      _HudPill(
                        icon: Icons.tune_rounded,
                        label: 'Source',
                        onTap: _openSourcePicker,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HudIconButton extends StatefulWidget {
  const _HudIconButton({
    required this.icon,
    required this.onTap,
    this.size = 42,
    this.iconSize = 22,
    this.primary = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final double iconSize;
  final bool primary;

  @override
  State<_HudIconButton> createState() => _HudIconButtonState();
}

class _HudIconButtonState extends State<_HudIconButton> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final tokens = NuvioTokens.of(context);
    return Focus(
      onFocusChange: (f) {
        if (_focused != f) setState(() => _focused = f);
      },
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            color: widget.primary
                ? tokens.accent
                : tokens.cardSurface.withValues(alpha: 0.78),
            shape: BoxShape.circle,
            border: _focused
                ? tokens.focusBorder(focused: true)
                : Border.all(
                    color: widget.primary ? tokens.accent : tokens.pillBorder,
                  ),
          ),
          child: Icon(
            widget.icon,
            size: widget.iconSize,
            color: widget.primary ? Colors.black : tokens.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _HudPill extends StatefulWidget {
  const _HudPill({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  State<_HudPill> createState() => _HudPillState();
}

class _HudPillState extends State<_HudPill> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final tokens = NuvioTokens.of(context);
    return Focus(
      onFocusChange: (f) {
        if (_focused != f) setState(() => _focused = f);
      },
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: _focused
                ? tokens.elevatedSurface
                : tokens.cardSurface.withValues(alpha: 0.84),
            borderRadius: BorderRadius.circular(999),
            border: _focused
                ? tokens.focusBorder(focused: true)
                : Border.all(color: tokens.pillBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(widget.icon, size: 15, color: tokens.textSecondary),
              const SizedBox(width: 6),
              Text(
                widget.label,
                style: TextStyle(
                  color: tokens.textPrimary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
