import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'speech_service.dart';

class AppSettings {
  const AppSettings({
    this.name = '',
    this.voice,
    this.speechSpeed = defaultSpeechSpeed,
    this.rewardsEnabled = true,
    this.reducedMotion = false,
    this.introSeen = false,
    this.musicEnabled = true,
    this.soundsEnabled = true,
  });

  final String name;
  /// The chosen French voice; null = the default French voice.
  final VoiceChoice? voice;
  /// Relative voice speed, 1.0 = normal (see [platformSpeechRate]).
  final double speechSpeed;
  final bool rewardsEnabled;
  final bool reducedMotion;

  /// The first-launch introduction was shown (and can be replayed from settings).
  final bool introSeen;

  /// Background music and sound effects, switched independently.
  final bool musicEnabled;
  final bool soundsEnabled;

  AppSettings copyWith({
    String? name,
    VoiceChoice? voice,
    bool clearVoice = false,
    double? speechSpeed,
    bool? rewardsEnabled,
    bool? reducedMotion,
    bool? introSeen,
    bool? musicEnabled,
    bool? soundsEnabled,
  }) =>
      AppSettings(
        name: name ?? this.name,
        voice: clearVoice ? null : (voice ?? this.voice),
        speechSpeed: speechSpeed ?? this.speechSpeed,
        rewardsEnabled: rewardsEnabled ?? this.rewardsEnabled,
        reducedMotion: reducedMotion ?? this.reducedMotion,
        introSeen: introSeen ?? this.introSeen,
        musicEnabled: musicEnabled ?? this.musicEnabled,
        soundsEnabled: soundsEnabled ?? this.soundsEnabled,
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        if (voice != null) 'voice': voice!.toJson(),
        'speechSpeed': speechSpeed,
        'rewardsEnabled': rewardsEnabled,
        'reducedMotion': reducedMotion,
        'introSeen': introSeen,
        'musicEnabled': musicEnabled,
        'soundsEnabled': soundsEnabled,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    const d = AppSettings();
    // The former raw `speechRate` (platform dependent) is ignored on purpose:
    // it was far too slow on the web, so everyone restarts at the default speed.
    final speed = json['speechSpeed'];
    return AppSettings(
      name: json['name'] is String ? (json['name'] as String).trim() : d.name,
      // The former male / female choice (a string) is ignored on purpose.
      voice: VoiceChoice.fromJson(json['voice']),
      speechSpeed: speed is num
          ? speed.toDouble().clamp(minSpeechSpeed, maxSpeechSpeed)
          : d.speechSpeed,
      rewardsEnabled: json['rewardsEnabled'] is bool ? json['rewardsEnabled'] as bool : d.rewardsEnabled,
      reducedMotion: json['reducedMotion'] is bool ? json['reducedMotion'] as bool : d.reducedMotion,
      introSeen: json['introSeen'] is bool ? json['introSeen'] as bool : d.introSeen,
      musicEnabled: json['musicEnabled'] is bool ? json['musicEnabled'] as bool : d.musicEnabled,
      soundsEnabled: json['soundsEnabled'] is bool ? json['soundsEnabled'] as bool : d.soundsEnabled,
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
      other.introSeen == introSeen &&
      other.musicEnabled == musicEnabled &&
      other.soundsEnabled == soundsEnabled;

  @override
  int get hashCode => Object.hash(name, voice, speechSpeed, rewardsEnabled, reducedMotion, introSeen, musicEnabled, soundsEnabled);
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
