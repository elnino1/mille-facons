import 'package:material_ui/material_ui.dart';

enum MonsterFamily {
  rond('Rond', 'le monstre rond'),
  montagne('Montagne', 'le monstre des montagnes'),
  dragon('Dragon', 'le dragon'),
  aquatique('Aquatique', 'le monstre aquatique');

  const MonsterFamily(this.label, this.spoken);
  final String label;
  final String spoken;
}

enum Fur {
  none('Aucun'),
  short('Court'),
  spikes('Piquants');

  const Fur(this.label);
  final String label;
}

enum Accessory {
  cap('Casquette'),
  headphones('Casque audio'),
  glasses('Lunettes'),
  crown('Couronne'),
  scarf('Écharpe'),
  bowtie('Nœud papillon'),
  horns('Cornes dorées'),
  buoy('Bouée'),
  snorkel('Tuba'),
  starfish('Étoile de mer'),
  sailorHat('Chapeau de marin'),
  pearls('Collier de perles'),
  medal('Médaille'),
  topHat('Chapeau haut de forme'),
  flower('Fleur'),
  sunglasses('Lunettes de soleil'),
  ribbon('Ruban');

  const Accessory(this.label);
  final String label;
}

/// Six soft body colors.
const monsterColors = <Color>[
  Color(0xFF8FC9A3), // sage
  Color(0xFF8DB9E0), // sky
  Color(0xFFF0A9B6), // rose
  Color(0xFFF1CF7A), // sand
  Color(0xFFB9A4DE), // lilac
  Color(0xFFF2B27D), // apricot
];

const minEyes = 1;
const maxEyes = 5;

class MonsterConfig {
  const MonsterConfig({
    this.family = MonsterFamily.rond,
    this.colorIndex = 0,
    this.eyes = 2,
    this.fur = Fur.none,
    this.accessory,
  });

  final MonsterFamily family;
  final int colorIndex;
  final int eyes;
  final Fur fur;
  final Accessory? accessory;

  Color get color => monsterColors[colorIndex.clamp(0, monsterColors.length - 1)];

  MonsterConfig copyWith({
    MonsterFamily? family,
    int? colorIndex,
    int? eyes,
    Fur? fur,
    Accessory? accessory,
    bool clearAccessory = false,
  }) =>
      MonsterConfig(
        family: family ?? this.family,
        colorIndex: colorIndex ?? this.colorIndex,
        eyes: eyes ?? this.eyes,
        fur: fur ?? this.fur,
        accessory: clearAccessory ? null : (accessory ?? this.accessory),
      );

  Map<String, dynamic> toJson() => {
        'family': family.name,
        'colorIndex': colorIndex,
        'eyes': eyes,
        'fur': fur.name,
        'accessory': accessory?.name,
      };

  /// Tolerant parsing: unknown or invalid values fall back to defaults.
  factory MonsterConfig.fromJson(Map<String, dynamic> json) {
    T? byName<T extends Enum>(List<T> values, Object? name) {
      for (final v in values) {
        if (v.name == name) return v;
      }
      return null;
    }

    final color = json['colorIndex'];
    final eyes = json['eyes'];
    return MonsterConfig(
      family: byName(MonsterFamily.values, json['family']) ?? MonsterFamily.rond,
      colorIndex: color is int ? color.clamp(0, monsterColors.length - 1) : 0,
      eyes: eyes is int ? eyes.clamp(minEyes, maxEyes) : 2,
      fur: byName(Fur.values, json['fur']) ?? Fur.none,
      accessory: byName(Accessory.values, json['accessory']),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is MonsterConfig &&
      other.family == family &&
      other.colorIndex == colorIndex &&
      other.eyes == eyes &&
      other.fur == fur &&
      other.accessory == accessory;

  @override
  int get hashCode => Object.hash(family, colorIndex, eyes, fur, accessory);
}
