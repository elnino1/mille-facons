import 'dart:convert';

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
      speechRate: 0.3,
      rewardsEnabled: false,
      reducedMotion: true,
    ));
    final b = SettingsStore(prefs);
    expect(b.value.name, 'Sam');
    expect(b.value.voice, VoiceGender.male);
    expect(b.value.speechRate, 0.3);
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

  test('speech rate is clamped when loaded', () async {
    SharedPreferences.setMockInitialValues({
      SettingsStore.prefsKey: jsonEncode({'speechRate': 5.0}),
    });
    final store = SettingsStore(await SharedPreferences.getInstance());
    expect(store.value.speechRate, AppSettings.maxRate);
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
