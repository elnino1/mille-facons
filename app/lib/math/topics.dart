import 'package:material_ui/material_ui.dart';

import '../shared/monster.dart';
import 'scenes/break_scene.dart';
import 'scenes/build_number_scene.dart';
import 'scenes/change_unit_scene.dart';
import 'scenes/hide_scene.dart';
import 'scenes/hundred_scene.dart';
import 'scenes/jump_scene.dart';
import 'scenes/memory_scene.dart';
import 'scenes/pack_scene.dart';
import 'scenes/read_number_scene.dart';
import 'scenes/zoom_scene.dart';
import 'scenes/count_on_scene.dart';
import 'scenes/doubles_scene.dart';
import 'scenes/fill_frame_scene.dart';
import 'scenes/friends_of_ten_scene.dart';
import 'scenes/i_see_scene.dart';
import 'scenes/linked_view_scene.dart';
import 'scenes/scene_base.dart';
import 'scenes/two_hands_scene.dart';

typedef SceneBuilder = Widget Function(BuildContext context, SceneController controller);

/// A scene defined as data; the widget is built from its definition.
class SceneDef {
  const SceneDef({
    required this.id,
    required this.title,
    required this.icon,
    required this.reward,
    required this.builder,
  });

  final String id;
  final String title;
  final IconData icon;

  /// Accessory earned the first time the scene is finished.
  final Accessory reward;
  final SceneBuilder builder;
}

class Topic {
  const Topic({
    required this.id,
    required this.title,
    required this.icon,
    required this.unlocks,
    required this.land,
    required this.scenes,
  });

  final String id;
  final String title;
  final IconData icon;

  /// Name of the topic's land with its article, for "le pays des quantités".
  final String land;

  /// Monster family unlocked when the first scene of the topic is finished.
  final MonsterFamily unlocks;
  final List<SceneDef> scenes;
}

final List<Topic> topics = [
  Topic(
    id: 'quantites',
    title: 'Voir les quantités',
    icon: Icons.casino_outlined,
    unlocks: MonsterFamily.montagne,
    land: 'des quantités',
    scenes: [
      SceneDef(
        id: 'linked',
        title: 'Plusieurs façons',
        icon: Icons.dashboard_outlined,
        reward: Accessory.cap,
        builder: (c, ctrl) => LinkedViewScene(controller: ctrl),
      ),
      SceneDef(
        id: 'see',
        title: 'Je vois',
        icon: Icons.visibility_outlined,
        reward: Accessory.headphones,
        builder: (c, ctrl) => ISeeScene(controller: ctrl),
      ),
      SceneDef(
        id: 'counton',
        title: 'Compter à partir de',
        icon: Icons.inventory_2_outlined,
        reward: Accessory.glasses,
        builder: (c, ctrl) => CountOnScene(controller: ctrl),
      ),
      SceneDef(
        id: 'doubles',
        title: 'Doubles',
        icon: Icons.copy_all_outlined,
        reward: Accessory.crown,
        builder: (c, ctrl) => DoublesScene(controller: ctrl),
      ),
    ],
  ),
  Topic(
    id: 'complements',
    title: 'Compléments à 10',
    icon: Icons.grid_view_outlined,
    unlocks: MonsterFamily.dragon,
    land: 'des compléments à 10',
    scenes: [
      SceneDef(
        id: 'frame',
        title: 'Remplis le cadre',
        icon: Icons.grid_view_outlined,
        reward: Accessory.scarf,
        builder: (c, ctrl) => FillFrameScene(controller: ctrl),
      ),
      SceneDef(
        id: 'hands',
        title: 'Deux mains',
        icon: Icons.back_hand_outlined,
        reward: Accessory.bowtie,
        builder: (c, ctrl) => TwoHandsScene(controller: ctrl),
      ),
      SceneDef(
        id: 'friends',
        title: 'Les amis de 10',
        icon: Icons.diversity_3_outlined,
        reward: Accessory.horns,
        builder: (c, ctrl) => FriendsOfTenScene(controller: ctrl),
      ),
      SceneDef(
        id: 'hide',
        title: 'Cache-cache',
        icon: Icons.visibility_off_outlined,
        reward: Accessory.topHat,
        builder: (c, ctrl) => HideScene(controller: ctrl),
      ),
      SceneDef(
        id: 'jump',
        title: 'Le saut jusqu\'à 10',
        icon: Icons.moving_outlined,
        reward: Accessory.flower,
        builder: (c, ctrl) => JumpScene(controller: ctrl),
      ),
      SceneDef(
        id: 'memory',
        title: 'Memory des amis de 10',
        icon: Icons.style_outlined,
        reward: Accessory.sunglasses,
        builder: (c, ctrl) => MemoryScene(controller: ctrl),
      ),
      SceneDef(
        id: 'hundred',
        title: 'Les amis de 100',
        icon: Icons.filter_9_plus_outlined,
        reward: Accessory.ribbon,
        builder: (c, ctrl) => HundredScene(controller: ctrl),
      ),
    ],
  ),
  Topic(
    id: 'basedix',
    title: 'Unités, dizaines, centaines',
    icon: Icons.layers_outlined,
    unlocks: MonsterFamily.aquatique,
    land: 'des unités, des dizaines et des centaines',
    scenes: [
      SceneDef(
        id: 'pack',
        title: 'Paquets de 10',
        icon: Icons.inventory_2_outlined,
        reward: Accessory.buoy,
        builder: (c, ctrl) => PackScene(controller: ctrl),
      ),
      SceneDef(
        id: 'break',
        title: 'Casse la barre',
        icon: Icons.call_split_outlined,
        reward: Accessory.snorkel,
        builder: (c, ctrl) => BreakScene(controller: ctrl),
      ),
      SceneDef(
        id: 'zoom',
        title: 'De plus en plus grand',
        icon: Icons.zoom_out_map_outlined,
        reward: Accessory.starfish,
        builder: (c, ctrl) => ZoomScene(controller: ctrl),
      ),
      SceneDef(
        id: 'unit',
        title: 'Change d\'unité',
        icon: Icons.swap_horiz_outlined,
        reward: Accessory.sailorHat,
        builder: (c, ctrl) => ChangeUnitScene(controller: ctrl),
      ),
      SceneDef(
        id: 'read',
        title: 'Lis le nombre',
        icon: Icons.menu_book_outlined,
        reward: Accessory.pearls,
        builder: (c, ctrl) => ReadNumberScene(controller: ctrl),
      ),
      SceneDef(
        id: 'build',
        title: 'Construis le nombre',
        icon: Icons.construction_outlined,
        reward: Accessory.medal,
        builder: (c, ctrl) => BuildNumberScene(controller: ctrl),
      ),
    ],
  ),
];
