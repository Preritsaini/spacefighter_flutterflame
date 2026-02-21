import 'package:flutter/material.dart';
import 'package:flame/game.dart';
import '../game/plane_shooter_game.dart';

class MainMenuScreen extends StatelessWidget {
  const MainMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F29),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'STELLAR JET',
              style: TextStyle(
                color: Colors.white,
                fontSize: 48,
                fontWeight: FontWeight.bold,
                letterSpacing: 4.0,
              ),
            ),
            const SizedBox(height: 50),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blueAccent,
                padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 20),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => const GameScreen()),
                );
              },
              child: const Text('START GAME', style: TextStyle(fontSize: 24, color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}

class GameScreen extends StatelessWidget {
  const GameScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GameWidget<PlaneShooterGame>.controlled(
        gameFactory: PlaneShooterGame.new,
        overlayBuilderMap: {
          'GameOver': (BuildContext context, PlaneShooterGame game) {
            return Center(
              child: Container(
                padding: const EdgeInsets.all(40),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.8),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.blueAccent, width: 2),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'MISSION FAILED', 
                      style: TextStyle(color: Colors.redAccent, fontSize: 32, fontWeight: FontWeight.bold)
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Score: ${game.score}', 
                      style: const TextStyle(color: Colors.yellowAccent, fontSize: 36, fontWeight: FontWeight.bold)
                    ),
                    const SizedBox(height: 40),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueAccent,
                        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                      ),
                      onPressed: () {
                        game.overlays.remove('GameOver');
                        game.reset();
                      },
                      child: const Text('TRY AGAIN', style: TextStyle(fontSize: 20, color: Colors.white)),
                    ),
                    const SizedBox(height: 20),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(builder: (_) => const MainMenuScreen()),
                        );
                      },
                      child: const Text('MAIN MENU', style: TextStyle(fontSize: 18, color: Colors.white70)),
                    )
                  ],
                ),
              ),
            );
          },
        },
      ),
    );
  }
}
