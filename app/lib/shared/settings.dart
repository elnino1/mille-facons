import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'speech_service.dart';

class AppSettings {
  const AppSettings({
    this.name = '',
    this.voice = VoiceGender.female,
    this.speechRate = 0.4,
    this.rewardsEnabled = true,
    this.reducedMotion = false,
  });

  final String name;
  final VoiceGender voice;
  final double speechRate;
  final bool rewardsEnabled;
  final bool reducedMotion;

  static const minRate = 0.2;
  static const maxRate = 0.7;

  AppSettings copyWith({
    String? name,
    VoiceGender? voice,
    double? speechRate,
    bool? rewardsEnabled,
    bool? reducedMotion,
  }) =>
      AppSettings(
        name: name ?? this.name,
        voice: voice ?? this.voice,
        speechRate: speechRate ?? this.speechRate,
        rewardsEnabled: rewardsEnabled ?? this.rewardsEnabled,
        reducedMotion: reducedMotion ?? this.reducedMotion,
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'voice': voice.name,
        'speechRate': speechRate,
        'rewardsEnabled': rewardsEnabled,
        'reducedMotion': reducedMotion,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    const d = AppSettings();
    final rate = json['speechRate'];
    return AppSettings(
      name: json['name'] is String ? (json['name'] as String).trim() : d.name,
      voice: VoiceGender.values.firstWhere(
        (v) => v.name == json['voice'],
        orElse: () => d.voice,
      ),
      speechRate: rate is num
          ? rate.toDouble().clamp(minRate, maxRate)
          : d.speechRate,
      rewardsEnabled: json['rewardsEnabled'] is bool ? json['rewardsEnabled'] as bool : d.rewardsEnabled,
      reducedMotion: json['reducedMotion'] is bool ? json['reducedMotion'] as bool : d.reducedMotion,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.name == name &&
      other.voice == voice &&
      other.speechRate == speechRate &&
      other.rewardsEnabled == rewardsEnabled &&
      other.reducedMotion == reducedMotion;

  @override
  int get hashCode => Object.hash(name, voice, speechRate, rewardsEnabled, reducedMotion);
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
