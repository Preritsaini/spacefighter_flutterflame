import 'package:flame/components.dart';
import 'package:flame/collisions.dart';
import 'package:flutter/material.dart';
import '../game/plane_shooter_game.dart';
import 'bullet.dart';
import 'powerup.dart';
import 'coin.dart';
import 'enemy.dart';
import '../models/ship_model.dart';
import 'dart:math';

import 'package:flame_audio/flame_audio.dart';
import '../main.dart'; // Add AppConfig import

class Player extends SpriteComponent with HasGameRef<PlaneShooterGame>, CollisionCallbacks {
  final ShipModel shipData;
  late double speed;
  late int maxHealth;
  late int currentHealth;
  int weaponLevel = 1; 
  bool isInvulnerable = false; 
  
  TimerComponent? fireTimer;
  TimerComponent? weaponTimer;
  
  double get powerupProgress => weaponTimer != null ? weaponTimer!.timer.progress : 0.0;
  
  Player({required this.shipData}) : super() {
    speed = shipData.speed;
    maxHealth = shipData.maxHealth;
    currentHealth = maxHealth;
  }

  @override
  Future<void> onLoad() async {
    sprite = await gameRef.loadSprite(shipData.spritePath);
    size = Vector2(64, 64);
    anchor = Anchor.center;

    add(RectangleHitbox(
      size: Vector2(40, 50),
      position: Vector2(10, 5)
    ));

    _setupFireTimer();
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    // Safely position player when screen size is actually known
    if (position.x == 0 && position.y == 0) {
      position = Vector2(size.x / 2, size.y - 120);
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
  }

  void takeDamage(int amount) {
    if (isInvulnerable || gameRef.isGameOver) return;
    
    if (hasShield) {
      hasShield = false;
      if (AppConfig.sfxEnabled) {
        FlameAudio.play('shield.wav', volume: 0.5);
      }
      
      // Temporary i-frames after breaking shield
      isInvulnerable = true;
      Future.delayed(const Duration(seconds: 1), () {
        if (isMounted) isInvulnerable = false;
      });
      return;
    }

    currentHealth -= amount;
    gameRef.shakeScreen();
    gameRef.spawnFloatingText('-$amount', position.clone()..y -= 30, color: Colors.redAccent);

    if (currentHealth <= 0) {
      currentHealth = 0;
      gameRef.spawnExplosion(position);
      removeFromParent();
      gameRef.gameOver();
    } else {
      // Trigger i-frames
      isInvulnerable = true;
      Future.delayed(const Duration(seconds: 1), () {
        if (isMounted) isInvulnerable = false;
      });
    }
  }

  void _setupFireTimer() {
    if (fireTimer != null && children.contains(fireTimer)) {
      fireTimer!.removeFromParent();
    }
    
    double period = shipData.fireRate / (1 + (weaponLevel - 1) * 0.2); // Adjust fire rate based on weapon level
    period = period.clamp(0.1, 0.5); 

    fireTimer = TimerComponent(
      period: period,
      repeat: true,
      onTick: fire,
    );
    add(fireTimer!);
  }

  bool hasShield = false;
  TimerComponent? magnetTimer;

  void applyPowerUp(PowerUpType type) {
    if (AppConfig.sfxEnabled) {
      FlameAudio.play('powerup.wav', volume: 0.5);
    }
    
    switch (type) {
      case PowerUpType.weapon:
        _upgradeWeapon();
        break;
      case PowerUpType.shield:
        hasShield = true;
        // Optionally add a visual shield circle here
        break;
      case PowerUpType.magnet:
        _activateMagnet();
        break;
      case PowerUpType.nuke:
        _triggerNuke();
        break;
    }
  }

  void _upgradeWeapon() {
    if (weaponLevel < 3) {
      weaponLevel++;
    }
    _setupFireTimer();

    if (weaponTimer != null && children.contains(weaponTimer)) {
      weaponTimer!.removeFromParent();
    }
    
    weaponTimer = TimerComponent(
      period: 10.0,
      removeOnFinish: true,
      onTick: () {
        weaponLevel = 1;
        _setupFireTimer();
      },
    );
    add(weaponTimer!);
  }

  void _activateMagnet() {
    if (magnetTimer != null && children.contains(magnetTimer)) {
      magnetTimer!.removeFromParent();
    }
    
    magnetTimer = TimerComponent(
      period: 0.1, // Update coin paths frequently
      repeat: true,
      onTick: () {
        final coins = gameRef.children.whereType<Coin>();
        for (var coin in coins) {
          final dir = (position - coin.position).normalized();
          coin.position += dir * 400 * 0.1; // Pull towards player
        }
      },
    );
    add(magnetTimer!);
    
    // Deactivate magnet after 5 seconds
    add(TimerComponent(
      period: 5.0,
      removeOnFinish: true,
      onTick: () {
        if (magnetTimer != null && children.contains(magnetTimer)) {
          magnetTimer!.removeFromParent();
        }
      }
    ));
  }

  void _triggerNuke() {
    if (AppConfig.sfxEnabled) {
      FlameAudio.play('explosion.wav', volume: 0.8);
    }
    final enemies = gameRef.children.whereType<Enemy>().toList();
    for (var enemy in enemies) {
      gameRef.spawnExplosion(enemy.position);
      enemy.removeFromParent();
      gameRef.addScore(enemy.scoreValue ?? 100);
    }
  }

  void heal(int amount) {
    currentHealth += amount;
    if (currentHealth > maxHealth) currentHealth = maxHealth;
  }

  void resetPlayer() {
    weaponLevel = 1;
    currentHealth = maxHealth;
    isInvulnerable = false;
    _setupFireTimer();
  }

  void fire() {
    if (gameRef.isGameOver) return;
    
    if (AppConfig.sfxEnabled) {
      FlameAudio.play('laser.wav', volume: 0.25);
    }

    // Switch on weaponType from ShipModel
    switch (shipData.weaponType) {
      case 'rapid':
        gameRef.add(Bullet(position: position.clone()..y -= size.y / 2, speed: 600.0, damage: 1));
        break;
      case 'cannon':
        gameRef.add(Bullet(position: position.clone()..y -= size.y / 2, sizeModifier: Vector2(8, 24), speed: 300.0, damage: 5));
        break;
      case 'spread':
        gameRef.add(Bullet(position: position.clone()..y -= size.y / 2, velocityX: -100));
        gameRef.add(Bullet(position: position.clone()..y -= size.y / 2));
        gameRef.add(Bullet(position: position.clone()..y -= size.y / 2, velocityX: 100));
        break;
      case 'twin_cannon':
        gameRef.add(Bullet(position: position.clone()..y -= size.y / 2..x -= 15, sizeModifier: Vector2(6, 20), damage: 3));
        gameRef.add(Bullet(position: position.clone()..y -= size.y / 2..x += 15, sizeModifier: Vector2(6, 20), damage: 3));
        break;
      case 'railgun':
        gameRef.add(Bullet(position: position.clone()..y -= size.y / 2, sizeModifier: Vector2(2, 40), speed: 1000.0, damage: 4));
        break;
      case 'death_ray':
        gameRef.add(Bullet(position: position.clone()..y -= size.y / 2, sizeModifier: Vector2(20, 60), speed: 200.0, damage: 10));
        break;
      // Default / standard / other types
      default:
        gameRef.add(Bullet(position: position.clone()..y -= size.y / 2));
        if (weaponLevel >= 2) {
          gameRef.add(Bullet(position: position.clone()..y -= size.y / 2, velocityX: -50));
          gameRef.add(Bullet(position: position.clone()..y -= size.y / 2, velocityX: 50));
        }
        if (weaponLevel >= 3) {
          gameRef.add(Bullet(position: position.clone()..y -= size.y / 2, velocityX: -100));
          gameRef.add(Bullet(position: position.clone()..y -= size.y / 2, velocityX: 100));
        }
    }
  }

  void move(Vector2 delta) {
    position.add(delta);
    position.x = position.x.clamp(size.x / 2, gameRef.size.x - size.x / 2);
    position.y = position.y.clamp(size.y / 2, gameRef.size.y - size.y / 2);
  }
}


