import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../game/plane_shooter_game.dart';

class HUD extends PositionComponent with HasGameRef<PlaneShooterGame> {
  late TextComponent scoreText;
  late TextComponent levelText;
  late TextComponent coinsText; // Added
  int currentScore = 0; // Added
  int currentCoins = 0; // Added
  
  @override
  Future<void> onLoad() async {
    position = Vector2.zero();
    // Default size, will be updated in onGameResize
    size = Vector2(400, 80);

    scoreText = TextComponent(
      text: 'Score: 0', // Modified
      position: Vector2(20, 20), // Modified
      textRenderer: TextPaint( // Modified style
        style: const TextStyle(
          color: Colors.white,
          fontSize: 24,
          fontFamily: 'Courier',
          fontWeight: FontWeight.bold,
        ),
      ),
    );
    add(scoreText);

    coinsText = TextComponent( // Added
      text: 'Coins: 0',
      position: Vector2(gameRef.size.x - 20, 20),
      anchor: Anchor.topRight,
      textRenderer: TextPaint(
        style: const TextStyle(
          color: Colors.amberAccent,
          fontSize: 24,
          fontFamily: 'Courier',
          fontWeight: FontWeight.bold,
          shadows: [Shadow(color: Colors.black, blurRadius: 4)],
        ),
      ),
    );
    add(coinsText);

    levelText = TextComponent(
      text: 'LEVEL 1',
      position: Vector2(size.x / 2, 10),
      textRenderer: TextPaint(style: const TextStyle(color: Colors.cyanAccent, fontSize: 16, fontWeight: FontWeight.bold)),
      anchor: Anchor.topCenter,
    );
    add(levelText);
  }

  @override
  void onGameResize(Vector2 gameSize) {
    super.onGameResize(gameSize);
    size = Vector2(gameSize.x, 80);
    if (scoreText.isMounted) {
      scoreText.position = Vector2(size.x / 2, 40);
    }
    if (levelText.isMounted) {
      levelText.position = Vector2(size.x / 2, 10);
    }
  }

  @override
  void render(Canvas canvas) {
    try {
      if (!gameRef.isMounted) return;

      // Health Bar Background
      final bgRect = Rect.fromLTWH(20, 40, size.x * 0.3, 20);
      canvas.drawRect(bgRect, Paint()..color = Colors.grey.shade900);
      
      // Health Bar Foreground
      double healthPercentage = 1.0;
      try {
        healthPercentage = gameRef.player.currentHealth / gameRef.player.maxHealth;
      } catch (_) {}
      
      final fgRect = Rect.fromLTWH(20, 40, (size.x * 0.3) * healthPercentage, 20);
      
      Color healthColor = Colors.greenAccent;
      if (healthPercentage < 0.5) healthColor = Colors.orangeAccent;
      if (healthPercentage < 0.2) healthColor = Colors.redAccent;
      
      canvas.drawRect(fgRect, Paint()..color = healthColor);
      
      // Health Bar Border
      canvas.drawRect(bgRect, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 2);
      
      int weaponLevel = 1;
      try { weaponLevel = gameRef.player.weaponLevel; } catch (_) {}
      
      // Weapon Level UI
      final textPainter = TextPainter(
        text: TextSpan(
          text: 'LVL $weaponLevel',
          style: const TextStyle(color: Colors.cyanAccent, fontSize: 16, fontWeight: FontWeight.bold)
        ),
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();
      textPainter.paint(canvas, Offset(size.x - textPainter.width - 20, 40));
      
      // Weapon Timer Bar
      if (weaponLevel > 1) {
          final pbarRectBg = Rect.fromLTWH(size.x - 120, 65, 100, 8);
          canvas.drawRect(pbarRectBg, Paint()..color = Colors.grey.shade900);
          
          double progress = 0.0;
          try { progress = gameRef.player.powerupProgress; } catch (_) {}
          
          final pbarRectFg = Rect.fromLTWH(size.x - 120, 65, 100 * (1.0 - progress), 8);
          canvas.drawRect(pbarRectFg, Paint()..color = Colors.yellowAccent);
          canvas.drawRect(pbarRectBg, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 1);
      }
    } catch (e) {
      // Catch layout errors
    }
  }

  void updateScore(int newScore) {
    currentScore = newScore;
    scoreText.text = 'Score: $currentScore';
  }

  void updateCoins(int newCoins) {
    currentCoins = newCoins;
    coinsText.text = 'Coins: $currentCoins';
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (gameRef.isBossActive) {
      levelText.text = 'WARNING: BOSS INCOMING';
      levelText.textRenderer = TextPaint(style: const TextStyle(color: Colors.redAccent, fontSize: 18, fontWeight: FontWeight.bold));
    } else {
      levelText.text = 'LEVEL ${gameRef.currentLevel}';
      levelText.textRenderer = TextPaint(style: const TextStyle(color: Colors.cyanAccent, fontSize: 16, fontWeight: FontWeight.bold));
    }
  }
}
