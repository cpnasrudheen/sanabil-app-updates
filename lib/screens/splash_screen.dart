import 'package:flutter/material.dart';

import '../main.dart';
import '../widgets/premium_ui.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _controller; // entrance
  late final AnimationController _shimmer; // moving shine on logo
  late final AnimationController _type; // title typing
  late final AnimationController _progress; // thin loader
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _opacityAnimation;

  static const Color darkBg = Color(0xFFF5FAFC);
  static const Color cyan = Color(0xFF08AEBB);
  static const Color white = Color(0xFF10233F);
  static const String _title = 'MARKAZ SANABILUL ULOOM';

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _shimmer = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    )..repeat();
    _type = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1700),
    );
    _progress = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3100),
    );

    _scaleAnimation = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );
    _opacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    _controller.forward();
    _progress.forward();
    Future.delayed(const Duration(milliseconds: 700), () {
      if (mounted) _type.forward();
    });

    Future.delayed(const Duration(milliseconds: 3400), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 800),
          pageBuilder: (context, animation, secondaryAnimation) =>
              const AdminMainLayout(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _shimmer.dispose();
    _type.dispose();
    _progress.dispose();
    super.dispose();
  }

  Widget _logo(double size) {
    return AnimatedBuilder(
      animation: _shimmer,
      builder: (context, child) {
        final t = _shimmer.value;
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: cyan.withValues(alpha: 0.45),
                blurRadius: 36,
                spreadRadius: 4,
              ),
            ],
          ),
          child: ClipOval(
            child: ShaderMask(
              blendMode: BlendMode.srcATop,
              shaderCallback: (rect) => LinearGradient(
                begin: Alignment(-1.8 + (3.6 * t), -1),
                end: Alignment(-0.6 + (3.6 * t), 1),
                colors: [
                  Colors.transparent,
                  Colors.white.withValues(alpha: 0.7),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.5, 1.0],
              ).createShader(rect),
              child: Image.asset(
                'assets/images/logo.png',
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => const Icon(
                  Icons.auto_stories_rounded,
                  size: 80,
                  color: cyan,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: darkBg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const PremiumAnimatedBackground(),
          IgnorePointer(
            child: Center(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final shortestSide = MediaQuery.sizeOf(context).shortestSide;
                  final glowSize = (shortestSide * 0.9).clamp(220.0, 420.0);
                  return Container(
                    width: glowSize,
                    height: glowSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          cyan.withValues(alpha: 0.10),
                          Colors.transparent
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final height = constraints.maxHeight;
                final isSmallWidth = width < 420;
                final isShort = height < 560;
                final logoSize =
                    isSmallWidth ? 112.0 : (width < 700 ? 136.0 : 160.0);
                final titleSize =
                    isSmallWidth ? 18.0 : (width < 700 ? 22.0 : 28.0);
                final subtitleSize = isSmallWidth ? 11.0 : 14.0;
                final barWidth = (width - 64).clamp(120.0, 240.0).toDouble();

                return Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: isSmallWidth ? 18 : 28,
                      vertical: isShort ? 12 : 24,
                    ),
                    child: AnimatedBuilder(
                      animation: _controller,
                      builder: (context, child) => Opacity(
                        opacity: _opacityAnimation.value,
                        child: Transform.scale(
                          scale: _scaleAnimation.value,
                          child: child,
                        ),
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 620),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _logo(logoSize),
                            SizedBox(height: isSmallWidth ? 24 : 34),

                            // Title typed letter by letter
                            AnimatedBuilder(
                              animation: _type,
                              builder: (context, child) {
                                final n = (_type.value * _title.length)
                                    .floor()
                                    .clamp(0, _title.length);
                                final style = TextStyle(
                                  color: cyan,
                                  fontSize: titleSize,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: isSmallWidth ? 0.8 : 1.8,
                                );
                                return RichText(
                                  textAlign: TextAlign.center,
                                  text: TextSpan(
                                    style: style,
                                    children: [
                                      TextSpan(text: _title.substring(0, n)),
                                      TextSpan(
                                        text: _title.substring(n),
                                        style: style.copyWith(
                                            color: Colors.transparent),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 10),

                            // Subtitle fades in after typing
                            AnimatedBuilder(
                              animation: _type,
                              builder: (context, child) {
                                final o = ((_type.value - 0.8) / 0.2)
                                    .clamp(0.0, 1.0)
                                    .toDouble();
                                return Opacity(
                                  opacity: o,
                                  child: Text(
                                    'B O O K   B I L L I N G   S O F T W A R E',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: white,
                                      fontSize: subtitleSize,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: isSmallWidth ? 1.0 : 2.2,
                                    ),
                                  ),
                                );
                              },
                            ),
                            SizedBox(height: isSmallWidth ? 28 : 44),

                            // Thin progress line
                            AnimatedBuilder(
                              animation: _progress,
                              builder: (context, child) {
                                return Container(
                                  width: barWidth,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  alignment: Alignment.centerLeft,
                                  child: FractionallySizedBox(
                                    widthFactor: _progress.value
                                        .clamp(0.0, 1.0)
                                        .toDouble(),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: cyan,
                                        borderRadius: BorderRadius.circular(10),
                                        boxShadow: [
                                          BoxShadow(
                                            color: cyan.withValues(alpha: 0.6),
                                            blurRadius: 8,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
