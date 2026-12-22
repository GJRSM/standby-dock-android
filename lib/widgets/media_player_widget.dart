import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/dock_controller.dart';
import 'glass_tap_scale.dart';
import 'liquid_glass_container.dart';

/// Full-bleed Now Playing deck wired directly to Android's MediaSessionManager
/// via StandByMediaListener: live album art cover, track title/artist/album,
/// real synced timeline seeking, and 4 switchable styles (Apple Bar, Waveform,
/// Mirror Wave, Dot Line).
class MediaPlayerWidget extends StatefulWidget {
  const MediaPlayerWidget({
    super.key,
    required this.controller,
  });

  final DockController controller;

  @override
  State<MediaPlayerWidget> createState() => _MediaPlayerWidgetState();
}

class _MediaPlayerWidgetState extends State<MediaPlayerWidget> {
  Timer? _timer;
  bool _dragging = false;
  double _dragProgress = 0;
  int _displayPosMs = 0;
  String _lastSeedKey = '';
  List<double> _waveBars = const [];
  int _eqTick = 0;

  @override
  void initState() {
    super.initState();
    _syncFromMedia();
    _timer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (!mounted) return;
      final media = widget.controller.media;
      if (media.isPlaying && !_dragging) {
        setState(() {
          _eqTick++;
          _displayPosMs = media.currentEstimatedPositionMs();
        });
      }
    });
  }

  @override
  void didUpdateWidget(covariant MediaPlayerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncFromMedia();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _syncFromMedia() {
    final media = widget.controller.media;
    final seedKey = '${media.title}|${media.artist}|${media.durationMs}';
    if (seedKey != _lastSeedKey || _waveBars.isEmpty) {
      _lastSeedKey = seedKey;
      _waveBars = _buildWaveBars(seedKey, 42);
    }
    if (!_dragging) {
      _displayPosMs = media.currentEstimatedPositionMs();
    }
  }

  List<double> _buildWaveBars(String seedText, int count) {
    var seed = 0x5A17;
    for (final code in seedText.codeUnits) {
      seed = ((seed * 31) + code) & 0x7FFFFFFF;
    }
    final rng = math.Random(seed);
    return List.generate(count, (i) {
      final env = 0.42 + 0.58 * math.sin((i / (count - 1)) * math.pi);
      return ((0.24 + rng.nextDouble() * 0.76) * env).clamp(0.18, 1.0);
    });
  }

  String _fmtMs(int ms) {
    if (ms <= 0) return '0:00';
    final totalSec = ms ~/ 1000;
    final m = totalSec ~/ 60;
    final s = totalSec % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  void _scrub(double frac, {required bool commit}) {
    final media = widget.controller.media;
    final clamped = frac.clamp(0.0, 1.0);
    final durationMs = media.durationMs;
    if (durationMs <= 0) return;
    final targetMs = (clamped * durationMs).round();
    setState(() {
      _dragging = !commit;
      _dragProgress = clamped;
      _displayPosMs = targetMs;
    });
    if (commit) {
      HapticFeedback.selectionClick();
      widget.controller.mediaSeekTo(targetMs);
    }
  }

  @override
  Widget build(BuildContext context) {
    _syncFromMedia();
    final controller = widget.controller;
    final theme = controller.theme;
    final media = controller.media;
    final style = controller.timelineStyle;
    final hasAccess = controller.permissions.notificationListenerGranted;

    final durationMs = media.durationMs;
    final progress = _dragging
        ? _dragProgress
        : (durationMs > 0 ? (_displayPosMs / durationMs).clamp(0.0, 1.0) : 0.0);

    return LiquidGlassContainer(
      theme: theme,
      accentGlow: media.isPlaying ? theme.accent : null,
      padding: const EdgeInsets.fromLTRB(20, 15, 20, 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top header rail with source badge + timeline style switcher
          Row(
            children: [
              Icon(Icons.graphic_eq_rounded, size: 15, color: theme.accent),
              const SizedBox(width: 7),
              Text(
                'NOW PLAYING',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.9,
                  color: theme.accent,
                ),
              ),
              if (hasAccess && media.appLabel.isNotEmpty) ...[
                const SizedBox(width: 7),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: theme.accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    media.appLabel,
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: theme.accent,
                    ),
                  ),
                ),
              ],
              const Spacer(),
              if (hasAccess)
                GlassTapScale(
                  onTap: () {
                    controller.hapticTap();
                    controller.mediaRefresh();
                  },
                  child: Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Icon(
                      Icons.sync_rounded,
                      size: 15,
                      color: theme.secondaryText,
                    ),
                  ),
                ),
              GlassTapScale(
                onTap: () {
                  controller.hapticTap();
                  controller.cycleTimelineStyle();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3.5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: theme.surfaceBorder.withValues(alpha: 0.55),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        style == TimelineStyle.appleBar
                            ? Icons.horizontal_rule_rounded
                            : style == TimelineStyle.waveform
                                ? Icons.graphic_eq_rounded
                                : style == TimelineStyle.mirrorWave
                                    ? Icons.equalizer_rounded
                                    : Icons.more_horiz_rounded,
                        size: 13,
                        color: theme.accent,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        style.label,
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                          color: theme.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          // Center hero area
          Expanded(
            child: !hasAccess
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.album_rounded,
                        size: 40,
                        color: theme.accent.withValues(alpha: 0.72),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Connect Live Media Access',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'serif',
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: theme.primaryText,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Enable StandBy Media Controller in Notification Access for live album art, song title, synced timeline & seek.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: theme.secondaryText,
                        ),
                      ),
                      const SizedBox(height: 12),
                      GlassTapScale(
                        onTap: () => controller
                            .requestPermission('notification_listener'),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: theme.accent,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Text(
                            'Grant Media Access',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: theme.background,
                            ),
                          ),
                        ),
                      ),
                    ],
                  )
                : Row(
                    children: [
                      // Crisp live Album Art Cover
                      AnimatedScale(
                        scale: media.isPlaying ? 1.0 : 0.94,
                        duration: const Duration(milliseconds: 360),
                        curve: Curves.easeOutBack,
                        child: Container(
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            color: Colors.white.withValues(alpha: 0.06),
                            border: Border.all(
                              color: theme.surfaceBorder.withValues(alpha: 0.55),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.42),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(17),
                            child: media.artworkBytes != null
                                ? Image.memory(
                                    media.artworkBytes!,
                                    fit: BoxFit.cover,
                                    gaplessPlayback: true,
                                  )
                                : Icon(
                                    media.isPlaying
                                        ? Icons.music_note_rounded
                                        : Icons.album_rounded,
                                    size: 44,
                                    color: theme.accent.withValues(alpha: 0.65),
                                  ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              media.hasSession && media.title.isNotEmpty
                                  ? media.title
                                  : 'No active track',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'serif',
                                fontSize: 19,
                                height: 1.18,
                                fontWeight: FontWeight.w600,
                                color: theme.primaryText,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              media.hasSession && media.artist.isNotEmpty
                                  ? media.artist
                                  : 'Play music in Spotify or YouTube Music',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                color: theme.accentSecondary,
                              ),
                            ),
                            if (media.album.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                media.album,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: theme.secondaryText.withValues(alpha: 0.78),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
          // Full-width real synced timeline & transport controls
          if (hasAccess) ...[
            LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) =>
                      _scrub(d.localPosition.dx / width, commit: true),
                  onHorizontalDragStart: (d) =>
                      _scrub(d.localPosition.dx / width, commit: false),
                  onHorizontalDragUpdate: (d) =>
                      _scrub(d.localPosition.dx / width, commit: false),
                  onHorizontalDragEnd: (_) => _scrub(_dragProgress, commit: true),
                  child: SizedBox(
                    height: 38,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: _TimelinePainter(
                        style: style,
                        bars: _waveBars,
                        progress: progress,
                        playedColor: theme.accent,
                        unplayedColor:
                            theme.secondaryText.withValues(alpha: 0.24),
                        playheadColor: theme.primaryText,
                        pulsePhase: _eqTick * 0.65,
                        active: media.isPlaying || _dragging,
                        dragging: _dragging,
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 1),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _fmtMs(_displayPosMs),
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: _dragging ? theme.accent : theme.secondaryText,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  durationMs > 0
                      ? (_dragging ? 'SEEKING' : style.label.toUpperCase())
                      : 'LIVE',
                  style: TextStyle(
                    fontSize: 8.5,
                    letterSpacing: 1.5,
                    color: theme.secondaryText.withValues(alpha: 0.58),
                  ),
                ),
                Text(
                  durationMs > 0 ? _fmtMs(durationMs) : '--:--',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: theme.secondaryText,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                GlassTapScale(
                  onTap: () {
                    controller.hapticTap();
                    controller.mediaRewind();
                  },
                  child: Icon(
                    Icons.replay_10_rounded,
                    size: 24,
                    color: theme.secondaryText,
                  ),
                ),
                GlassTapScale(
                  onTap: () {
                    controller.hapticTap();
                    controller.mediaPrevious();
                  },
                  child: Icon(
                    Icons.skip_previous_rounded,
                    size: 32,
                    color: theme.primaryText,
                  ),
                ),
                GlassTapScale(
                  onTap: () {
                    controller.hapticTap();
                    controller.mediaPlayPause();
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: theme.accent,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: theme.accent.withValues(alpha: 0.28),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Icon(
                      media.isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      size: 32,
                      color: theme.background,
                    ),
                  ),
                ),
                GlassTapScale(
                  onTap: () {
                    controller.hapticTap();
                    controller.mediaNext();
                  },
                  child: Icon(
                    Icons.skip_next_rounded,
                    size: 32,
                    color: theme.primaryText,
                  ),
                ),
                GlassTapScale(
                  onTap: () {
                    controller.hapticTap();
                    controller.mediaFastForward();
                  },
                  child: Icon(
                    Icons.forward_10_rounded,
                    size: 24,
                    color: theme.secondaryText,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _TimelinePainter extends CustomPainter {
  _TimelinePainter({
    required this.style,
    required this.bars,
    required this.progress,
    required this.playedColor,
    required this.unplayedColor,
    required this.playheadColor,
    required this.pulsePhase,
    required this.active,
    required this.dragging,
  });

  final TimelineStyle style;
  final List<double> bars;
  final double progress;
  final Color playedColor;
  final Color unplayedColor;
  final Color playheadColor;
  final double pulsePhase;
  final bool active;
  final bool dragging;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0) return;
    switch (style) {
      case TimelineStyle.appleBar:
        _paintAppleBar(canvas, size);
      case TimelineStyle.waveform:
        _paintWaveform(canvas, size, symmetric: false);
      case TimelineStyle.mirrorWave:
        _paintWaveform(canvas, size, symmetric: true);
      case TimelineStyle.dotLine:
        _paintDotLine(canvas, size);
    }
  }

  void _paintAppleBar(Canvas canvas, Size size) {
    final midY = size.height / 2;
    final barHeight = dragging ? 10.5 : 6.0;
    final radius = Radius.circular(barHeight / 2);
    final fillW = (progress * size.width).clamp(barHeight, size.width);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, midY - barHeight / 2, size.width, barHeight),
        radius,
      ),
      Paint()..color = unplayedColor,
    );

    if (active) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, midY - barHeight / 2, fillW, barHeight),
          radius,
        ),
        Paint()
          ..color = playedColor.withValues(alpha: dragging ? 0.35 : 0.22)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      );
    }

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, midY - barHeight / 2, fillW, barHeight),
        radius,
      ),
      Paint()..color = dragging ? playheadColor : playedColor,
    );
  }

  void _paintWaveform(Canvas canvas, Size size, {required bool symmetric}) {
    if (bars.isEmpty) return;
    final count = bars.length;
    final slot = size.width / count;
    final barW = (slot * 0.56).clamp(2.2, 5.4);
    final midY = size.height / 2;
    final headX = (progress * size.width).clamp(0.0, size.width);

    for (int i = 0; i < count; i++) {
      final frac = i / math.max(1, count - 1);
      final played = frac <= progress;
      final ripple = active && played
          ? 0.90 + 0.14 * math.sin(pulsePhase + i * 0.65)
          : 1.0;
      final maxH = symmetric ? size.height * 0.92 : size.height * 0.80;
      final h = (bars[i] * maxH * ripple).clamp(4.0, size.height);
      final x = i * slot + (slot - barW) / 2;
      final top = symmetric ? midY - h / 2 : size.height - h - 3;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, top, barW, h),
          const Radius.circular(3),
        ),
        Paint()..color = played ? playedColor : unplayedColor,
      );
    }

    canvas.drawLine(
      Offset(headX, 2),
      Offset(headX, size.height - 2),
      Paint()
        ..color = playheadColor
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(Offset(headX, 3.5), 3.0, Paint()..color = playheadColor);
  }

  void _paintDotLine(Canvas canvas, Size size) {
    final midY = size.height / 2;
    const dotCount = 26;
    final step = size.width / (dotCount - 1);
    final headX = (progress * size.width).clamp(0.0, size.width);

    for (int i = 0; i < dotCount; i++) {
      final x = i * step;
      final frac = i / (dotCount - 1);
      final played = frac <= progress;
      final nearHead = (frac - progress).abs() < 0.08;
      final r = nearHead
          ? (dragging ? 4.4 : 3.6)
          : played
              ? 2.7
              : 2.0;
      canvas.drawCircle(
        Offset(x, midY),
        r,
        Paint()..color = played ? playedColor : unplayedColor,
      );
    }

    canvas.drawCircle(
      Offset(headX, midY),
      dragging ? 7.2 : 5.4,
      Paint()..color = playheadColor,
    );
  }

  @override
  bool shouldRepaint(covariant _TimelinePainter oldDelegate) {
    return oldDelegate.style != style ||
        oldDelegate.progress != progress ||
        oldDelegate.pulsePhase != pulsePhase ||
        oldDelegate.dragging != dragging ||
        oldDelegate.playedColor != playedColor ||
        oldDelegate.bars != bars;
  }
}
