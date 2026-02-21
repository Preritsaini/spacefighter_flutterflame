import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flame_audio/flame_audio.dart'; // New import
import 'package:shared_preferences/shared_preferences.dart'; // New import
import 'firebase_options.dart';
import 'screens/main_menu.dart';

// New AppConfig class
class AppConfig {
  static bool sfxEnabled = true;
  static bool bgmEnabled = true;

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    sfxEnabled = prefs.getBool('sfxEnabled') ?? true;
    bgmEnabled = prefs.getBool('bgmEnabled') ?? true;
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase failed to initialize (needs full re-build): \$e');
  }
  
  // Load AppConfig settings
  await AppConfig.load(); // New call
  // Initialize FlameAudio for background music
  FlameAudio.bgm.initialize(); // New call

  // Lock orientation to portrait for a vertical scrolling shooter
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  
  // Fullscreen
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  runApp(
    MaterialApp(
      title: 'Stellar Jet',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0F0F29),
      ),
      home: const MainMenuScreen(),
    ),
  );
}
