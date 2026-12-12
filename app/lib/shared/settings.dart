import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'speech_service.dart';

class AppSettings {
  const AppSettings({
    this.name = '',
    this.voice = VoiceGender.female,
    this.speechSpeed = defaultSpeechSpeed,
    this.rewardsEnabled = true,
    this.reducedMotion = false,
    this.introSeen = false,
  });

  final String name;
  final VoiceGender voice;
  /// Relative voice speed, 1.0 = normal (see [platformSpeechRate]).
  final double speechSpeed;
  final bool rewardsEnabled;
  final bool reducedMotion;

  /// The first-launch introduction was shown (and can be replayed from settings).
  final bool introSeen;

  AppSettings copyWith({
    String? name,
    VoiceGender? voice,
    double? speechSpeed,
    bool? rewardsEnabled,
    bool? reducedMotion,
    bool? introSeen,
  }) =>
      AppSettings(
        name: name ?? this.name,
        voice: voice ?? this.voice,
        speechSpeed: speechSpeed ?? this.speechSpeed,
        rewardsEnabled: rewardsEnabled ?? this.rewardsEnabled,
        reducedMotion: reducedMotion ?? this.reducedMotion,
        introSeen: introSeen ?? this.introSeen,
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'voice': voice.name,
        'speechSpeed': speechSpeed,
        'rewardsEnabled': rewardsEnabled,
        'reducedMotion': reducedMotion,
        'introSeen': introSeen,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    const d = AppSettings();
    // The former raw `speechRate` (platform dependent) is ignored on purpose:
    // it was far too slow on the web, so everyone restarts at normal speed.
    final speed = json['speechSpeed'];
    return AppSettings(
      name: json['name'] is String ? (json['name'] as String).trim() : d.name,
      voice: VoiceGender.values.firstWhere(
        (v) => v.name == json['voice'],
        orElse: () => d.voice,
      ),
      speechSpeed: speed is num
          ? speed.toDouble().clamp(minSpeechSpeed, maxSpeechSpeed)
          : d.speechSpeed,
      rewardsEnabled: json['rewardsEnabled'] is bool ? json['rewardsEnabled'] as bool : d.rewardsEnabled,
      reducedMotion: json['reducedMotion'] is bool ? json['reducedMotion'] as bool : d.reducedMotion,
      introSeen: json['introSeen'] is bool ? json['introSeen'] as bool : d.introSeen,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.name == name &&
      other.voice == voice &&
      other.speechSpeed == speechSpeed &&
      other.rewardsEnabled == rewardsEnabled &&
      other.reducedMotion == reducedMotion &&
      other.introSeen == introSeen;

  @override
  int get hashCode => Object.hash(name, voice, speechSpeed, rewardsEnabled, reducedMotion, introSeen);
}

/// Holds the settings and persists them as JSON in shared_preferences.
class SettingsStore extends ChangeNotifier {
  SettingsStore(this._prefs) : _settings = _read(_prefs);

  static const prefsKey = 'settings.v1';

  final SharedPreferences _prefs;
  AppSettings _settings;

  AppSettings get value => _settings;

  static AppSettings _read(SharedPreferences prefs) {
    final raw = prefs.getString(prefsKey);
    if (raw == null) return const AppSettings();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return AppSettings.fromJson(decoded);
    } catch (_) {}
    return const AppSettings();
  }

  Future<void> update(AppSettings next) async {
    if (next == _settings) return;
    _settings = next;
    notifyListeners();
    await _prefs.setString(prefsKey, jsonEncode(next.toJson()));
  }
}
