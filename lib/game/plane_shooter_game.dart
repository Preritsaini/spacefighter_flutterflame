import 'package:flame/game.dart';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flutter/material.dart';
import 'dart:math';

import '../components/player.dart';
import '../components/enemy.dart';
import '../components/powerup.dart';
import '../components/explosion.dart';

class PlaneShooterGame extends FlameGame with PanDetector, HasCollisionDetection {
  late Player player;
  late TextComponent scoreText;
  int score = 0;
  bool isGameOver = false;
  late Timer enemySpawner;
  
  @override
  Color backgroundColor() => const Color(0xFF0F0F29);

  @override
  Future<void> onLoad() async {
    add(Starfield());

    player = Player();
    add(player);

    scoreText = TextComponent(
      text: '0',
      position: Vector2(size.x / 2, 50),
      textRenderer: TextPaint(style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w900)),
      anchor: Anchor.topCenter,
    );
    add(scoreText);

    enemySpawner = Timer(1.5, onTick: () {
      if (isGameOver) return;
      double randomX = Random().nextDouble() * (size.x - 80) + 40; 
      add(Enemy(position: Vector2(randomX, -50)));
    }, repeat: true);
    enemySpawner.start();
  }

  @override
  void update(double dt) {
    if (paused) return;
    super.update(dt);
    if (!isGameOver) {
      enemySpawner.update(dt);
    }
  }

  @override
  void onPanUpdate(DragUpdateInfo info) {
    if (!isGameOver) {
      player.move(info.delta.global);
    }
  }

  void addScore(int value) {
    score += value;
    scoreText.text = '$score';
  }

  void gameOver() {
    isGameOver = true;
    pauseEngine();
    overlays.add('GameOver');
  }

  void reset() {
    isGameOver = false;
    score = 0;
    scoreText.text = '0';
    
    children.whereType<Enemy>().forEach((enemy) => enemy.removeFromParent());
    children.whereType<PowerUp>().forEach((pu) => pu.removeFromParent());
    children.whereType<Explosion>().forEach((ex) => ex.removeFromParent());
    
    player.position = Vector2(size.x / 2, size.y - 120);
    player.resetWeapons();
    
    enemySpawner.reset();
    resumeEngine();
  }

  void spawnPowerUp(Vector2 pos) {
    if (Random().nextDouble() < 0.20) {
      add(PowerUp(position: pos));
    }
  }

  void spawnExplosion(Vector2 pos) {
    add(Explosion(position: pos));
  }
}

class Starfield extends PositionComponent with HasGameRef<PlaneShooterGame> {
  final List<Vector2> stars = [];
  final double speed = 100;
  final Random random = Random();

  @override
  Future<void> onLoad() async {
    for (int i = 0; i < 50; i++) {
      stars.add(Vector2(random.nextDouble() * gameRef.size.x, random.nextDouble() * gameRef.size.y));
    }
  }

  @override
  void update(double dt) {
    for (var star in stars) {
      star.y += speed * dt;
      if (star.y > gameRef.size.y) {
        star.y = 0;
        star.x = random.nextDouble() * gameRef.size.x;
      }
    }
  }

  @override
  void render(Canvas canvas) {
    final paint = Paint()..color = Colors.white.withOpacity(0.5);
    for (var star in stars) {
      canvas.drawCircle(Offset(star.x, star.y), 1.5, paint);
    }
  }
}
