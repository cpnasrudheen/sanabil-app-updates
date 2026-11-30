import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Logo-only animated splash (light theme).
/// The logo zooms in, a teal ring draws itself around it, ripples spread
/// out and a shine sweeps across the logo. Then it fades into [nextScreen].
class SanabilSplashScreen extends StatefulWidget {
  final Widget nextScreen;
  const SanabilSplashScreen({super.key, required this.nextScreen});

  @override
  State<SanabilSplashScreen> createState() => _SanabilSplashScreenState();
}

class _SanabilSplashScreenState extends State<SanabilSplashScreen>
    with SingleTickerProviderStateMixin {
  // ---- tweak these ----
  static const int _totalMs = 3300; // whole splash length
  static const Color _teal = Color(0xFF08AEBB);
  // ---------------------

  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: _totalMs),
    )..forward();

    Timer(const Duration(milliseconds: _totalMs), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 650),
          pageBuilder: (_, __, ___) => widget.nextScreen,
          transitionsBuilder: (_, animation, __, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      );
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  double _t(double a, double b, [Curve curve = Curves.linear]) {
    final v = ((_c.value - a) / (b - a)).clamp(0.0, 1.0).toDouble();
    return curve.transform(v);
  }

  Widget _logoImage(double size) {
    return Image.asset(
      'assets/images/logo.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => Image.asset(
        'assets/logo.png',
        width: size,
        height: size,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) =>
            Icon(Icons.auto_stories_rounded, size: size * 0.6, color: _teal),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final logo = math.min(300.0, screen.shortestSide * 0.62);
    final canvas = logo * 2.0;

    return Scaffold(
      backgroundColor: const Color(0xFFF7FDFE),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF7FDFE), Color(0xFFE4F6F8), Color(0xFFF2FCFC)],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedBuilder(
              animation: _c,
              builder: (context, _) => CustomPaint(
                painter: _SplashWavePainter(shift: math.sin(_c.value * 2 * math.pi)),
              ),
            ),
            Center(
              child: AnimatedBuilder(
                animation: _c,
                builder: (context, _) {
                  final reveal = _t(0.0, 0.40, Curves.easeOutBack);
                  final opacity = _t(0.0, 0.25, Curves.easeOut).clamp(0.0, 1.0);
                  final sweep = _t(0.05, 0.60, Curves.easeInOutCubic);
                  final ringFade = 1.0 - 0.55 * _t(0.60, 0.90);
                  final ripple = _t(0.30, 1.0);
                  final shine = _t(0.45, 0.80, Curves.easeInOut);
                  final pulse = 0.5 + 0.5 * math.sin(_c.value * 6 * math.pi);
                  final glow = opacity * (0.16 + 0.08 * pulse);
                  final exitZoom = 1.0 + 0.05 * _t(0.90, 1.0, Curves.easeIn);
                  final scale = (0.55 + 0.45 * reveal) * exitZoom;

                  return SizedBox(
                    width: canvas,
                    height: canvas,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: logo * 1.7,
                          height: logo * 1.7,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                _teal.withValues(alpha: glow),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                        CustomPaint(
                          size: Size(canvas, canvas),
                          painter: _RingPainter(
                            sweep: sweep,
                            ripple: ripple,
                            ringOpacity: (ringFade * opacity).clamp(0.0, 1.0),
                            color: _teal,
                          ),
                        ),
                        Opacity(
                          opacity: opacity,
                          child: Transform.scale(
                            scale: scale,
                            child: ShaderMask(
                              blendMode: BlendMode.srcATop,
                              shaderCallback: (rect) => LinearGradient(
                                begin: Alignment(-3.0 + 4.0 * shine, -1),
                                end: Alignment(-1.0 + 4.0 * shine, 1),
                                colors: [
                                  Colors.transparent,
                                  Colors.white.withValues(alpha: 0.85),
                                  Colors.transparent,
                                ],
                                stops: const [0.0, 0.5, 1.0],
                              ).createShader(rect),
                              child: _logoImage(logo),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double sweep;
  final double ripple;
  final double ringOpacity;
  final Color color;

  const _RingPainter({
    required this.sweep,
    required this.ripple,
    required this.ringOpacity,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final base = size.shortestSide / 2;

    for (var i = 0; i < 3; i++) {
      final p = ((ripple - i * 0.18) / 0.64).clamp(0.0, 1.0).toDouble();
      if (p <= 0 || p >= 1) continue;
      final r = base * (0.58 + 0.42 * Curves.easeOut.transform(p));
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = color.withValues(alpha: (1 - p) * 0.35),
      );
    }

    if (sweep > 0 && ringOpacity > 0) {
      final r = base * 0.58;
      final rect = Rect.fromCircle(center: c, radius: r);
      final angle = 2 * math.pi * sweep;
      final arc = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          startAngle: 0,
          endAngle: 2 * math.pi,
          colors: [
            color.withValues(alpha: 0.0),
            color.withValues(alpha: ringOpacity),
            const Color(0xFF19D9CF).withValues(alpha: ringOpacity),
          ],
          transform: const GradientRotation(-math.pi / 2),
        ).createShader(rect);
      canvas.drawArc(rect, -math.pi / 2, angle, false, arc);

      if (sweep < 1) {
        final a = -math.pi / 2 + angle;
        final head = Offset(c.dx + r * math.cos(a), c.dy + r * math.sin(a));
        canvas.drawCircle(
          head,
          5,
          Paint()
            ..color = color.withValues(alpha: ringOpacity)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
        );
        canvas.drawCircle(
          head,
          2.2,
          Paint()..color = color.withValues(alpha: ringOpacity),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.sweep != sweep || old.ripple != ripple || old.ringOpacity != ringOpacity;
}

/// Soft aqua waves behind the splash.
class _SplashWavePainter extends CustomPainter {
  final double shift;
  const _SplashWavePainter({required this.shift});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height, d = shift * 10;
    final rect = Offset.zero & size;

    Paint fill(List<Color> c) => Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: c,
      ).createShader(rect);

    // top-right swoosh
    final a = Path()
      ..moveTo(w * 0.52, 0)
      ..cubicTo(w * 0.72, h * 0.10 + d, w * 0.90, h * 0.02, w, h * 0.16)
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(a, fill(const [Color(0x4019D9CF), Color(0x2219D9CF)]));
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.60, 0)
        ..cubicTo(w * 0.78, h * 0.08 + d, w * 0.92, h * 0.02, w, h * 0.10),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = Colors.white.withValues(alpha: 0.8),
    );

    // top-left corner
    final b = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.16, 0)
      ..cubicTo(w * 0.09, h * 0.04, w * 0.04, h * 0.07, 0, h * 0.13)
      ..close();
    canvas.drawPath(b, fill(const [Color(0x3319D9CF), Color(0x1119D9CF)]));

    // bottom-left wave
    final c = Path()
      ..moveTo(0, h * 0.80)
      ..cubicTo(w * 0.16, h * 0.72 - d, w * 0.34, h * 0.96, w * 0.56, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(c, fill(const [Color(0x3319D9CF), Color(0x0F19D9CF)]));

    // bottom-right wave
    final e = Path()
      ..moveTo(w * 0.58, h)
      ..cubicTo(w * 0.80, h * 0.88 + d, w * 0.92, h * 0.97, w, h * 0.85)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(e, fill(const [Color(0x2219D9CF), Color(0x3319D9CF)]));
  }

  @override
  bool shouldRepaint(covariant _SplashWavePainter old) => old.shift != shift;
}
