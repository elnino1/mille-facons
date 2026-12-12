import 'package:material_ui/material_ui.dart';

import '../shared/monster.dart';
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
    required this.scenes,
  });

  final String id;
  final String title;
  final IconData icon;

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
    ],
  ),
];
