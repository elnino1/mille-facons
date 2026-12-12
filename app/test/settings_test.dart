import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mille_facons/shared/settings.dart';
import 'package:mille_facons/shared/speech_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('defaults', () async {
    SharedPreferences.setMockInitialValues({});
    final store = SettingsStore(await SharedPreferences.getInstance());
    expect(store.value, const AppSettings());
    expect(store.value.rewardsEnabled, isTrue);
    expect(store.value.reducedMotion, isFalse);
  });

  test('settings persist across store instances', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final a = SettingsStore(prefs);
    await a.update(const AppSettings(
      name: 'Sam',
      voice: VoiceGender.male,
      speechSpeed: 0.8,
      rewardsEnabled: false,
      reducedMotion: true,
    ));
    final b = SettingsStore(prefs);
    expect(b.value.name, 'Sam');
    expect(b.value.voice, VoiceGender.male);
    expect(b.value.speechSpeed, 0.8);
    expect(b.value.rewardsEnabled, isFalse);
    expect(b.value.reducedMotion, isTrue);
  });

  test('listeners are notified on change only', () async {
    SharedPreferences.setMockInitialValues({});
    final store = SettingsStore(await SharedPreferences.getInstance());
    var calls = 0;
    store.addListener(() => calls++);
    await store.update(store.value.copyWith(name: 'Lou'));
    await store.update(store.value.copyWith(name: 'Lou'));
    expect(calls, 1);
  });

  test('corrupt data falls back to defaults', () async {
    SharedPreferences.setMockInitialValues({SettingsStore.prefsKey: '{not json'});
    final store = SettingsStore(await SharedPreferences.getInstance());
    expect(store.value, const AppSettings());
  });

  test('speech speed is clamped when loaded', () async {
    SharedPreferences.setMockInitialValues({
      SettingsStore.prefsKey: jsonEncode({'speechSpeed': 5.0}),
    });
    final store = SettingsStore(await SharedPreferences.getInstance());
    expect(store.value.speechSpeed, maxSpeechSpeed);
  });

  test('former raw speechRate is ignored: back to normal speed', () async {
    SharedPreferences.setMockInitialValues({
      SettingsStore.prefsKey: jsonEncode({'name': 'Sam', 'speechRate': 0.3}),
    });
    final store = SettingsStore(await SharedPreferences.getInstance());
    expect(store.value.speechSpeed, 1.0);
    expect(store.value.name, 'Sam');
  });

  test('introSeen defaults to false and persists', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final a = SettingsStore(prefs);
    expect(a.value.introSeen, isFalse);
    await a.update(a.value.copyWith(introSeen: true));
    expect(SettingsStore(prefs).value.introSeen, isTrue);
  });

  group('speech speed mapping', () {
    test('web: 1.0 is normal', () {
      expect(platformSpeechRate(1.0, isWeb: true), 1.0);
      expect(platformSpeechRate(0.6, isWeb: true), closeTo(0.6, 1e-9));
    });
    test('Apple, Android and others: 0.5 is normal', () {
      for (final p in [TargetPlatform.iOS, TargetPlatform.macOS, TargetPlatform.android, TargetPlatform.windows]) {
        expect(platformSpeechRate(1.0, isWeb: false, platform: p), 0.5, reason: '$p');
      }
      expect(platformSpeechRate(1.4, isWeb: false, platform: TargetPlatform.iOS), closeTo(0.7, 1e-9));
    });
    test('out of range speeds are clamped', () {
      expect(platformSpeechRate(9, isWeb: true), maxSpeechSpeed);
      expect(platformSpeechRate(0.1, isWeb: false, platform: TargetPlatform.iOS), closeTo(0.3, 1e-9));
    });
  });

  group('French voice selection', () {
    final voices = [
      {'name': 'Daniel', 'locale': 'en-GB'},
      {'name': 'Thomas', 'locale': 'fr-FR'},
      {'name': 'Amélie', 'locale': 'fr-CA'},
      {'name': 'Audrey', 'locale': 'fr-FR'},
    ];

    test('picks a female French voice, preferring fr-FR', () {
      expect(pickFrenchVoice(voices, VoiceGender.female)!['name'], 'Audrey');
    });

    test('picks a male French voice and ignores other languages', () {
      expect(pickFrenchVoice(voices, VoiceGender.male)!['name'], 'Thomas');
    });

    test('returns null when nothing matches (graceful fallback)', () {
      expect(pickFrenchVoice(const [], VoiceGender.male), isNull);
      expect(pickFrenchVoice([{'name': 'Daniel', 'locale': 'en-GB'}], VoiceGender.male), isNull);
    });
  });
}
