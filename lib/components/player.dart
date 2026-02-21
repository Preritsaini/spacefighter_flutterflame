import 'package:flame/components.dart';
import 'package:flame/collisions.dart';
import 'package:flutter/material.dart';
import '../game/plane_shooter_game.dart';
import 'bullet.dart';

class Player extends PositionComponent with HasGameRef<PlaneShooterGame>, CollisionCallbacks {
  // Power-up states
  int weaponLevel = 1; // 1 = Single shot, 2 = Dual shot
  double fireRateModifier = 1.0; 
  late TimerComponent fireTimer;
  final JetPainter _painter = JetPainter();

  @override
  Future<void> onLoad() async {
    size = Vector2(60, 60);
    anchor = Anchor.center;
    position = Vector2(gameRef.size.x / 2, gameRef.size.y - 120);
    
    // Engine glow effect
    add(CircleComponent(
      radius: 6,
      position: Vector2(30, 55),
      anchor: Anchor.center,
      paint: Paint()..color = Colors.orangeAccent.withOpacity(0.8),
    ));

    add(RectangleHitbox(size: size));

    _setupFireTimer();
  }

  @override
  void render(Canvas canvas) {
    _painter.paint(canvas, Size(size.x, size.y));
  }

  void _setupFireTimer() {
    if (children.contains(fireTimer)) {
      fireTimer.removeFromParent();
    }
    
    // Base fire rate is 0.3s. Faster fire rate drops this period.
    double period = 0.3 * fireRateModifier;
    period = period.clamp(0.1, 0.5); // Min and max fire rates

    fireTimer = TimerComponent(
      period: period,
      repeat: true,
      onTick: _fireBullet,
    );
    add(fireTimer);
  }

  void upgradeWeapon() {
    if (weaponLevel < 2) {
      weaponLevel++;
    } else {
      // If already max weapons, increase fire speed by 15%
      fireRateModifier *= 0.85; 
      _setupFireTimer();
    }
  }

  void resetWeapons() {
    weaponLevel = 1;
    fireRateModifier = 1.0;
    _setupFireTimer();
  }

  void _fireBullet() {
    if (gameRef.isGameOver) return;
    
    if (weaponLevel == 1) {
      final bullet = Bullet(position: position.clone()..y -= size.y / 2);
      gameRef.add(bullet);
    } else if (weaponLevel == 2) {
      // Dual shot from wings
      final b1 = Bullet(position: position.clone()..x -= 20..y -= 10);
      final b2 = Bullet(position: position.clone()..x += 20..y -= 10);
      gameRef.add(b1);
      gameRef.add(b2);
    }
  }

  void move(Vector2 delta) {
    position.add(delta);
    
    // Clamp to screen bounds
    position.x = position.x.clamp(size.x / 2, gameRef.size.x - size.x / 2);
    position.y = position.y.clamp(size.y / 2, gameRef.size.y - size.y / 2);
  }
}

class JetPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    
    // Shadow under the plane for depth
    canvas.save();
    canvas.translate(15, 15); // Offset shadow
    final shadowPaint = Paint()..color = Colors.black.withOpacity(0.5);
    _drawJet(canvas, size, shadowPaint, Colors.black.withOpacity(0.5));
    canvas.restore();

    // Actual Jet
    _drawJet(canvas, size, Paint()..color = Colors.grey.shade300, Colors.blueAccent);
  }

  void _drawJet(Canvas canvas, Size size, Paint basePaint, Color accentColor) {
    // Main fuselage
    final fuselagePath = Path()
      ..moveTo(size.width / 2, 0)
      ..lineTo(size.width / 2 + 10, size.height * 0.3)
      ..lineTo(size.width / 2 + 8, size.height * 0.9)
      ..lineTo(size.width / 2 - 8, size.height * 0.9)
      ..lineTo(size.width / 2 - 10, size.height * 0.3)
      ..close();
    canvas.drawPath(fuselagePath, basePaint);

    // Wings
    final wingPath = Path()
      ..moveTo(size.width / 2, size.height * 0.3)
      ..lineTo(size.width, size.height * 0.6)
      ..lineTo(size.width * 0.8, size.height * 0.7)
      ..lineTo(size.width / 2 + 5, size.height * 0.6)
      ..lineTo(size.width / 2 - 5, size.height * 0.6)
      ..lineTo(size.width * 0.2, size.height * 0.7)
      ..lineTo(0, size.height * 0.6)
      ..close();
    canvas.drawPath(wingPath, Paint()..color = accentColor);

    // Cockpit
    final cockpitPath = Path()
      ..moveTo(size.width / 2, size.height * 0.2)
      ..lineTo(size.width / 2 + 4, size.height * 0.4)
      ..lineTo(size.width / 2 - 4, size.height * 0.4)
      ..close();
    canvas.drawPath(cockpitPath, Paint()..color = Colors.black87);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
