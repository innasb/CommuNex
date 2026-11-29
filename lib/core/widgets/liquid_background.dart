import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Subtle, slowly drifting ambient light orbs behind Liquid Glass surfaces.
class LiquidBackground extends StatefulWidget {
  final Widget child;

  const LiquidBackground({super.key, required this.child});

  @override
  State<LiquidBackground> createState() => _LiquidBackgroundState();
}

class _LiquidBackgroundState extends State<LiquidBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 16),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Stack(
      children: [
        Positioned.fill(
          child: ColoredBox(
            color: Theme.of(context).scaffoldBackgroundColor,
          ),
        ),
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return CustomPaint(
                painter: _AmbientOrbPainter(
                  progress: _controller.value,
                  isDark: isDark,
                ),
              );
            },
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _AmbientOrbPainter extends CustomPainter {
  final double progress;
  final bool isDark;

  _AmbientOrbPainter({required this.progress, required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final angle = progress * 2 * math.pi;

    final orb1Center = Offset(
      size.width * (0.2 + 0.12 * math.cos(angle)),
      size.height * (0.18 + 0.08 * math.sin(angle)),
    );
    final orb2Center = Offset(
      size.width * (0.82 + 0.10 * math.sin(angle)),
      size.height * (0.72 + 0.10 * math.cos(angle)),
    );
    final orb3Center = Offset(
      size.width * (0.5 + 0.14 * math.sin(angle + 1.5)),
      size.height * (0.45 + 0.06 * math.cos(angle + 1.5)),
    );

    _drawOrb(
      canvas,
      orb1Center,
      size.width * 0.65,
      isDark
          ? const Color(0xFF0EA5E9).withValues(alpha: 0.18)
          : const Color(0xFF60A5FA).withValues(alpha: 0.25),
    );
    _drawOrb(
      canvas,
      orb2Center,
      size.width * 0.7,
      isDark
          ? const Color(0xFF0284C7).withValues(alpha: 0.14)
          : const Color(0xFF38BDF8).withValues(alpha: 0.20),
    );
    _drawOrb(
      canvas,
      orb3Center,
      size.width * 0.5,
      isDark
          ? const Color(0xFF1E293B).withValues(alpha: 0.35)
          : const Color(0xFFE0F2FE).withValues(alpha: 0.55),
    );
  }

  void _drawOrb(Canvas canvas, Offset center, double radius, Color color) {
    final rect = Rect.fromCircle(center: center, radius: radius);
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [color, color.withValues(alpha: 0)],
      ).createShader(rect);
    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(covariant _AmbientOrbPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.isDark != isDark;
  }
}
