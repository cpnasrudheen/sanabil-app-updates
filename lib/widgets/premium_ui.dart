import 'dart:math' as math;
import 'package:flutter/material.dart';

/// ============================================================
/// MARKAZ SANABILUL ULOOM - PREMIUM UI SYSTEM
/// ============================================================

const Color kNavy = Color(0xFF10233F);
const Color kNavy2 = Color(0xFFF4FAFC);
const Color kTeal = Color(0xFF08AEB7);
const Color kCyan = Color(0xFF08B9C5);
const Color kGreen = Color(0xFF20C997);
const Color kGold = Color(0xFFE6C56A);
const Color kCard = Color(0xFFFFFFFF);
const Color kBorder = Color(0x3320AEB7);

/// ============================================================
/// ANIMATED BACKGROUND
/// ============================================================

class PremiumAnimatedBackground extends StatefulWidget {
  final Widget? child;

  const PremiumAnimatedBackground({
    super.key,
    this.child,
  });

  @override
  State<PremiumAnimatedBackground> createState() =>
      _PremiumAnimatedBackgroundState();
}

class _PremiumAnimatedBackgroundState extends State<PremiumAnimatedBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller;

  @override
  void initState() {
    super.initState();

    controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        /// BASE GRADIENT
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFF8FCFE),
                Color(0xFFEAF8FB),
                Color(0xFFF7FBFE),
                Color(0xFFFFFFFF),
              ],
            ),
          ),
        ),

        /// MOVING GLOW
        AnimatedBuilder(
          animation: controller,
          builder: (context, child) {
            final value = controller.value * math.pi * 2;

            return Stack(
              children: [
                Positioned(
                  left: 80 + math.sin(value) * 100,
                  top: 50 + math.cos(value) * 70,
                  child: _glow(
                    size: 420,
                    color: kCyan,
                  ),
                ),
                Positioned(
                  right: 50 + math.cos(value) * 100,
                  bottom: 30 + math.sin(value) * 80,
                  child: _glow(
                    size: 450,
                    color: kTeal,
                  ),
                ),
              ],
            );
          },
        ),

        /// ANIMATED LOGO WATERMARK
        AnimatedBuilder(
          animation: controller,
          builder: (context, child) {
            final pulse =
                0.96 + math.sin(controller.value * math.pi * 2) * 0.035;

            final moveY = math.sin(controller.value * math.pi * 4) * 10;

            return Center(
              child: Transform.translate(
                offset: Offset(0, moveY),
                child: Transform.scale(
                  scale: pulse,
                  child: Opacity(
                    opacity: 0.055,
                    child: Image.asset(
                      'assets/images/logo.png',
                      width: 430,
                      height: 430,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) {
                        return const Icon(
                          Icons.auto_stories_rounded,
                          size: 300,
                          color: kCyan,
                        );
                      },
                    ),
                  ),
                ),
              ),
            );
          },
        ),

        /// GEOMETRIC PATTERN
        AnimatedBuilder(
          animation: controller,
          builder: (context, child) {
            return CustomPaint(
              painter: _IslamicPatternPainter(
                progress: controller.value,
              ),
            );
          },
        ),

        /// PAGE CONTENT
        if (widget.child != null) widget.child!,
      ],
    );
  }

  Widget _glow({
    required double size,
    required Color color,
  }) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: 0.12),
              color.withValues(alpha: 0.025),
              Colors.transparent,
            ],
          ),
        ),
      ),
    );
  }
}

/// ============================================================
/// ISLAMIC GEOMETRIC BACKGROUND PAINTER
/// ============================================================

class _IslamicPatternPainter extends CustomPainter {
  final double progress;

  _IslamicPatternPainter({
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = kCyan.withValues(alpha: 0.045);

    const spacing = 90.0;

    final shift = (progress * spacing) % spacing;

    for (double x = -spacing; x < size.width + spacing; x += spacing) {
      for (double y = -spacing; y < size.height + spacing; y += spacing) {
        final cx = x + shift;
        final cy = y + shift / 2;

        final path = Path();

        for (int i = 0; i < 8; i++) {
          final angle = (math.pi * 2 / 8) * i;

          final px = cx + math.cos(angle) * 30;

          final py = cy + math.sin(angle) * 30;

          if (i == 0) {
            path.moveTo(px, py);
          } else {
            path.lineTo(px, py);
          }
        }

        path.close();

        canvas.drawPath(path, paint);

        canvas.drawCircle(
          Offset(cx, cy),
          1.5,
          Paint()..color = kTeal.withValues(alpha: 0.12),
        );
      }
    }
  }

  @override
  bool shouldRepaint(
    covariant _IslamicPatternPainter oldDelegate,
  ) {
    return oldDelegate.progress != progress;
  }
}

/// ============================================================
/// ANIMATED LOGO
/// ============================================================

class PremiumAnimatedLogo extends StatefulWidget {
  final double size;
  final bool glow;

  const PremiumAnimatedLogo({
    super.key,
    this.size = 70,
    this.glow = true,
  });

  @override
  State<PremiumAnimatedLogo> createState() => _PremiumAnimatedLogoState();
}

class _PremiumAnimatedLogoState extends State<PremiumAnimatedLogo>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller;

  @override
  void initState() {
    super.initState();

    controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        final scale = 1 + controller.value * 0.035;

        return Transform.scale(
          scale: scale,
          child: Container(
            width: widget.size,
            height: widget.size,
            padding: EdgeInsets.all(widget.size * 0.08),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: kTeal.withValues(alpha: 0.10),
              border: Border.all(
                color: kCyan.withValues(
                  alpha: 0.35 + controller.value * 0.25,
                ),
                width: 1.3,
              ),
              boxShadow: widget.glow
                  ? [
                      BoxShadow(
                        color: kCyan.withValues(
                          alpha: 0.15 + controller.value * 0.12,
                        ),
                        blurRadius: 20 + controller.value * 12,
                        spreadRadius: 2,
                      ),
                    ]
                  : null,
            ),
            child: Image.asset(
              'assets/images/logo.png',
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) {
                return const Icon(
                  Icons.auto_stories_rounded,
                  color: kCyan,
                );
              },
            ),
          ),
        );
      },
    );
  }
}

/// ============================================================
/// PREMIUM GLASS CARD
/// ============================================================

class PremiumGlassCard extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  const PremiumGlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
  });

  @override
  State<PremiumGlassCard> createState() => _PremiumGlassCardState();
}

class _PremiumGlassCardState extends State<PremiumGlassCard> {
  bool hovering = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) {
        setState(() {
          hovering = true;
        });
      },
      onExit: (_) {
        setState(() {
          hovering = false;
        });
      },
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        transform: Matrix4.identity()..translate(0.0, hovering ? -3.0 : 0.0),
        decoration: BoxDecoration(
          color: hovering ? const Color(0xFFEAFBFC) : kCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: hovering ? kCyan.withValues(alpha: 0.75) : kBorder,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(
                alpha: hovering ? 0.14 : 0.08,
              ),
              blurRadius: hovering ? 20 : 12,
              offset: Offset(0, hovering ? 6 : 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: widget.padding,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

/// ============================================================
/// ANIMATED PAGE ENTRY
/// ============================================================

class PremiumPageEntry extends StatefulWidget {
  final Widget child;

  const PremiumPageEntry({
    super.key,
    required this.child,
  });

  @override
  State<PremiumPageEntry> createState() => _PremiumPageEntryState();
}

class _PremiumPageEntryState extends State<PremiumPageEntry>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller;

  late final Animation<double> opacity;
  late final Animation<Offset> slide;

  @override
  void initState() {
    super.initState();

    controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );

    opacity = CurvedAnimation(
      parent: controller,
      curve: Curves.easeOut,
    );

    slide = Tween<Offset>(
      begin: const Offset(0.025, 0),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: controller,
        curve: Curves.easeOutCubic,
      ),
    );

    controller.forward();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: opacity,
      child: SlideTransition(
        position: slide,
        child: widget.child,
      ),
    );
  }
}

/// ============================================================
/// PREMIUM PAGE HEADER
/// ============================================================

class PremiumPageHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Widget? trailing;

  const PremiumPageHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final bool compact = MediaQuery.sizeOf(context).width < 600;
    return Row(
      children: [
        Container(
          width: compact ? 44 : 54,
          height: compact ? 44 : 54,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
              colors: [
                kTeal,
                kCyan,
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: kCyan.withValues(alpha: 0.18),
                blurRadius: 18,
              ),
            ],
          ),
          child: Icon(
            icon,
            color: kNavy,
            size: 27,
          ),
        ),
        SizedBox(width: compact ? 10 : 15),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: kNavy,
                  fontSize: compact ? 19 : 25,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: TextStyle(
                  color: const Color(0xFF607589),
                  fontSize: compact ? 11 : 13,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null) ...[
          SizedBox(width: compact ? 6 : 12),
          Flexible(child: trailing!),
        ],
      ],
    );
  }
}

/// ============================================================
/// ANIMATED STAT CARD
/// ============================================================

class PremiumStatCard extends StatefulWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color accent;

  const PremiumStatCard({
    super.key,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.accent,
  });

  @override
  State<PremiumStatCard> createState() => _PremiumStatCardState();
}

class _PremiumStatCardState extends State<PremiumStatCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller;

  @override
  void initState() {
    super.initState();

    controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    )..forward();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool compact = MediaQuery.sizeOf(context).width < 600;
    return FadeTransition(
      opacity: CurvedAnimation(
        parent: controller,
        curve: Curves.easeOut,
      ),
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.12),
          end: Offset.zero,
        ).animate(
          CurvedAnimation(
            parent: controller,
            curve: Curves.easeOutBack,
          ),
        ),
        child: PremiumGlassCard(
          padding: EdgeInsets.all(compact ? 12 : 18),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: compact ? 82 : 96),
            child: Row(
              children: [
              Container(
                width: compact ? 40 : 52,
                height: compact ? 40 : 52,
                decoration: BoxDecoration(
                  color: widget.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: widget.accent.withValues(alpha: 0.25),
                  ),
                ),
                child: Icon(
                  widget.icon,
                  color: widget.accent,
                  size: compact ? 21 : 26,
                ),
              ),
              SizedBox(width: compact ? 9 : 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: const TextStyle(
                        color: kNavy,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      widget.value,
                      style: TextStyle(
                        color: kNavy,
                        fontSize: compact ? 20 : 25,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.subtitle,
                      style: const TextStyle(
                        color: Color(0xFF607589),
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
