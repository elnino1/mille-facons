import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'monster.dart';

/// What a scene completion brought. Everything is only ever gained.
class CompletionResult {
  const CompletionResult({this.firstTime = false, this.newAccessory, this.newFamily, this.topicCompleted = false});
  final bool firstTime;

  /// This scene was the last unfinished one of its topic.
  final bool topicCompleted;
  final Accessory? newAccessory;
  final MonsterFamily? newFamily;
}

/// Immutable progress snapshot with the (pure) reward logic.
class Progress {
  const Progress({
    this.monster = const MonsterConfig(),
    this.unlockedFamilies = const {MonsterFamily.rond},
    this.accessories = const {},
    this.completedScenes = const {},
  });

  final MonsterConfig monster;
  final Set<MonsterFamily> unlockedFamilies;
  final Set<Accessory> accessories;
  final Set<String> completedScenes;

  static String sceneKey(String topicId, String sceneId) => '$topicId/$sceneId';

  bool isDone(String topicId, String sceneId) =>
      completedScenes.contains(sceneKey(topicId, sceneId));

  int doneCountInTopic(String topicId) =>
      completedScenes.where((k) => k.startsWith('$topicId/')).length;

  /// Registers a finished scene. The first time only, it grants [accessory]
  /// and, if this is the first finished scene of the topic, [topicFamily].
  (Progress, CompletionResult) complete({
    required String topicId,
    required String sceneId,
    required Accessory accessory,
    MonsterFamily? topicFamily,
    List<String> topicSceneIds = const [],
  }) {
    final key = sceneKey(topicId, sceneId);
    if (completedScenes.contains(key)) {
      return (this, const CompletionResult());
    }
    final newAccessory = accessories.contains(accessory) ? null : accessory;
    final newFamily = (topicFamily != null && !unlockedFamilies.contains(topicFamily))
        ? topicFamily
        : null;
    final next = Progress(
      monster: monster,
      unlockedFamilies: {...unlockedFamilies, ?newFamily},
      accessories: {...accessories, ?newAccessory},
      completedScenes: {...completedScenes, key},
    );
    // The scene was not done before, so if every scene of the topic is done
    // now, this one completed the topic (only reported once).
    final topicCompleted =
        topicSceneIds.isNotEmpty && topicSceneIds.every((id) => next.isDone(topicId, id));
    return (
      next,
      CompletionResult(
        firstTime: true,
        newAccessory: newAccessory,
        newFamily: newFamily,
        topicCompleted: topicCompleted,
      ),
    );
  }

  Progress withMonster(MonsterConfig config) {
    // Sanitise: only unlocked families and earned accessories can be used.
    final family = unlockedFamilies.contains(config.family) ? config.family : monster.family;
    final accessory =
        (config.accessory == null || accessories.contains(config.accessory)) ? config.accessory : monster.accessory;
    return Progress(
      monster: config.copyWith(
        family: family,
        accessory: accessory,
        clearAccessory: accessory == null,
      ),
      unlockedFamilies: unlockedFamilies,
      accessories: accessories,
      completedScenes: completedScenes,
    );
  }

  Map<String, dynamic> toJson() => {
        'monster': monster.toJson(),
        'unlockedFamilies': unlockedFamilies.map((f) => f.name).toList(),
        'accessories': accessories.map((a) => a.name).toList(),
        'completedScenes': completedScenes.toList(),
      };

  factory Progress.fromJson(Map<String, dynamic> json) {
    final families = <MonsterFamily>{MonsterFamily.rond};
    for (final n in (json['unlockedFamilies'] as List? ?? const [])) {
      for (final f in MonsterFamily.values) {
        if (f.name == n) families.add(f);
      }
    }
    final accessories = <Accessory>{};
    for (final n in (json['accessories'] as List? ?? const [])) {
      for (final a in Accessory.values) {
        if (a.name == n) accessories.add(a);
      }
    }
    final monsterJson = json['monster'];
    return Progress(
      monster: monsterJson is Map<String, dynamic> ? MonsterConfig.fromJson(monsterJson) : const MonsterConfig(),
      unlockedFamilies: families,
      accessories: accessories,
      completedScenes: {...(json['completedScenes'] as List? ?? const []).whereType<String>()},
    );
  }
}

/// Persisted holder of [Progress].
class RewardsStore extends ChangeNotifier {
  RewardsStore(this._prefs) : _progress = _read(_prefs);

  static const prefsKey = 'progress.v1';

  final SharedPreferences _prefs;
  Progress _progress;

  Progress get progress => _progress;
  MonsterConfig get monster => _progress.monster;

  static Progress _read(SharedPreferences prefs) {
    final raw = prefs.getString(prefsKey);
    if (raw == null) return const Progress();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return Progress.fromJson(decoded);
    } catch (_) {}
    return const Progress();
  }

  Future<void> _save() => _prefs.setString(prefsKey, jsonEncode(_progress.toJson()));

  /// Records a finished scene. Rewards are recorded even when the reward display
  /// is disabled in settings, so they are never lost. A newly earned accessory
  /// is equipped automatically when the monster wears nothing.
  Future<CompletionResult> completeScene({
    required String topicId,
    required String sceneId,
    required Accessory accessory,
    MonsterFamily? topicFamily,
    List<String> topicSceneIds = const [],
  }) async {
    final (next, result) = _progress.complete(
      topicId: topicId,
      sceneId: sceneId,
      accessory: accessory,
      topicFamily: topicFamily,
      topicSceneIds: topicSceneIds,
    );
    _progress = next;
    if (result.newAccessory != null && _progress.monster.accessory == null) {
      _progress = _progress.withMonster(_progress.monster.copyWith(accessory: result.newAccessory));
    }
    notifyListeners();
    await _save();
    return result;
  }

  Future<void> updateMonster(MonsterConfig config) async {
    _progress = _progress.withMonster(config);
    notifyListeners();
    await _save();
  }
}
