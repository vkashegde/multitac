import 'package:flutter/material.dart';

class AnimatedBackdrop extends StatelessWidget {
  const AnimatedBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFF0B0F1A),
            Color(0xFF141C3A),
            Color(0xFF1B103F),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          _GlowOrb(
            color: Colors.deepPurpleAccent.withOpacity(0.35),
            size: 280,
            offset: const Offset(-120, -80),
          ),
          _GlowOrb(
            color: Colors.lightBlueAccent.withOpacity(0.3),
            size: 320,
            offset: const Offset(420, -120),
          ),
          _GlowOrb(
            color: Colors.pinkAccent.withOpacity(0.25),
            size: 240,
            offset: const Offset(140, 420),
          ),
        ],
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({
    required this.color,
    required this.size,
    required this.offset,
  });

  final Color color;
  final double size;
  final Offset offset;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: offset.dx,
      top: offset.dy,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.6),
              blurRadius: 120,
              spreadRadius: 20,
            ),
          ],
        ),
      ),
    );
  }
}
