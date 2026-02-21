import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'dart:math';
import '../game/plane_shooter_game.dart';

class Explosion extends SpriteComponent with HasGameRef<PlaneShooterGame> {
  double lifeTimer = 0;
  final double maxLife = 0.5; // Half second duration

  Explosion({required Vector2 position}) : super(position: position);

  @override
  Future<void> onLoad() async {
    sprite = await gameRef.loadSprite('explosion.png');
    size = Vector2(50, 50);
    anchor = Anchor.center;
  }

  @override
  void update(double dt) {
    super.update(dt);
    lifeTimer += dt;
    
    if (lifeTimer >= maxLife) {
      removeFromParent();
      return;
    }

    // Scale up and fade out
    double progress = lifeTimer / maxLife;
    size = Vector2(50 + (progress * 50), 50 + (progress * 50));
    paint.color = paint.color.withValues(alpha: 1.0 - progress);
  }
}
