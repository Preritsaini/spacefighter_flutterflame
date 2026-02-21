import 'package:flutter/material.dart';
import 'package:flame/game.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math';
import 'dart:ui' as ui;
import '../game/plane_shooter_game.dart';
import 'leaderboard.dart';
import 'hangar_screen.dart';
import 'settings.dart'; // Added import

class MainMenuScreen extends StatefulWidget {
  const MainMenuScreen({super.key});

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

class _MainMenuScreenState extends State<MainMenuScreen> with SingleTickerProviderStateMixin {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  
  bool _isLoading = true;
  bool _isSignUp = false; // Toggle between Login and Sign Up mode
  User? _currentUser;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _checkAuthState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  Future<void> _checkAuthState() async {
    FirebaseAuth.instance.authStateChanges().listen((User? user) async {
      if (!mounted) return;
      setState(() {
        _currentUser = user;
        _isLoading = true; // Briefly load while fetching name
      });
      
      if (user != null) {
        try {
          final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
          if (doc.exists && doc.data()!.containsKey('displayName')) {
            _nameController.text = doc.data()!['displayName'];
          }
        } catch (e) {
          debugPrint("Failed to fetch user data: $e");
        }
      }
      
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    });
  }

  Future<void> _submitAuth() async {
    final email = _emailController.text.trim();
    final pass = _passwordController.text.trim();
    
    if (email.isEmpty || pass.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter Email and Password')));
      return;
    }

    setState(() => _isLoading = true);

    try {
      if (_isSignUp) {
        await FirebaseAuth.instance.createUserWithEmailAndPassword(email: email, password: pass);
      } else {
        await FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: pass);
      }
      // authStateChanges listener will trigger and clear _isLoading
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message ?? 'Authentication Failed'), backgroundColor: Colors.red));
        setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('System Error: Please fully restart the app. ($e)'), backgroundColor: Colors.red));
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    _emailController.clear();
    _passwordController.clear();
    _nameController.clear();
  }

  Future<void> _saveNameAndPlay() async {
    final name = _nameController.text.trim();
    if (name.isEmpty || _currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a Nickname!', style: TextStyle(color: Colors.white)),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await FirebaseFirestore.instance.collection('users').doc(_currentUser!.uid).set({
        'displayName': name,
        'lastLogin': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      
      if (mounted) {
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) => const GameScreen(),
            transitionsBuilder: (context, animation, secondaryAnimation, child) {
              return FadeTransition(opacity: animation, child: child);
            },
          )
        );
      }
    } catch (e) {
      debugPrint("Failed to save user: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF07071A), // Deeper space blue
      body: Stack(
        children: [
          // Animated Starfield Background
          const MenuBackground(),
          
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Glowing Title
                    const Text(
                      'STELLAR',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 60,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 12.0,
                        shadows: [
                          Shadow(color: Colors.cyanAccent, blurRadius: 20),
                          Shadow(color: Colors.blueAccent, blurRadius: 40),
                        ],
                      ),
                    ),
                    const Text(
                      'JET',
                      style: TextStyle(
                        color: Colors.cyanAccent,
                        fontSize: 60,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 12.0,
                        shadows: [
                          Shadow(color: Colors.blueAccent, blurRadius: 30),
                        ],
                      ),
                    ),
                    const SizedBox(height: 60),

                    if (_isLoading)
                      const CircularProgressIndicator(color: Colors.cyanAccent)
                    else if (_currentUser == null) ...[
                      // --- LOGGED OUT STATE ---
                      _buildGlassInput(_emailController, 'EMAIL', false),
                      const SizedBox(height: 20),
                      _buildGlassInput(_passwordController, 'PASSWORD', true),
                      const SizedBox(height: 30),
                      
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blueAccent,
                          padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 15),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                        ),
                        onPressed: _submitAuth,
                        child: Text(_isSignUp ? 'REGISTER' : 'LOGIN', style: const TextStyle(fontSize: 20, color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: () => setState(() => _isSignUp = !_isSignUp),
                        child: Text(
                          _isSignUp ? 'Already have an account? Login' : 'Need an account? Sign Up', 
                          style: const TextStyle(color: Colors.white70)
                        ),
                      ),
                    ] else ...[
                      // --- LOGGED IN STATE ---
                      // Total Lifetime Coins display
                      StreamBuilder<DocumentSnapshot>(
                        stream: FirebaseFirestore.instance.collection('users').doc(_currentUser!.uid).snapshots(),
                        builder: (context, snapshot) {
                          int totalCoins = 0;
                          if (snapshot.hasData && snapshot.data!.exists && snapshot.data!.data() != null) {
                            final data = snapshot.data!.data() as Map<String, dynamic>;
                            totalCoins = data['coins'] ?? 0;
                          }
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.5)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.monetization_on, color: Colors.amberAccent),
                                const SizedBox(width: 10),
                                Text(
                                  '$totalCoins',
                                  style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 2),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 20),
                      Text("Signed in as ${_currentUser!.email}", style: const TextStyle(color: Colors.greenAccent, fontSize: 14)),
                      const SizedBox(height: 20),
                      
                      _buildGlassInput(_nameController, 'ENTER NICKNAME', false),
                      const SizedBox(height: 40),

                      // Animated Glowing Play Button
                      AnimatedBuilder(
                        animation: _pulseController,
                        builder: (context, child) {
                          return Container(
                            height: 65,
                            width: 250,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(35),
                              gradient: const LinearGradient(
                                colors: [Colors.cyanAccent, Colors.blueAccent],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.cyanAccent.withValues(alpha: 0.3 + (_pulseController.value * 0.4)),
                                  blurRadius: 20 + (_pulseController.value * 15),
                                  spreadRadius: 2 + (_pulseController.value * 3),
                                ),
                              ],
                            ),
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(35)),
                              ),
                              onPressed: _saveNameAndPlay,
                              child: const Text('ENGAGE', 
                                style: TextStyle(
                                  fontSize: 24, 
                                  fontWeight: FontWeight.w900, 
                                  color: Color(0xFF07071A),
                                  letterSpacing: 4,
                                )
                              ),
                            ),
                          );
                        }
                      ),
                      const SizedBox(height: 30),

                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 15,
                        runSpacing: 15,
                        children: [
                          TextButton.icon(
                            icon: const Icon(Icons.rocket_launch, color: Colors.cyanAccent),
                            label: const Text('HANGAR', style: TextStyle(fontSize: 14, color: Colors.white, letterSpacing: 1, fontWeight: FontWeight.bold)),
                            style: TextButton.styleFrom(
                              backgroundColor: Colors.white.withValues(alpha: 0.1),
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Colors.cyanAccent))
                            ),
                            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HangarScreen())),
                          ),
                          TextButton.icon(
                            icon: const Icon(Icons.leaderboard, color: Colors.amber),
                            label: const Text('LEADERBOARD', style: TextStyle(fontSize: 14, color: Colors.white70, letterSpacing: 1)),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Colors.white24))
                            ),
                            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LeaderboardScreen())),
                          ),
                          TextButton.icon(
                            icon: const Icon(Icons.settings, color: Colors.grey),
                            label: const Text('SETTINGS', style: TextStyle(fontSize: 14, color: Colors.white70, letterSpacing: 1)),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Colors.white24))
                            ),
                            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
                          ),
                          TextButton.icon(
                            icon: const Icon(Icons.logout, color: Colors.redAccent),
                            label: const Text('LOGOUT', style: TextStyle(fontSize: 14, color: Colors.redAccent, letterSpacing: 1)),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Colors.redAccent))
                            ),
                            onPressed: _logout,
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGlassInput(TextEditingController controller, String hint, bool isPassword) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
            ),
            child: TextField(
              controller: controller,
              obscureText: isPassword,
              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: const TextStyle(color: Colors.white38, fontSize: 16, letterSpacing: 2),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 20),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Background animation classes
class MenuBackground extends StatefulWidget {
  const MenuBackground({super.key});
  @override
  State<MenuBackground> createState() => _MenuBackgroundState();
}

class _MenuBackgroundState extends State<MenuBackground> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final List<Star> stars = List.generate(150, (index) => Star());

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 50))..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return CustomPaint(
          painter: StarPainter(stars, _controller.value),
          size: Size.infinite,
        );
      },
    );
  }
}

class Star {
  double x = Random().nextDouble();
  double y = Random().nextDouble();
  double speed = Random().nextDouble() * 0.8 + 0.2;
  double size = Random().nextDouble() * 2.5 + 0.5;
}

class StarPainter extends CustomPainter {
  final List<Star> stars;
  final double animationValue;

  StarPainter(this.stars, this.animationValue);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white;
    for (var star in stars) {
      double currentY = (star.y + animationValue * star.speed) % 1.0;
      paint.color = Colors.white.withValues(alpha: 0.2 + (0.6 * star.speed));
      canvas.drawCircle(Offset(star.x * size.width, currentY * size.height), star.size, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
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
                  color: Colors.black.withValues(alpha: 0.8),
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

