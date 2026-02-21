import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/ship_model.dart';
import 'main_menu.dart'; // For MenuBackground animation

class HangarScreen extends StatefulWidget {
  const HangarScreen({super.key});

  @override
  State<HangarScreen> createState() => _HangarScreenState();
}

class _HangarScreenState extends State<HangarScreen> {
  final PageController _pageController = PageController(viewportFraction: 0.8);
  int _currentIndex = 0;
  
  List<String> _unlockedShips = ['ship_01'];
  String _selectedShipId = 'ship_01';
  int _userCoins = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  Future<void> _fetchUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      if (doc.exists && doc.data() != null) {
        setState(() {
          final data = doc.data()!;
          _userCoins = data['coins'] ?? 0;
          
          if (data.containsKey('unlockedShips')) {
            _unlockedShips = List<String>.from(data['unlockedShips']);
          }
          if (data.containsKey('selectedShipId')) {
            _selectedShipId = data['selectedShipId'];
            
            // Auto scroll to their selected ship
            final selectedIndex = ShipRegistry.ships.indexWhere((s) => s.id == _selectedShipId);
            if (selectedIndex != -1) {
              _currentIndex = selectedIndex;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (_pageController.hasClients) {
                  _pageController.jumpToPage(selectedIndex);
                }
              });
            }
          }
        });
      }
    }
    setState(() => _isLoading = false);
  }

  Future<void> _purchaseShip(ShipModel ship) async {
    if (_userCoins >= ship.price) {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        setState(() => _isLoading = true);
        try {
          await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
            'coins': FieldValue.increment(-ship.price),
            'unlockedShips': FieldValue.arrayUnion([ship.id]),
            'selectedShipId': ship.id, // Auto equip
          });
          
          setState(() {
            _userCoins -= ship.price;
            _unlockedShips.add(ship.id);
            _selectedShipId = ship.id;
          });
          
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('${ship.name} Acquired!'), backgroundColor: Colors.green),
            );
          }
        } catch (e) {
          debugPrint("Failed to purchase: \$e");
        }
        setState(() => _isLoading = false);
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Not enough coins!'), backgroundColor: Colors.redAccent),
      );
    }
  }

  Future<void> _selectShip(String id) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      setState(() => _isLoading = true);
      try {
        await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
          'selectedShipId': id,
        });
        setState(() {
          _selectedShipId = id;
        });
      } catch (e) {
        debugPrint("Failed to select: \$e");
      }
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFF07071A),
        body: Center(child: CircularProgressIndicator(color: Colors.cyanAccent)),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF07071A),
      appBar: AppBar(
        title: const Text('HANGAR', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 4)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 20, top: 10, bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 15),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.5)),
            ),
            child: Row(
              children: [
                const Icon(Icons.monetization_on, color: Colors.amberAccent, size: 20),
                const SizedBox(width: 5),
                Text('$_userCoins', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ],
            ),
          )
        ],
      ),
      body: Stack(
        children: [
          const MenuBackground(), // Reusing the animated stars
          
          PageView.builder(
            controller: _pageController,
            onPageChanged: (index) => setState(() => _currentIndex = index),
            itemCount: ShipRegistry.ships.length,
            itemBuilder: (context, index) {
              final ship = ShipRegistry.ships[index];
              final isUnlocked = _unlockedShips.contains(ship.id);
              final isSelected = _selectedShipId == ship.id;
              
              // 3D Carousel math
              final double value = _pageController.position.haveDimensions 
                  ? _pageController.page! - index 
                  : (_currentIndex == index ? 0.0 : 1.0);
              final double scale = (1 - (value.abs() * 0.2)).clamp(0.8, 1.0);
              final double opacity = (1 - (value.abs() * 0.5)).clamp(0.4, 1.0);

              return Transform.scale(
                scale: scale,
                child: Opacity(
                  opacity: opacity,
                  child: _buildShipCard(ship, isUnlocked, isSelected),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildShipCard(ShipModel ship, bool isUnlocked, bool isSelected) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 40),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            decoration: BoxDecoration(
              color: isSelected 
                  ? Colors.cyanAccent.withValues(alpha: 0.1) 
                  : Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: isSelected 
                    ? Colors.cyanAccent 
                    : Colors.white.withValues(alpha: 0.1),
                width: isSelected ? 3 : 1,
              ),
            ),
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Text(
                  ship.name,
                  style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                
                // Ship Sprite Preview
                Container(
                  height: 200,
                  width: 200,
                  decoration: BoxDecoration(
                    color: Colors.black45,
                    shape: BoxShape.circle,
                    boxShadow: [
                      if (isSelected)
                        BoxShadow(color: Colors.cyanAccent.withValues(alpha: 0.3), blurRadius: 20, spreadRadius: 5)
                    ]
                  ),
                  child: Center(
                    child: ColorFiltered(
                      colorFilter: isUnlocked 
                          ? const ColorFilter.mode(Colors.transparent, BlendMode.multiply)
                          : const ColorFilter.mode(Colors.black, BlendMode.srcIn), // Silhouette if locked
                      child: Image.asset(
                        'assets/images/${ship.spritePath}',
                        cacheHeight: 200, // Optimize
                      ),
                    ),
                  ),
                ),

                Text(
                  ship.description,
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                  textAlign: TextAlign.center,
                ),

                // Stats
                Column(
                  children: [
                    _buildStatRow('Health', ship.maxHealth / 500, Colors.redAccent),
                    const SizedBox(height: 10),
                    _buildStatRow('Speed', ship.speed / 500, Colors.blueAccent),
                    const SizedBox(height: 10),
                    Text('Weapon: ${ship.weaponType.toUpperCase()}', style: const TextStyle(color: Colors.deepPurpleAccent, fontWeight: FontWeight.bold)),
                  ],
                ),

                // Action Button
                if (!isUnlocked)
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.amber.shade700,
                      padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                    icon: const Icon(Icons.shopping_cart, color: Colors.white),
                    label: Text('BUY FOR ${ship.price}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                    onPressed: () => _purchaseShip(ship),
                  )
                else if (!isSelected)
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white24,
                      padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 15),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                    onPressed: () => _selectShip(ship.id),
                    child: const Text('SELECT', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                  )
                else
                  const Chip(
                    backgroundColor: Colors.cyanAccent,
                    label: Text('EQUIPPED', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                  )
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatRow(String label, double fill, Color color) {
    return Row(
      children: [
        SizedBox(width: 60, child: Text(label, style: const TextStyle(color: Colors.white54, fontSize: 12))),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: LinearProgressIndicator(
              value: fill,
              backgroundColor: Colors.white10,
              valueColor: AlwaysStoppedAnimation<Color>(color),
              minHeight: 8,
            ),
          ),
        ),
      ],
    );
  }
}
