import 'package:flame/components.dart';
import 'package:flame/collisions.dart';
import 'package:flutter/material.dart';
import 'dart:math';
import '../game/plane_shooter_game.dart';
import 'player.dart';
import 'bullet.dart';

class BossEnemy extends SpriteComponent with HasGameRef<PlaneShooterGame>, CollisionCallbacks {
  double speed = 50.0;
  int maxHealth = 150;
  int currentHealth = 150;
  int phase = 1;
  double spiralAngle = 0.0;
  
  late TimerComponent fireTimer;
  int moveDirection = 1; // 1 for right, -1 for left
  double timeSinceSpawn = 0;

  BossEnemy({required Vector2 position}) : super(position: position);

  @override
  Future<void> onLoad() async {
    sprite = Sprite(gameRef.images.fromCache('boss.png'));
    // Massive size for the boss
    size = Vector2(256, 256);
    anchor = Anchor.center;
    
    // Custom hitbox to match the central core
    add(RectangleHitbox(
      size: Vector2(100, 200),
      position: Vector2(78, 28)
    ));

    // Fires massive volleys every 2 seconds
    fireTimer = TimerComponent(
      period: 2.0,
      repeat: true,
      onTick: _fireSpread,
    );
    add(fireTimer);
  }

  void _fireSpread() {
    if (gameRef.isGameOver) return;
    
    if (phase == 1) {
      // 5-way spread shot
      for (int i = -2; i <= 2; i++) {
          gameRef.add(Bullet(
          position: position.clone()..y += size.y / 2 - 20, 
          isEnemy: true,
          isBoss: true,
          speed: 350.0,
          velocityX: i * 80.0, // Spread angle
          ));
      }
    } else {
      // Phase 2: Spiral attack
      for (int i = 0; i < 8; i++) {
        double angle = spiralAngle + (i * pi / 4);
        gameRef.add(Bullet(
          position: position.clone()..y += size.y / 2 - 20, 
          isEnemy: true,
          isBoss: true,
          speed: 400.0,
          velocityX: 200 * cos(angle),
          velocityY: 200 * sin(angle).abs(), // Mostly down
        ));
      }
      spiralAngle += 0.2;
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (gameRef.isGameOver) return;
    
    timeSinceSpawn += dt;

    // Check phase transition
    if (phase == 1 && currentHealth <= maxHealth * 0.5) {
      phase = 2;
      speed = 100.0; // Double speed
      fireTimer.timer.limit = 1.0; // Shoot faster
      paint.colorFilter = const ColorFilter.mode(Color.fromRGBO(255, 100, 100, 0.5), BlendMode.srcATop); // Glow red
    }

    // Entry sequence: fly down slowly to the top 1/4 of the screen
    if (position.y < gameRef.size.y * 0.25) {
        position.y += speed * dt;
    } else {
        // Sweep left and right
        position.x += speed * 2 * moveDirection * dt;
        
        // Bounce off screen edges
        if (position.x > gameRef.size.x - size.x / 2) {
            moveDirection = -1;
        } else if (position.x < size.x / 2) {
            moveDirection = 1;
        }
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    
    // Draw massive Boss Health Bar
    if (currentHealth > 0 && currentHealth <= maxHealth) { // Always show since it's a boss
      double healthPct = currentHealth / maxHealth;
      
      final bgRect = Rect.fromLTWH(0, -30, size.x, 12);
      final fgRect = Rect.fromLTWH(0, -30, size.x * healthPct, 12);
      
      canvas.drawRect(bgRect, Paint()..color = Colors.red.shade900);
      canvas.drawRect(fgRect, Paint()..color = Colors.greenAccent);
      canvas.drawRect(bgRect, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 2);
    }
  }

  @override
  void onCollisionStart(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollisionStart(intersectionPoints, other);
    
    if (other is Bullet && !other.isEnemy) {
      currentHealth -= other.damage;
      other.removeFromParent(); // Destroy bullet
      
      gameRef.spawnFloatingText('-${other.damage}', position.clone()..y += 100, color: Colors.orangeAccent);

      // Flash red when hit
      paint.colorFilter = const ColorFilter.mode(Colors.red, BlendMode.srcATop);
      Future.delayed(const Duration(milliseconds: 50), () {
        if (isMounted) {
          paint.colorFilter = phase == 2 
            ? const ColorFilter.mode(Color.fromRGBO(255, 100, 100, 0.5), BlendMode.srcATop)
            : null;
        }
      });

      if (currentHealth <= 0) {
        _die();
      }
    } else if (other is Player) {
      gameRef.spawnExplosion(other.position);
      other.takeDamage(50); // Massive damage if slammed by boss
    }
  }

  void _die() {
    removeFromParent(); 
    gameRef.shakeScreen();
    gameRef.spawnFloatingText('+1000', position.clone()..y -= 100, color: Colors.greenAccent);
    
    // Massive explosions and coins
    for(int i=0; i<5; i++) {
        Future.delayed(Duration(milliseconds: i * 150), () {
            if (gameRef.isMounted) {
                var offset = Vector2(
                    position.x + (Random().nextDouble() - 0.5) * 150,
                    position.y + (Random().nextDouble() - 0.5) * 150,
                );
                gameRef.spawnExplosion(offset);
                gameRef.spawnCoin(offset);
            }
        });
    }

    gameRef.addScore(1000);
    gameRef.spawnPowerUp(position); 
    
    // Notify the engine that the boss is defeated and scale the level
    gameRef.onBossDefeated();
  }
}
