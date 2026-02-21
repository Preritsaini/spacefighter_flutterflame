import 'package:flame/game.dart';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math';

import '../components/player.dart';
import '../components/enemy.dart';
import '../components/powerup.dart';
import '../components/explosion.dart';
import '../components/hud.dart';
import '../components/boss.dart';
import '../components/coin.dart';
import '../models/ship_model.dart';
import '../components/floating_text.dart';
import '../main.dart'; // Add AppConfig import

class PlaneShooterGame extends FlameGame with PanDetector, HasCollisionDetection {
  late Player player;
  late HUD hud;
  int score = 0;
  int sessionCoins = 0;
  bool isGameOver = false;
  double gameTime = 0.0;
  late Timer enemySpawner;

  int currentLevel = 1;
  int nextLevelScore = 1000;
  bool isBossActive = false;  
  @override
  Color backgroundColor() => const Color(0xFF0F0F29);

  @override
  Future<void> onLoad() async {
    try {
      await images.loadAll([
        'enemy.png',
        'shooter_enemy.png',
        'boss.png',
        'bullet.png',
        'boss_bullet.png',
        'powerup.png',
      ]);

      await FlameAudio.audioCache.loadAll([
        'bgm.wav',
        'explosion.wav',
        'laser.wav',
        'powerup.wav',
        'shield.wav'
      ]);
      FlameAudio.bgm.initialize();
      // Start BGM
      if (AppConfig.bgmEnabled && !FlameAudio.bgm.isPlaying) {
        FlameAudio.bgm.play('bgm.wav', volume: 0.3);
      }

      add(Starfield());

      // Read selected ship ID from user stream or default
      String selectedId = 'ship_01';
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
        if (doc.exists && doc.data() != null && doc.data()!.containsKey('selectedShipId')) {
          selectedId = doc.data()!['selectedShipId'];
        }
      }

      final shipModel = ShipRegistry.getShipById(selectedId);
      player = Player(shipData: shipModel);
      add(player);

      hud = HUD();
      add(hud);

      _setupEnemySpawner();
    } catch (e) {
      debugPrint('Error in PlaneShooterGame.onLoad: $e');
    }
  }

  double shakeTimer = 0.0;

  void shakeScreen() {
    shakeTimer = 0.3;
  }

  @override
  void render(Canvas canvas) {
    if (shakeTimer > 0) {
      canvas.save();
      canvas.translate((Random().nextDouble() - 0.5) * 20, (Random().nextDouble() - 0.5) * 20);
      super.render(canvas);
      canvas.restore();
    } else {
      super.render(canvas);
    }
  }

  @override
  void update(double dt) {
    if (paused) return;
    super.update(dt);
    gameTime += dt;
    if (shakeTimer > 0) {
      shakeTimer -= dt;
    }

    if (!isGameOver && !isBossActive) {
      enemySpawner.update(dt);
      
      // Check for Boss trigger
      if (score >= nextLevelScore) {
        _spawnBoss();
      }
    }
    
    // Debug info every second
    if (gameTime % 1.0 < dt) {
        debugPrint('GAME Tick. Level: $currentLevel, Score: $score, BossActive: $isBossActive');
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
    hud.updateScore(score);
  }

  void spawnFloatingText(String text, Vector2 position, {Color color = Colors.white}) {
    add(FloatingText(text: text, position: position, color: color));
  }

  void collectCoin() {
    sessionCoins++;
    hud.updateCoins(sessionCoins);
  }

  void gameOver() {
    if (isGameOver) return; // Prevent double-triggering
    
    isGameOver = true;
    pauseEngine();
    
    // Submit score to Firebase
    _submitScore();

    overlays.add('GameOver');
  }

  Future<void> _submitScore() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null && score > 0) {
        // Fetch display name from users collection
        final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
        final String displayName = userDoc.data()?['displayName'] ?? 'Unknown Pilot';

        final leaderboardRef = FirebaseFirestore.instance.collection('leaderboard').doc(user.uid);
        final leaderboardDoc = await leaderboardRef.get();

        int currentHighScore = 0;
        if (leaderboardDoc.exists) {
          currentHighScore = leaderboardDoc.data()?['score'] ?? 0;
        }

        if (score > currentHighScore) {
          await leaderboardRef.set({
            'uid': user.uid,
            'displayName': displayName,
            'score': score,
            'timestamp': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
          debugPrint('New high score submitted successfully!');
        } else {
          debugPrint('Score did not beat current high score of $currentHighScore.');
        }

        // Add coins to user profile
        if (sessionCoins > 0) {
          await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
            'coins': FieldValue.increment(sessionCoins),
          }, SetOptions(merge: true));
          debugPrint('Saved $sessionCoins coins!');
        }
      }
    } catch (e) {
      debugPrint('Failed to submit score: $e');
    }
  }

  void reset() {
    isGameOver = false;
    score = 0;
    sessionCoins = 0;
    
    children.whereType<Enemy>().forEach((enemy) => enemy.removeFromParent());
    children.whereType<PowerUp>().forEach((pu) => pu.removeFromParent());
    children.whereType<Explosion>().forEach((ex) => ex.removeFromParent());
    children.whereType<Coin>().forEach((coin) => coin.removeFromParent());
    
    player.removeFromParent();
    player = Player(shipData: player.shipData);
    add(player);
    
    currentLevel = 1;
    nextLevelScore = 1000;
    isBossActive = false;
    
    hud.updateScore(score);
    hud.updateCoins(sessionCoins);
    
    _setupEnemySpawner();
    
    resumeEngine();
  }

  void spawnPowerUp(Vector2 pos) {
    if (Random().nextDouble() < 0.20) {
      double r = Random().nextDouble();
      PowerUpType type = PowerUpType.weapon;
      if (r < 0.1) {
        type = PowerUpType.nuke; // 10% chance if a powerup spawns
      } else if (r < 0.3) {
        type = PowerUpType.shield; // 20%
      } else if (r < 0.6) {
        type = PowerUpType.magnet; // 30%
      }
      
      add(PowerUp(position: pos, type: type));
    }
  }

  void spawnCoin(Vector2 pos) {
    add(Coin(position: pos));
  }

  void spawnExplosion(Vector2 pos) {
    if (AppConfig.sfxEnabled) {
      FlameAudio.play('explosion.wav', volume: 0.6);
    }
    add(Explosion(position: pos));
  }

  void _setupEnemySpawner() {
      // Faster spawns on higher levels
      double spawnRate = max(0.4, 1.2 - (0.15 * (currentLevel - 1)));
      
      enemySpawner = Timer(spawnRate, onTick: () {
        if (isGameOver || isBossActive) return;
        double randomX = Random().nextDouble() * (size.x - 80) + 40; 
        
        List<Enemy Function(Vector2)> pool = [
          (p) => Enemy(position: p)..speed=min(300.0, 100.0 + (20 * currentLevel)),
        ];

        if (score > 100 || currentLevel > 1) {
          pool.add((p) => ShooterEnemy(position: p)..speed=min(150.0, 40.0 + (10 * currentLevel)));
          pool.add((p) => DiagonalEnemy(position: p)..speed=min(150.0, 90.0 + (10 * currentLevel)));
        }
        if (score > 200 || currentLevel > 1) {
          pool.add((p) => ChaserEnemy(position: p));
        }
        if (score > 500 || currentLevel > 1) {
          pool.add((p) => ZigZaggerEnemy(position: p));
          pool.add((p) => DasherEnemy(position: p));
        }
        if (score > 1500 || currentLevel > 2) {
          pool.add((p) => SwooperEnemy(position: p));
          pool.add((p) => TankEnemy(position: p));
        }
        if (score > 2500 || currentLevel > 3) {
          pool.add((p) => SineShooterEnemy(position: p));
          pool.add((p) => TeleportEnemy(position: p));
        }

        Enemy selectedEnemy = pool[Random().nextInt(pool.length)](Vector2(randomX, -50));
        add(selectedEnemy);
      }, repeat: true);
      enemySpawner.start();
  }

  void _spawnBoss() {
      isBossActive = true;
      enemySpawner.stop(); // Stop normal enemies
      
      // Removed the synchronous sweep of children to avoid O(N) hitches on spawn.
      // Existing enemies will naturally fly off the screen and be garbage collected.
      
      add(BossEnemy(position: Vector2(size.x / 2, -150)));
  }

  void onBossDefeated() {
      currentLevel++;
      nextLevelScore = currentLevel * 1000;
      isBossActive = false;
      
      // Re-initialize spawner with new, harder difficulty curve
      _setupEnemySpawner();
  }
}

class Starfield extends PositionComponent with HasGameRef<PlaneShooterGame> {
  final List<StarLayer> layers = [];
  final Random random = Random();

  @override
  Future<void> onLoad() async {
    // Background layer (slow, small, dim)
    layers.add(StarLayer(gameRef, count: 50, speed: 20, size: 1.0, alpha: 0.3));
    // Mid layer (medium)
    layers.add(StarLayer(gameRef, count: 30, speed: 50, size: 1.5, alpha: 0.6));
    // Foreground layer (fast, large, bright)
    layers.add(StarLayer(gameRef, count: 10, speed: 120, size: 2.5, alpha: 1.0));
  }

  @override
  void update(double dt) {
    for (var layer in layers) {
      layer.update(dt);
    }
  }

  @override
  void render(Canvas canvas) {
    for (var layer in layers) {
      layer.render(canvas);
    }
  }
}

class StarLayer {
  final List<Vector2> stars = [];
  final PlaneShooterGame gameRef;
  final double speed;
  final double size;
  final double alpha;
  final Random random = Random();
  final Paint paint;

  StarLayer(this.gameRef, {required int count, required this.speed, required this.size, required this.alpha}) 
    : paint = Paint()..color = Colors.white.withValues(alpha: alpha) {
    for (int i = 0; i < count; i++) {
      stars.add(Vector2(random.nextDouble() * gameRef.size.x, random.nextDouble() * gameRef.size.y));
    }
  }

  void update(double dt) {
    for (var star in stars) {
      star.y += speed * dt;
      if (star.y > gameRef.size.y) {
        star.y = 0;
        star.x = random.nextDouble() * gameRef.size.x;
      }
    }
  }

  void render(Canvas canvas) {
    for (var star in stars) {
      canvas.drawCircle(Offset(star.x, star.y), size, paint);
    }
  }
}
