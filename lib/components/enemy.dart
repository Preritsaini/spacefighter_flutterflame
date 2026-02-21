import 'package:flame/components.dart';
import 'package:flame/collisions.dart';
import 'package:flutter/material.dart';
import 'dart:math';
import '../game/plane_shooter_game.dart';
import 'player.dart';
import 'bullet.dart';

class Enemy extends SpriteComponent with HasGameRef<PlaneShooterGame>, CollisionCallbacks {
  double speed;
  int maxHealth;
  int currentHealth;
  Color baseColor;
  int scoreValue;
  double customOpacity = 1.0;
  Enemy({required Vector2 position, this.speed = 100.0, this.maxHealth = 4, this.baseColor = Colors.white, this.scoreValue = 20}) 
      : currentHealth = maxHealth, super(position: position);

  @override
  Future<void> onLoad() async {
    sprite = Sprite(gameRef.images.fromCache('enemy.png'));
    size = Vector2(64, 64);
    anchor = Anchor.center;
    
    add(RectangleHitbox(size: size));

    if (baseColor != Colors.white) {
      paint.colorFilter = ColorFilter.mode(baseColor.withValues(alpha: 0.6), BlendMode.srcATop);
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (gameRef.isGameOver) return;
    
    position.y += speed * dt;

    // Wobble horizontally based on time
    position.x += sin(gameRef.gameTime * 2) * 50 * dt;

    if (position.y > gameRef.size.y + 50) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    
    // Draw Health Bar above the enemy if damaged
    if (currentHealth > 0 && currentHealth < maxHealth) {
      double healthPct = currentHealth / maxHealth;
      
      // Render bounds are implicitly 0 to size.x/size.y
      final bgRect = Rect.fromLTWH(0, -10, size.x, 6);
      final fgRect = Rect.fromLTWH(0, -10, size.x * healthPct, 6);
      
      canvas.drawRect(bgRect, Paint()..color = Colors.red.shade900);
      canvas.drawRect(fgRect, Paint()..color = Colors.greenAccent);
      canvas.drawRect(bgRect, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 1);
    }
  }

  @override
  void onCollisionStart(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollisionStart(intersectionPoints, other);
    
    if (other is Bullet && !other.isEnemy) {
      currentHealth--;
      other.removeFromParent(); // Destroy bullet
      
      gameRef.spawnFloatingText('-${other.damage}', position.clone()..y -= 20, color: Colors.white);

      if (currentHealth <= 0) {
        gameRef.addScore(scoreValue); // Use scoreValue
        gameRef.spawnFloatingText('+$scoreValue', position, color: Colors.greenAccent);
        gameRef.shakeScreen();
        gameRef.spawnExplosion(position);
        
        // 25% chance to drop a coin
        if (Random().nextDouble() < 0.25) {
          gameRef.spawnCoin(position);
        }
        
        removeFromParent(); // Destroy enemy
        gameRef.spawnPowerUp(position); 
      } else {
        customOpacity = 0.5;
        Future.delayed(const Duration(milliseconds: 100), () {
          if (isMounted) customOpacity = 1.0;
        });
      }
    } else if (other is Player) {
      // Ramming the player damages them and destroys this basic enemy
      gameRef.spawnExplosion(position);
      other.takeDamage(20);
      removeFromParent();
    }
  }
}

// A more advanced enemy that hovers and shoots back
class ShooterEnemy extends Enemy {
  late TimerComponent fireTimer;

  ShooterEnemy({required Vector2 position}) : super(position: position, maxHealth: 8, speed: 40.0, baseColor: Colors.purple);
    
  @override
  Future<void> onLoad() async {
    await super.onLoad();
    sprite = Sprite(gameRef.images.fromCache('shooter_enemy.png'));
    
    // Shoots every 1.5 seconds
    fireTimer = TimerComponent(
      period: 1.5,
      repeat: true,
      onTick: _fireBullet,
    );
    add(fireTimer);
  }

  void _fireBullet() {
    if (gameRef.isGameOver) return;
    // Aim loosely at player
    double dirX = gameRef.player.position.x > position.x ? 50 : -50;
    
    gameRef.add(Bullet(
      position: position.clone()..y += size.y / 2, 
      isEnemy: true,
      speed: 400.0,
      velocityX: dirX,
    ));
  }
}




class ZigZaggerEnemy extends Enemy {
  final double wobbleDistance;

  ZigZaggerEnemy({required Vector2 position, this.wobbleDistance = 150.0}) 
      : super(position: position, maxHealth: 2, speed: 120.0, baseColor: Colors.yellow);

  @override
  void update(double dt) {
    if (gameRef.isGameOver) return;
    
    // Custom erratic movement
    position.y += speed * dt;
    position.x += sin(gameRef.gameTime * 4) * wobbleDistance * dt;

    if (position.y > gameRef.size.y + 50) {
      removeFromParent();
    }
  }
}

class ChaserEnemy extends Enemy {
  ChaserEnemy({required Vector2 position}) : super(position: position, maxHealth: 4, speed: 80.0, baseColor: Colors.deepPurple);

  @override
  void update(double dt) {
    if (gameRef.isGameOver) return;
    position.y += speed * dt;
    
    // Chase player X
    if (gameRef.player.isMounted) {
      double dir = gameRef.player.position.x > position.x ? 1 : -1;
      position.x += dir * (speed * 0.7) * dt;
    }

    if (position.y > gameRef.size.y + 50) removeFromParent();
  }
}

class DasherEnemy extends Enemy {
  bool isDashing = false;

  DasherEnemy({required Vector2 position}) : super(position: position, maxHealth: 3, speed: 50.0, baseColor: Colors.cyan);

  @override
  void update(double dt) {
    if (gameRef.isGameOver) return;
    
    if (position.y > 200 && !isDashing) {
      isDashing = true;
      speed = 400.0; // suddenly dash
    }
    
    position.y += speed * dt;
    if (position.y > gameRef.size.y + 50) removeFromParent();
  }
}

class DiagonalEnemy extends Enemy {
  late double velocityX;

  DiagonalEnemy({required Vector2 position}) 
      : super(position: position, maxHealth: 3, speed: 90.0, baseColor: Colors.orange) {
    velocityX = (Random().nextBool() ? 100.0 : -100.0);
  }

  @override
  void update(double dt) {
    if (gameRef.isGameOver) return;
    
    position.y += speed * dt;
    position.x += velocityX * dt;

    if (position.x < size.x / 2 || position.x > gameRef.size.x - size.x / 2) {
      velocityX = -velocityX;
    }

    if (position.y > gameRef.size.y + 50) removeFromParent();
  }
}

class SwooperEnemy extends Enemy {
  int phase = 0; // 0 = down, 1 = swoop horizontally, 2 = down
  double swoopTargetX = 0;

  SwooperEnemy({required Vector2 position}) : super(position: position, maxHealth: 5, speed: 120.0, baseColor: Colors.blue);

  @override
  void update(double dt) {
    if (gameRef.isGameOver) return;
    
    if (phase == 0) {
      position.y += speed * dt;
      if (position.y > 150) {
        phase = 1;
        swoopTargetX = position.x > gameRef.size.x / 2 ? 50 : gameRef.size.x - 50;
      }
    } else if (phase == 1) {
      double dir = swoopTargetX > position.x ? 1 : -1;
      position.x += dir * speed * 2 * dt;
      if ((dir == 1 && position.x >= swoopTargetX) || (dir == -1 && position.x <= swoopTargetX)) {
        phase = 2;
      }
    } else {
      position.y += speed * 1.5 * dt;
    }

    if (position.y > gameRef.size.y + 50) removeFromParent();
  }
}

class SineShooterEnemy extends ZigZaggerEnemy {
  late TimerComponent _customFireTimer;

  SineShooterEnemy({required Vector2 position}) : super(position: position, wobbleDistance: 100.0) {
    baseColor = Colors.pink;
    maxHealth = 4;
    currentHealth = 4;
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    sprite = Sprite(gameRef.images.fromCache('shooter_enemy.png'));
    _customFireTimer = TimerComponent(period: 1.2, repeat: true, onTick: _fireBullet);
    add(_customFireTimer);
  }

  void _fireBullet() {
    if (gameRef.isGameOver) return;
    gameRef.add(Bullet(position: position.clone()..y += size.y / 2, isEnemy: true, speed: 300.0));
  }
}

class TankEnemy extends Enemy {
  TankEnemy({required Vector2 position}) : super(position: position, maxHealth: 25, speed: 30.0, baseColor: Colors.green);

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    size = Vector2(96, 96);
  }
}

class TeleportEnemy extends Enemy {
  late TimerComponent _teleportTimer;

  TeleportEnemy({required Vector2 position}) : super(position: position, maxHealth: 3, speed: 70.0, baseColor: Colors.purpleAccent);

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _teleportTimer = TimerComponent(period: 2.0, repeat: true, onTick: _teleport);
    add(_teleportTimer);
  }

  void _teleport() {
    if (gameRef.isGameOver) return;
    double newX = Random().nextDouble() * (gameRef.size.x - 100) + 50;
    gameRef.spawnExplosion(position); 
    position.x = newX;
  }
}
