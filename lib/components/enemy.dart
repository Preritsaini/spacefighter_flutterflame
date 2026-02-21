import 'package:flame/components.dart';
import 'package:flame/collisions.dart';
import 'package:flutter/material.dart';
import 'dart:math';
import '../game/plane_shooter_game.dart';
import 'player.dart';
import 'bullet.dart';

class Enemy extends PositionComponent with HasGameRef<PlaneShooterGame>, CollisionCallbacks, HasPaint {
  double speed;
  int maxHealth;
  int currentHealth;
  late final EnemyPainter _painter;

  Enemy({required Vector2 position, this.speed = 100.0, this.maxHealth = 3}) 
      : currentHealth = maxHealth, super(position: position);

  @override
  Future<void> onLoad() async {
    size = Vector2(50, 50);
    anchor = Anchor.center;
    _painter = EnemyPainter(this);
    
    add(RectangleHitbox(size: size));
  }

  @override
  void render(Canvas canvas) {
    _painter.paint(canvas, Size(size.x, size.y));
  }

  @override
  void update(double dt) {
    super.update(dt);
    position.y += speed * dt;

    // Wobble horizontally based on time
    position.x += sin(gameRef.currentTime() * 2) * 40 * dt;

    if (position.y > gameRef.size.y + 50) {
      removeFromParent();
    }
  }

  @override
  void onCollisionStart(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollisionStart(intersectionPoints, other);
    
    if (other is Bullet) {
      currentHealth--;
      other.removeFromParent(); // Destroy bullet
      
      if (currentHealth <= 0) {
        removeFromParent(); // Destroy enemy
        gameRef.spawnExplosion(position);
        gameRef.addScore(20);
        gameRef.spawnPowerUp(position); // Chance to drop power-up
      } else {
        // Simple visual hit feedback by tweaking opacity momentarily
        setOpacity(0.5);
        Future.delayed(const Duration(milliseconds: 100), () {
          if (isMounted) setOpacity(1.0);
        });
      }
    } else if (other is Player) {
      // Explode the enemy on contact with player, then game over
      gameRef.spawnExplosion(position);
      removeFromParent();
      gameRef.gameOver();
    }
  }
}

class EnemyPainter extends CustomPainter {
  final Enemy enemy;
  EnemyPainter(this.enemy);

  @override
  void paint(Canvas canvas, Size size) {
    // Shadow
    canvas.save();
    canvas.translate(10, 10);
    _drawEnemyShape(canvas, size, Paint()
      ..color = Colors.black.withOpacity(0.4 * enemy.opacity));
    canvas.restore();

    // Ship Body
    _drawEnemyShape(canvas, size, Paint()..color = Colors.red.shade800.withOpacity(enemy.opacity));
    
    // Core glow
    canvas.drawCircle(Offset(size.width / 2, size.height / 2), 8, Paint()..color = Colors.orangeAccent.withOpacity(enemy.opacity));
  }

  void _drawEnemyShape(Canvas canvas, Size size, Paint paint) {
    final path = Path()
      ..moveTo(size.width / 2, size.height) // Nose points down
      ..lineTo(size.width, size.height * 0.2) // Right wing
      ..lineTo(size.width * 0.7, 0)
      ..lineTo(size.width * 0.3, 0)
      ..lineTo(0, size.height * 0.2) // Left wing
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
