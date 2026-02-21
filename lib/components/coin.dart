import 'package:flame/components.dart';
import 'package:flame/collisions.dart';
import 'package:flame/effects.dart';
import 'package:flutter/material.dart';

import '../game/plane_shooter_game.dart';
import 'player.dart';

import 'package:flame_audio/flame_audio.dart';

import '../main.dart'; // Add this import

class Coin extends PositionComponent with HasGameRef<PlaneShooterGame>, CollisionCallbacks {
  final double fallSpeed = 150.0;
  
  Coin({super.position}) : super(size: Vector2(20, 20), anchor: Anchor.center) {
    add(CircleHitbox());
  }

  @override
  Future<void> onLoad() async {
    // A simple visual representation of a coin
    add(CoinVisual()..size = size);
    
    // Add a pulsing size effect to simulate spinning/shimmering
    add(
      SizeEffect.to(
        Vector2(5, 20),
        EffectController(
          duration: 0.5,
          alternate: true,
          infinite: true,
        ),
      ),
    );
  }

  @override
  void update(double dt) {
    super.update(dt);
    position.y += fallSpeed * dt;
    
    // Remove if it falls off screen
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
      gameRef.collectCoin();
      removeFromParent();
    }
  }
}

class CoinVisual extends PositionComponent {
  final Paint _outerPaint = Paint()..color = Colors.amber;
  final Paint _innerPaint = Paint()..color = Colors.yellowAccent;
  final Paint _borderPaint = Paint()
    ..color = Colors.orangeAccent
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2;

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final radius = size.x / 2;
    final center = Offset(radius, radius);
    
    canvas.drawCircle(center, radius, _outerPaint);
    canvas.drawCircle(center, radius * 0.7, _innerPaint);
    canvas.drawCircle(center, radius, _borderPaint);
    
    // Draw a small "C" symbol in the center
    final textPainter = TextPainter(
      text: const TextSpan(
        text: '\$',
        style: TextStyle(
          color: Colors.orange,
          fontSize: 12,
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
