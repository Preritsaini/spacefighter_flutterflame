import 'package:flame/components.dart';
import 'package:flame/collisions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/material.dart';
import '../game/plane_shooter_game.dart';
import 'player.dart';

class Bullet extends SpriteComponent with HasGameRef<PlaneShooterGame>, CollisionCallbacks {
  final double speed;
  final double velocityX;
  final double velocityY;
  final bool isEnemy;
  final bool isBoss;
  final int damage;
  final Vector2? sizeModifier;

  Bullet({
    required Vector2 position, 
    this.speed = 800.0, 
    this.velocityX = 0.0,
    this.velocityY = 0.0,
    this.isEnemy = false,
    this.isBoss = false,
    this.damage = 10,
    this.sizeModifier,
  }) : super(position: position);

  @override
  Future<void> onLoad() async {
    if (isBoss) {
      sprite = Sprite(gameRef.images.fromCache('boss_bullet.png'));
      size = sizeModifier ?? Vector2(32, 32);
    } else {
      sprite = Sprite(gameRef.images.fromCache('bullet.png'));
      size = sizeModifier ?? Vector2(16, 32);
    }
    anchor = Anchor.center;
    
    // Rotate enemy bullets to face down
    if (isEnemy && !isBoss) {
      angle = 3.14159; // 180 degrees in radians
    }
    
    add(RectangleHitbox(size: size));
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (isEnemy) {
      position.y += (speed + velocityY) * dt; // Enemy shoots DOWN
    } else {
      position.y += (-speed + velocityY) * dt; // Player shoots UP
    }
    
    position.x += velocityX * dt; // Spread angle

    if (position.y < -50 || position.y > gameRef.size.y + 50 || position.x < -50 || position.x > gameRef.size.x + 50) {
      removeFromParent();
    }
  }

  @override
  void onCollisionStart(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollisionStart(intersectionPoints, other);
    
    if (isEnemy && other is Player) {
      if (!other.isInvulnerable) {
        other.takeDamage(isBoss ? 20 : 10);
        removeFromParent();
      }
    }
  }
}


