import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Animated texture background for individual screens.
///
/// In the admin layout, prefer using one shared background around the
/// Sidebar and the selected screen. Avoid wrapping every screen with another
/// instance, otherwise the animation restarts on every page change.
class AnimatedTextureBackground extends StatefulWidget {
  final Widget child;
  final bool isDark;

  const AnimatedTextureBackground({
    super.key,
    required this.child,
    this.isDark = false,
  });

  @override
  State<AnimatedTextureBackground> createState() =>
      _AnimatedTextureBackgroundState();
}

class _AnimatedTextureBackgroundState extends State<AnimatedTextureBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isCompact = MediaQuery.sizeOf(context).width < 600;
    final Color baseBg =
        widget.isDark ? const Color(0xFF020B18) : const Color(0xFFF7FBFE);

    // Smaller glow elements on phones reduce unnecessary off-screen painting.
    final double glowOneSize = isCompact ? 280 : 450;
    final double glowTwoSize = isCompact ? 310 : 500;
    final double movement = isCompact ? 45 : 120;

    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: baseBg),
        AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final double t = _controller.value * 2 * math.pi;
            final double dx1 = math.sin(t) * movement;
            final double dy1 = math.cos(t) * movement * 0.75;
            final double dx2 = -math.cos(t * 0.8) * movement * 1.15;
            final double dy2 = -math.sin(t * 0.8) * movement * 0.8;

            return Stack(
              fit: StackFit.expand,
              children: [
                Positioned(
                  top: (isCompact ? 35 : 80) + dy1,
                  left: (isCompact ? -80 : 100) + dx1,
                  child: _buildGlow(
                    size: glowOneSize,
                    colors: widget.isDark
                        ? [
                            const Color(0xFF16E6F4).withOpacity(0.08),
                            Colors.transparent,
                          ]
                        : [
                            const Color(0xFF22C6D5).withOpacity(0.20),
                            Colors.transparent,
                          ],
                  ),
                ),
                Positioned(
                  bottom: (isCompact ? 25 : 60) + dy2,
                  right: (isCompact ? -100 : 80) + dx2,
                  child: _buildGlow(
                    size: glowTwoSize,
                    colors: widget.isDark
                        ? [
                            const Color(0xFF7C3AED).withOpacity(0.06),
                            Colors.transparent,
                          ]
                        : [
                            const Color(0xFF16BFD0).withOpacity(0.22),
                            Colors.transparent,
                          ],
                  ),
                ),
              ],
            );
          },
        ),
        AnimatedBuilder(
          animation: _controller,
          builder: (context, child) => CustomPaint(
            painter: _FlowingWavePainter(progress: _controller.value),
            child: const SizedBox.expand(),
          ),
        ),
        AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return CustomPaint(
              painter: _GeometricTexturePainter(
                progress: _controller.value,
                isDark: widget.isDark,
                compact: isCompact,
              ),
            );
          },
        ),
        // Keep application content above the animated texture.
        widget.child,
      ],
    );
  }

  Widget _buildGlow({
    required double size,
    required List<Color> colors,
  }) {
    return IgnorePointer(
      child: SizedBox(
        width: size,
        height: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(colors: colors),
          ),
        ),
      ),
    );
  }
}

/// Soft flowing aqua waves inspired by the supplied dashboard reference.
class _FlowingWavePainter extends CustomPainter {
  final double progress;
  const _FlowingWavePainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final phase = progress * math.pi * 2;

    void drawWave({
      required double baseY,
      required double amplitude,
      required Color color,
      required double speed,
    }) {
      final path = Path()..moveTo(0, baseY);
      for (double x = 0; x <= size.width; x += 8) {
        final y = baseY +
            math.sin((x / size.width * math.pi * 2) + phase * speed) *
                amplitude +
            math.sin((x / size.width * math.pi * 4) - phase * speed) *
                (amplitude * 0.22);
        path.lineTo(x, y);
      }
      path
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(path, Paint()..color = color);
    }

    drawWave(
      baseY: size.height * 0.79,
      amplitude: size.height * 0.055,
      color: const Color(0xFFBDEFF4).withOpacity(0.30),
      speed: 0.55,
    );
    drawWave(
      baseY: size.height * 0.88,
      amplitude: size.height * 0.045,
      color: const Color(0xFF72DCE7).withOpacity(0.22),
      speed: 0.8,
    );

    // A light aqua sweep across the upper edge.
    final top = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * 0.42, 0)
      ..cubicTo(size.width * 0.30, size.height * 0.10, size.width * 0.18,
          size.height * 0.02, 0, size.height * 0.17)
      ..close();
    canvas.drawPath(
      top,
      Paint()..color = const Color(0xFF7DE1EA).withOpacity(0.16),
    );
  }

  @override
  bool shouldRepaint(covariant _FlowingWavePainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _GeometricTexturePainter extends CustomPainter {
  final double progress;
  final bool isDark;
  final bool compact;

  const _GeometricTexturePainter({
    required this.progress,
    required this.isDark,
    required this.compact,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Paint linePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = compact ? 0.65 : 0.85
      ..color = isDark
          ? const Color(0xFF16E6F4).withOpacity(0.045)
          : const Color(0xFF16AFC0).withOpacity(0.075);

    final double step = compact ? 76.0 : 64.0;
    final double shift = progress * step;

    // Animated diagonal lattice grid.
    for (double x = -size.height; x < size.width + size.height; x += step) {
      canvas.drawLine(
        Offset(x + shift, 0),
        Offset(x + shift + size.height, size.height),
        linePaint,
      );
      canvas.drawLine(
        Offset(x - shift, size.height),
        Offset(x - shift + size.height, 0),
        linePaint,
      );
    }

    // Subtle pulsing texture dots; fewer dots are painted on narrow screens.
    final Paint dotPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = isDark
          ? const Color(0xFF16E6F4).withOpacity(0.08)
          : const Color(0xFF16AFC0).withOpacity(0.10);

    final double dotStep = step * 2;
    for (double x = 0; x < size.width; x += dotStep) {
      for (double y = 0; y < size.height; y += dotStep) {
        final double pulse =
            (math.sin(progress * 2 * math.pi + (x + y)) + 1) / 2;
        canvas.drawCircle(
          Offset(x, y),
          1.2 + (pulse * 0.8),
          dotPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GeometricTexturePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.isDark != isDark ||
        oldDelegate.compact != compact;
  }
}
