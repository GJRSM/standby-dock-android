import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/dock_controller.dart';
import 'glass_tap_scale.dart';
import 'liquid_glass_container.dart';

/// Spacious full-bleed Now Playing deck with zero-permission AudioManager
/// media keys and 4 switchable timeline styles: Apple Bar, Waveform,
/// Mirror Wave, and Dot Line.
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
  double _progress = 0.28;
  bool _dragging = false;
  int _elapsedSec = 68;
  final int _totalSec = 240;
  int _eqTick = 0;

  late final List<double> _waveBars = List.generate(42, (i) {
    final env = 0.42 + 0.58 * math.sin((i / 41) * math.pi);
    final rng = math.Random(42 + i * 17);
    return ((0.25 + rng.nextDouble() * 0.75) * env).clamp(0.18, 1.0);
  });

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (!mounted) return;
      if (widget.controller.mediaPlaying && !_dragging) {
        setState(() {
          _eqTick++;
          if (_eqTick.isEven) {
            _elapsedSec = (_elapsedSec + 1) % _totalSec;
            _progress = (_elapsedSec / _totalSec).clamp(0.0, 1.0);
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _fmt(int sec) {
    final m = sec ~/ 60;
    final s = sec % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  void _scrub(double frac, {required bool commit}) {
    final clamped = frac.clamp(0.0, 1.0);
    final oldProg = _progress;
    setState(() {
      _dragging = !commit;
      _progress = clamped;
      _elapsedSec = (clamped * _totalSec).round();
    });
    if (commit) {
      HapticFeedback.selectionClick();
      if (clamped > oldProg + 0.04) {
        widget.controller.mediaFastForward();
      } else if (clamped < oldProg - 0.04) {
        widget.controller.mediaRewind();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final theme = controller.theme;
    final playing = controller.mediaPlaying;
    final style = controller.timelineStyle;

    return LiquidGlassContainer(
      theme: theme,
      accentGlow: playing ? theme.accent : null,
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top header rail with one-tap timeline style switcher
          Row(
            children: [
              Icon(Icons.graphic_eq_rounded, size: 15, color: theme.accent),
              const SizedBox(width: 7),
              Text(
                'NOW PLAYING',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2.0,
                  color: theme.accent,
                ),
              ),
              const Spacer(),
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
          // Centered hero display occupying the slideshow card
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedScale(
                  scale: playing ? 1.04 : 0.96,
                  duration: const Duration(milliseconds: 380),
                  curve: Curves.easeOutBack,
                  child: Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: theme.accent.withValues(alpha: playing ? 0.16 : 0.08),
                      border: Border.all(
                        color: theme.accent.withValues(alpha: playing ? 0.55 : 0.25),
                      ),
                    ),
                    child: Icon(
                      playing ? Icons.music_note_rounded : Icons.album_rounded,
                      size: 28,
                      color: theme.accent,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  playing ? 'Playing on Device' : 'Media Deck Ready',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'serif',
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                    color: theme.primaryText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Spotify • YouTube Music • System Audio',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: theme.secondaryText,
                  ),
                ),
              ],
            ),
          ),
          // Full-width interactive timeline (4 styles)
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) => _scrub(d.localPosition.dx / width, commit: true),
                onHorizontalDragStart: (d) => _scrub(d.localPosition.dx / width, commit: false),
                onHorizontalDragUpdate: (d) => _scrub(d.localPosition.dx / width, commit: false),
                onHorizontalDragEnd: (_) => _scrub(_progress, commit: true),
                child: SizedBox(
                  height: 44,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _TimelinePainter(
                      style: style,
                      bars: _waveBars,
                      progress: _progress,
                      playedColor: theme.accent,
                      unplayedColor: theme.secondaryText.withValues(alpha: 0.24),
                      playheadColor: theme.primaryText,
                      pulsePhase: _eqTick * 0.65,
                      active: playing || _dragging,
                      dragging: _dragging,
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 2),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _fmt(_elapsedSec),
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: _dragging ? theme.accent : theme.secondaryText,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              Text(
                _dragging ? 'SEEKING' : style.label.toUpperCase(),
                style: TextStyle(
                  fontSize: 8.5,
                  letterSpacing: 1.5,
                  color: theme.secondaryText.withValues(alpha: 0.58),
                ),
              ),
              Text(
                _fmt(_totalSec),
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: theme.secondaryText,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Full-width centered spacious transport bar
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
                  width: 58,
                  height: 58,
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
                    playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    size: 34,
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

  /// Sleek Apple Music-inspired plain pill bar that expands subtly on scrub
  void _paintAppleBar(Canvas canvas, Size size) {
    final midY = size.height / 2;
    final barHeight = dragging ? 11.0 : 6.0;
    final radius = Radius.circular(barHeight / 2);
    final fillW = (progress * size.width).clamp(barHeight, size.width);

    // Base translucent capsule track
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, midY - barHeight / 2, size.width, barHeight),
        radius,
      ),
      Paint()..color = unplayedColor,
    );

    // Soft ambient glow behind active fill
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

    // Active filled capsule
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, midY - barHeight / 2, fillW, barHeight),
        radius,
      ),
      Paint()..color = dragging ? playheadColor : playedColor,
    );
  }

  /// Classic audio waveform or symmetrical mirror studio wave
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
      final top = symmetric ? midY - h / 2 : size.height - h - 4;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, top, barW, h),
          const Radius.circular(3),
        ),
        Paint()..color = played ? playedColor : unplayedColor,
      );
    }

    canvas.drawLine(
      Offset(headX, 3),
      Offset(headX, size.height - 3),
      Paint()
        ..color = playheadColor
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(Offset(headX, 4), 3.0, Paint()..color = playheadColor);
  }

  /// Minimal editorial dot-pulse timeline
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
          ? (dragging ? 4.6 : 3.8)
          : played
              ? 2.8
              : 2.0;
      canvas.drawCircle(
        Offset(x, midY),
        r,
        Paint()..color = played ? playedColor : unplayedColor,
      );
    }

    canvas.drawCircle(
      Offset(headX, midY),
      dragging ? 7.5 : 5.6,
      Paint()..color = playheadColor,
    );
  }

  @override
  bool shouldRepaint(covariant _TimelinePainter oldDelegate) {
    return oldDelegate.style != style ||
        oldDelegate.progress != progress ||
        oldDelegate.pulsePhase != pulsePhase ||
        oldDelegate.dragging != dragging ||
        oldDelegate.playedColor != playedColor;
  }
}
