import 'package:flame/components.dart';
import 'package:flame/collisions.dart';
import 'package:flutter/material.dart';
import '../game/plane_shooter_game.dart';

class Bullet extends PositionComponent with HasGameRef<PlaneShooterGame>, CollisionCallbacks {
  final double speed = 800.0;
  final BulletPainter _painter = BulletPainter();

  Bullet({required Vector2 position}) : super(position: position);

  @override
  Future<void> onLoad() async {
    size = Vector2(8, 20);
    anchor = Anchor.center;
    
    add(RectangleHitbox(size: size));
  }

  @override
  void render(Canvas canvas) {
    _painter.paint(canvas, Size(size.x, size.y));
  }

  @override
  void update(double dt) {
    super.update(dt);
    position.y -= speed * dt; // Shoots strictly UP

    if (position.y < -50) {
      removeFromParent();
    }
  }
}

class BulletPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Outer glow
    final glowPaint = Paint()
      ..color = Colors.yellowAccent.withOpacity(0.5)
      ..style = PaintingStyle.fill;
    
    final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, size.width, size.height), const Radius.circular(4));
    
    canvas.drawRRect(rect, glowPaint);

    // Inner bright core
    final corePaint = Paint()..color = Colors.white;
    final coreRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.2, size.height * 0.1, size.width * 0.6, size.height * 0.8), 
        const Radius.circular(3));
    
    canvas.drawRRect(coreRect, corePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
