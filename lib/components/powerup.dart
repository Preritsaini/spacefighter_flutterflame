import 'package:flame/components.dart';
import 'package:flame/collisions.dart';
import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/material.dart';
import '../game/plane_shooter_game.dart';
import 'player.dart';

import '../main.dart'; // Add this import

enum PowerUpType { weapon, shield, magnet, nuke }

class PowerUp extends PositionComponent with HasGameRef<PlaneShooterGame>, CollisionCallbacks {
  final double speed = 80.0;
  final PowerUpType type;

  PowerUp({required Vector2 position, required this.type}) : super(position: position, size: Vector2(32, 32), anchor: Anchor.center);

  @override
  Future<void> onLoad() async {
    Color orbColor;
    String symbol;
    switch (type) {
      case PowerUpType.weapon:
        orbColor = Colors.orangeAccent;
        symbol = 'W';
        break;
      case PowerUpType.shield:
        orbColor = Colors.blueAccent;
        symbol = 'S';
        break;
      case PowerUpType.magnet:
        orbColor = Colors.purpleAccent;
        symbol = 'M';
        break;
      case PowerUpType.nuke:
        orbColor = Colors.redAccent;
        symbol = 'N';
        break;
    }

    add(PowerUpVisual(color: orbColor, symbol: symbol)..size = size);
    add(RectangleHitbox(size: size));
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
      if (AppConfig.sfxEnabled) {
        FlameAudio.play('powerup.wav', volume: 0.5);
      }
      removeFromParent(); // Consume
      other.applyPowerUp(type);
      gameRef.addScore(50); // Small point bonus for powerups
    }
  }
}

class PowerUpVisual extends PositionComponent {
  final Color color;
  final String symbol;

  PowerUpVisual({required this.color, required this.symbol});

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final radius = size.x / 2;
    final center = Offset(radius, radius);
    
    canvas.drawCircle(center, radius, Paint()..color = color.withValues(alpha: 0.8));
    canvas.drawCircle(center, radius, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 2);
    
    final textPainter = TextPainter(
      text: TextSpan(
        text: symbol,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(center.dx - textPainter.width / 2, center.dy - textPainter.height / 2),
    );
  }
}
