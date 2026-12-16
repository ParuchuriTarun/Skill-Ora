import 'package:flutter/material.dart';

class AvatarConfig {
  const AvatarConfig({
    this.bgTheme = 'ocean',
    this.skinIndex = 1,
    this.hairStyle = 'short',
    this.hairColorIndex = 0,
    this.shirtStyle = 'hoodie',
    this.shirtColorIndex = 0,
    this.capStyle = 'baseball',
    this.capColorIndex = 2,
    this.glassesStyle = 'shades',
    this.glassesColorIndex = 0,
  });

  final String bgTheme; // ocean, dubai, india, africa, space, forest
  final int skinIndex;
  final String hairStyle; // short, curly, spiky, long, buzz, none
  final int hairColorIndex;
  final String shirtStyle; // hoodie, tee, collar, kurta
  final int shirtColorIndex;
  final String capStyle; // none, baseball, beanie, keffiyeh, turban, crown
  final int capColorIndex;
  final String glassesStyle; // none, shades, round, square, aviator
  final int glassesColorIndex;

  static const bgThemes = [
    ('ocean', 'Ocean'),
    ('dubai', 'Dubai'),
    ('india', 'India'),
    ('africa', 'Africa'),
    ('space', 'Space'),
    ('forest', 'Forest'),
  ];

  static const skinTones = [
    Color(0xFFF6D2B8),
    Color(0xFFE39E80),
    Color(0xFFC97B56),
    Color(0xFFA55E3D),
    Color(0xFF7B432A),
    Color(0xFF532C1B),
  ];

  static const hairStyles = [
    ('short', 'Short'),
    ('curly', 'Curly'),
    ('spiky', 'Spiky'),
    ('long', 'Long'),
    ('buzz', 'Buzz'),
    ('none', 'Clean'),
  ];

  static const paletteColors = [
    Color(0xFF1E293B),
    Color(0xFF5C3D2E),
    Color(0xFF8B5CF6),
    Color(0xFF258BE6),
    Color(0xFFF59E0B),
    Color(0xFF10B981),
    Color(0xFFEF4444),
  ];

  static const shirtStyles = [
    ('hoodie', 'Hoodie'),
    ('tee', 'T-Shirt'),
    ('collar', 'Polo'),
    ('kurta', 'Kurta'),
  ];

  static const capStyles = [
    ('none', 'None'),
    ('baseball', 'Cap'),
    ('beanie', 'Beanie'),
    ('keffiyeh', 'Keffiyeh'),
    ('turban', 'Turban'),
    ('crown', 'Crown'),
  ];

  static const glassesStyles = [
    ('none', 'None'),
    ('shades', 'Shades'),
    ('round', 'Round'),
    ('square', 'Classic'),
    ('aviator', 'Aviator'),
  ];

  AvatarConfig copyWith({
    String? bgTheme,
    int? skinIndex,
    String? hairStyle,
    int? hairColorIndex,
    String? shirtStyle,
    int? shirtColorIndex,
    String? capStyle,
    int? capColorIndex,
    String? glassesStyle,
    int? glassesColorIndex,
  }) {
    return AvatarConfig(
      bgTheme: bgTheme ?? this.bgTheme,
      skinIndex: skinIndex ?? this.skinIndex,
      hairStyle: hairStyle ?? this.hairStyle,
      hairColorIndex: hairColorIndex ?? this.hairColorIndex,
      shirtStyle: shirtStyle ?? this.shirtStyle,
      shirtColorIndex: shirtColorIndex ?? this.shirtColorIndex,
      capStyle: capStyle ?? this.capStyle,
      capColorIndex: capColorIndex ?? this.capColorIndex,
      glassesStyle: glassesStyle ?? this.glassesStyle,
      glassesColorIndex: glassesColorIndex ?? this.glassesColorIndex,
    );
  }

  Map<String, dynamic> toMap() => {
        'bgTheme': bgTheme,
        'skinIndex': skinIndex,
        'hairStyle': hairStyle,
        'hairColorIndex': hairColorIndex,
        'shirtStyle': shirtStyle,
        'shirtColorIndex': shirtColorIndex,
        'capStyle': capStyle,
        'capColorIndex': capColorIndex,
        'glassesStyle': glassesStyle,
        'glassesColorIndex': glassesColorIndex,
      };

  factory AvatarConfig.fromMap(Map<String, dynamic>? m) {
    if (m == null) return const AvatarConfig();
    return AvatarConfig(
      bgTheme: (m['bgTheme'] as String?) ?? 'ocean',
      skinIndex: ((m['skinIndex'] as num?)?.toInt() ?? 1).clamp(0, 5),
      hairStyle: (m['hairStyle'] as String?) ?? 'short',
      hairColorIndex: ((m['hairColorIndex'] as num?)?.toInt() ?? 0).clamp(0, 6),
      shirtStyle: (m['shirtStyle'] as String?) ?? 'hoodie',
      shirtColorIndex:
          ((m['shirtColorIndex'] as num?)?.toInt() ?? 0).clamp(0, 6),
      capStyle: (m['capStyle'] as String?) ?? 'baseball',
      capColorIndex: ((m['capColorIndex'] as num?)?.toInt() ?? 2).clamp(0, 6),
      glassesStyle: (m['glassesStyle'] as String?) ?? 'shades',
      glassesColorIndex:
          ((m['glassesColorIndex'] as num?)?.toInt() ?? 0).clamp(0, 6),
    );
  }
}

class SplashyConfig {
  const SplashyConfig({
    this.colorKey = 'ocean',
    this.accessory = 'none',
    this.spoutEffect = 'droplets',
  });

  final String colorKey; // ocean, mint, coral, violet, gold, sunset
  final String accessory; // none, shades, cap, crown, scarf, headphones
  final String spoutEffect; // droplets, sparkles, hearts, stars

  static const colorOptions = [
    ('ocean', 'Ocean', Color(0xFF3B9CF4), Color(0xFF0A66C2)),
    ('mint', 'Mint', Color(0xFF2DD4BF), Color(0xFF0F766E)),
    ('coral', 'Coral', Color(0xFFFF7A6B), Color(0xFFE11D48)),
    ('violet', 'Violet', Color(0xFF9B7BFF), Color(0xFF6D28D9)),
    ('gold', 'Gold', Color(0xFFFBBF24), Color(0xFFD97706)),
    ('midnight', 'Ink', Color(0xFF475569), Color(0xFF1E293B)),
  ];

  static const accessories = [
    ('none', 'Classic'),
    ('shades', 'Shades'),
    ('cap', 'Cap'),
    ('crown', 'Crown'),
    ('scarf', 'Scarf'),
    ('headphones', 'Audio'),
  ];

  static const spoutEffects = [
    ('droplets', 'Drops'),
    ('sparkles', 'Sparkles'),
    ('hearts', 'Hearts'),
    ('stars', 'Stars'),
  ];

  bool get isCustomized =>
      colorKey != 'ocean' || accessory != 'none' || spoutEffect != 'droplets';

  (Color light, Color dark) get resolvedColors {
    for (final item in colorOptions) {
      if (item.$1 == colorKey) return (item.$3, item.$4);
    }
    return (const Color(0xFF3B9CF4), const Color(0xFF0A66C2));
  }

  SplashyConfig copyWith({
    String? colorKey,
    String? accessory,
    String? spoutEffect,
  }) {
    return SplashyConfig(
      colorKey: colorKey ?? this.colorKey,
      accessory: accessory ?? this.accessory,
      spoutEffect: spoutEffect ?? this.spoutEffect,
    );
  }

  Map<String, dynamic> toMap() => {
        'colorKey': colorKey,
        'accessory': accessory,
        'spoutEffect': spoutEffect,
      };

  factory SplashyConfig.fromMap(Map<String, dynamic>? m) {
    if (m == null) return const SplashyConfig();
    return SplashyConfig(
      colorKey: (m['colorKey'] as String?) ?? 'ocean',
      accessory: (m['accessory'] as String?) ?? 'none',
      spoutEffect: (m['spoutEffect'] as String?) ?? 'droplets',
    );
  }
}

class SkillBadge {
  const SkillBadge({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
  });

  final String id;
  final String title;
  final String description;
  final IconData icon;
  final Color color;
}

const kSkillOraBadges = <SkillBadge>[
  SkillBadge(
    id: 'started',
    title: 'Started',
    description: 'Completed Skill Ora setup',
    icon: Icons.rocket_launch_rounded,
    color: Color(0xFF258BE6),
  ),
  SkillBadge(
    id: 'goals',
    title: 'Goal Setter',
    description: 'Added personal goals',
    icon: Icons.flag_rounded,
    color: Color(0xFF0EA5E9),
  ),
  SkillBadge(
    id: 'scholar',
    title: 'Scholar',
    description: 'Added a course or textbook',
    icon: Icons.menu_book_rounded,
    color: Color(0xFF8B5CF6),
  ),
  SkillBadge(
    id: 'focus',
    title: 'Locked In',
    description: 'Focused with timer or shield',
    icon: Icons.bolt_rounded,
    color: Color(0xFF6366F1),
  ),
  SkillBadge(
    id: 'streak',
    title: 'On Fire',
    description: 'Complete a video daily',
    icon: Icons.local_fire_department_rounded,
    color: Color(0xFFF97316),
  ),
  SkillBadge(
    id: 'walker',
    title: 'Step Champ',
    description: 'Hit your daily step target',
    icon: Icons.directions_walk_rounded,
    color: Color(0xFF10B981),
  ),
];
