import 'package:flame/components.dart';
import 'package:flutter/material.dart';

class FloatingText extends PositionComponent {
  final String text;
  final Color color;
  final double duration;
  double _timeElapsed = 0.0;
  late TextPainter _textPainter;

  FloatingText({
    required this.text,
    required Vector2 position,
    this.color = Colors.white,
    this.duration = 1.0,
  }) : super(position: position) {
    _initTextPainter();
  }

  void _initTextPainter() {
    _textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: 20,
          fontWeight: FontWeight.bold,
          shadows: const [
            Shadow(color: Colors.black, blurRadius: 4),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    _textPainter.layout();
  }

  @override
  void update(double dt) {
    super.update(dt);
    _timeElapsed += dt;

    // Float upwards
    position.y -= 50 * dt;

    if (_timeElapsed >= duration) {
      removeFromParent();
    } else {
      // Fade out
      final alpha = (1.0 - (_timeElapsed / duration)).clamp(0.0, 1.0);
      _textPainter.text = TextSpan(
        text: text,
        style: TextStyle(
          color: color.withValues(alpha: alpha),
          fontSize: 20,
          fontWeight: FontWeight.bold,
          shadows: [
            Shadow(color: Colors.black.withValues(alpha: alpha), blurRadius: 4),
          ],
        ),
      );
      _textPainter.layout();
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    _textPainter.paint(canvas, Offset(-_textPainter.width / 2, -_textPainter.height / 2));
  }
}
