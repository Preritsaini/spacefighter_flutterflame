import 'package:flame/components.dart';
import 'package:flame/collisions.dart';
import 'package:flutter/material.dart';
import '../game/plane_shooter_game.dart';
import 'player.dart';

class PowerUp extends PositionComponent with HasGameRef<PlaneShooterGame>, CollisionCallbacks {
  final double speed = 80.0;
  final PowerUpPainter _painter = PowerUpPainter();

  PowerUp({required Vector2 position}) : super(position: position);

  @override
  Future<void> onLoad() async {
    size = Vector2(30, 30);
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
    position.y += speed * dt; // Slowly drops down

    if (position.y > gameRef.size.y + 50) {
      removeFromParent();
    }
  }

  @override
  void onCollisionStart(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollisionStart(intersectionPoints, other);
    
    if (other is Player) {
      removeFromParent(); // Consume
      other.upgradeWeapon();
      gameRef.addScore(50); // Small point bonus for powerups
    }
  }
}

class PowerUpPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Glowing ring
    final glowPaint = Paint()
      ..color = Colors.greenAccent.withOpacity(0.6)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(size.width/2, size.height/2), size.width/2, glowPaint);

    // Inner diamond core
    final corePath = Path()
      ..moveTo(size.width / 2, 5)
      ..lineTo(size.width - 5, size.height / 2)
      ..lineTo(size.width / 2, size.height - 5)
      ..lineTo(5, size.height / 2)
      ..close();
    canvas.drawPath(corePath, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
