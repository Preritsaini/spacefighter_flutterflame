class ShipModel {
  final String id;
  final String name;
  final String spritePath;
  final int maxHealth;
  final double speed;
  final double fireRate;
  final int price;
  final String weaponType;
  final String description;

  const ShipModel({
    required this.id,
    required this.name,
    required this.spritePath,
    required this.maxHealth,
    required this.speed,
    this.fireRate = 0.3,
    required this.price,
    required this.weaponType,
    required this.description,
  });
}

class ShipRegistry {
  static const List<ShipModel> ships = [
    ShipModel(
      id: 'ship_01',
      name: 'Vanguard MK-I',
      spritePath: 'ship_01.png',
      maxHealth: 100,
      speed: 250.0,
      price: 0, // Default unlocked ship
      weaponType: 'standard',
      description: 'A balanced fighter. Jack of all trades, master of none.',
    ),
    ShipModel(
      id: 'ship_02',
      name: 'Crimson Interceptor',
      spritePath: 'ship_02.png',
      maxHealth: 80,
      speed: 350.0,
      price: 50,
      weaponType: 'rapid', // Shoots faster
      description: 'Extremely fast and nimble, but fragile.',
    ),
    ShipModel(
      id: 'ship_03',
      name: 'Goliath Gunship',
      spritePath: 'ship_03.png',
      maxHealth: 250,
      speed: 150.0,
      price: 150,
      weaponType: 'cannon', // Slow but high damage
      description: 'Heavy armor and massive payload. Built to take a beating.',
    ),
    ShipModel(
      id: 'ship_04',
      name: 'Phantom SR-7',
      spritePath: 'ship_04.png',
      maxHealth: 90,
      speed: 300.0,
      price: 300,
      weaponType: 'spread', // Fires 3 shots in an arc
      description: 'Stealth geometry. Excels at crowd control.',
    ),
    ShipModel(
      id: 'ship_05',
      name: 'Xeno Swarm',
      spritePath: 'ship_05.png',
      maxHealth: 120,
      speed: 280.0,
      price: 500,
      weaponType: 'plasma', // Bypasses some enemy armor
      description: 'Unknown biorganic technology recovered from deep space.',
    ),
    ShipModel(
      id: 'ship_06',
      name: 'Arcade Classic',
      spritePath: 'ship_06.png',
      maxHealth: 100,
      speed: 250.0,
      price: 750,
      weaponType: 'retro', // 8-bit sound and blocky bullets
      description: 'A nostalgic blast from the past.',
    ),
    ShipModel(
      id: 'ship_07',
      name: 'Twin-Fuselage Bruiser',
      spritePath: 'ship_07.png',
      maxHealth: 200,
      speed: 180.0,
      price: 1000,
      weaponType: 'twin_cannon', // Shoots two parallel heavy lasers
      description: 'Double the hull, double the firepower.',
    ),
    ShipModel(
      id: 'ship_08',
      name: 'Silver Saucer',
      spritePath: 'ship_08.png',
      maxHealth: 150,
      speed: 400.0,
      price: 1500,
      weaponType: 'omni_laser', // Rotating laser beam
      description: 'Unmatched agility and blinding speed.',
    ),
    ShipModel(
      id: 'ship_09',
      name: 'Needle Sniper',
      spritePath: 'ship_09.png',
      maxHealth: 75,
      speed: 320.0,
      price: 2500,
      weaponType: 'railgun', // Instant hit, piercing laser
      description: 'Fragile chassis housing a devastating long-range weapon.',
    ),
    ShipModel(
      id: 'ship_10',
      name: 'Crimson Dreadnought',
      spritePath: 'ship_10.png',
      maxHealth: 400,
      speed: 120.0,
      price: 5000,
      weaponType: 'death_ray', // Massive sustained beam
      description: 'The ultimate weapon. Slow, but nearly indestructible.',
    ),
  ];

  static ShipModel getShipById(String id) {
    return ships.firstWhere((s) => s.id == id, orElse: () => ships.first);
  }
}
