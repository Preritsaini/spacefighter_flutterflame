import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'dart:math';

// Simple particle explosion effect
class Explosion extends PositionComponent {
  final List<_Particle> particles = [];
  final Random random = Random();
  double lifeTimer = 0;
  final double maxLife = 0.5; // Half second duration

  Explosion({required Vector2 position}) : super(position: position);

  @override
  Future<void> onLoad() async {
    size = Vector2(50, 50);
    anchor = Anchor.center;
    
    // Generate 15 random particles bursting outward
    for (int i = 0; i < 15; i++) {
      double angle = random.nextDouble() * pi * 2;
      double speed = random.nextDouble() * 200 + 100; // 100 to 300 px/s
      particles.add(_Particle(
        offset: Offset(size.x/2, size.y/2),
        velocity: Offset(cos(angle) * speed, sin(angle) * speed),
        color: random.nextBool() ? Colors.orange : Colors.yellow,
        radius: random.nextDouble() * 4 + 2,
      ));
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    lifeTimer += dt;
    
    if (lifeTimer >= maxLife) {
      removeFromParent();
      return;
    }

    // Move particles and fade them out
    double progress = lifeTimer / maxLife;
    for (var p in particles) {
      p.offset = Offset(p.offset.dx + p.velocity.dx * dt, p.offset.dy + p.velocity.dy * dt);
      p.opacity = 1.0 - progress; // Fade to 0
      p.radius = p.radius * 0.95; // Shrink slightly
    }
  }

  @override
  void render(Canvas canvas) {
    for (var p in particles) {
      if (p.opacity > 0) {
        final paint = Paint()
          ..color = p.color.withOpacity(p.opacity)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(p.offset, p.radius, paint);
      }
    }
  }
}

class _Particle {
  Offset offset;
  Offset velocity;
  Color color;
  double radius;
  double opacity = 1.0;

  _Particle({required this.offset, required this.velocity, required this.color, required this.radius});
}
