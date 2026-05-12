import 'dart:math';
import 'package:flutter/material.dart';

class FloatingParticles extends StatefulWidget {
  final int count;
  const FloatingParticles({super.key, this.count = 15});

  @override
  State<FloatingParticles> createState() => _FloatingParticlesState();
}

class _FloatingParticlesState extends State<FloatingParticles> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final Random _random = Random();
  late List<_Particle> _particles;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 10))
      ..repeat();
    _particles = List.generate(widget.count, (index) => _generateParticle());
  }

  _Particle _generateParticle() {
    return _Particle(
      x: _random.nextDouble(),
      y: _random.nextDouble(), // Start randomly on screen
      speed: 0.05 + _random.nextDouble() * 0.1, // Float upwards speed
      size: 16.0 + _random.nextDouble() * 24.0, // Size between 16 and 40
      icon: _random.nextBool() ? Icons.medication : Icons.local_pharmacy,
      opacity: 0.1 + _random.nextDouble() * 0.3, // Subtle opacity
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        // Update particles
        for (var p in _particles) {
          p.y -= p.speed * 0.016; // 60fps delta approx
          if (p.y < -0.1) {
            p.y = 1.1; // Reset to bottom
            p.x = _random.nextDouble(); // Random horizontal position
          }
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final height = constraints.maxHeight;

            return Stack(
              children: _particles.map((p) {
                return Positioned(
                  left: p.x * width,
                  top: p.y * height,
                  child: Opacity(
                    opacity: p.opacity,
                    child: Icon(
                      p.icon,
                      size: p.size,
                      color: Colors.teal.shade300,
                    ),
                  ),
                );
              }).toList(),
            );
          },
        );
      },
    );
  }
}

class _Particle {
  double x;
  double y;
  double speed;
  double size;
  IconData icon;
  double opacity;

  _Particle({
    required this.x,
    required this.y,
    required this.speed,
    required this.size,
    required this.icon,
    required this.opacity,
  });
}
