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
      voice: VoiceChoice(name: 'Thomas', locale: 'fr-FR'),
      speechSpeed: 0.8,
      rewardsEnabled: false,
      reducedMotion: true,
    ));
    final b = SettingsStore(prefs);
    expect(b.value.name, 'Sam');
    expect(b.value.voice, const VoiceChoice(name: 'Thomas', locale: 'fr-FR'));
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

  test('the default speed is 1.2 (one step above normal)', () async {
    expect(defaultSpeechSpeed, 1.2);
    expect(const AppSettings().speechSpeed, 1.2);
    SharedPreferences.setMockInitialValues({});
    final store = SettingsStore(await SharedPreferences.getInstance());
    expect(store.value.speechSpeed, 1.2);
    // 5 steps between 0.6 and 1.4, and the default is one of them.
    expect((defaultSpeechSpeed - minSpeechSpeed) / 0.2, closeTo(3, 1e-9));
  });

  test('a stored speed of 1.0 is kept: only the default changed', () async {
    SharedPreferences.setMockInitialValues({
      SettingsStore.prefsKey: jsonEncode({'speechSpeed': 1.0}),
    });
    final store = SettingsStore(await SharedPreferences.getInstance());
    expect(store.value.speechSpeed, 1.0);
  });

  test('former male / female choice is ignored: default voice', () async {
    SharedPreferences.setMockInitialValues({
      SettingsStore.prefsKey: jsonEncode({'voice': 'male'}),
    });
    final store = SettingsStore(await SharedPreferences.getInstance());
    expect(store.value.voice, isNull);
  });

  test('former raw speechRate is ignored: back to the default speed', () async {
    SharedPreferences.setMockInitialValues({
      SettingsStore.prefsKey: jsonEncode({'name': 'Sam', 'speechRate': 0.3}),
    });
    final store = SettingsStore(await SharedPreferences.getInstance());
    expect(store.value.speechSpeed, defaultSpeechSpeed);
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

  group('French voice picker', () {
    final raw = [
      {'name': 'Daniel', 'locale': 'en-GB'},
      {'name': 'Thomas', 'locale': 'fr-FR'},
      {'name': 'Amélie (Enhanced)', 'locale': 'fr-CA'},
      {'name': 'Microsoft Denise Online (Natural) - French (France)', 'locale': 'fr-FR'},
      {'name': 'Thomas', 'locale': 'fr-FR'},
      {'name': 'Eddy (French (France))', 'locale': 'fr_FR'},
    ];

    test('keeps only French voices, without duplicates, France first', () {
      final options = frenchVoices(raw);
      expect([for (final o in options) o.label], ['Denise', 'Eddy', 'Thomas', 'Amélie']);
      expect(options.last.region, 'Canada');
      expect(options.first.region, 'France');
    });

    test('friendly names drop technical suffixes', () {
      expect(friendlyVoiceName('Microsoft Denise Online (Natural) - French (France)'), 'Denise');
      expect(friendlyVoiceName('Eddy (French (France))'), 'Eddy');
      expect(friendlyVoiceName('Amélie (Premium)'), 'Amélie');
      expect(friendlyVoiceName('Thomas'), 'Thomas');
      expect(friendlyVoiceName('Google français'), 'Google français');
      expect(friendlyVoiceName('fr-fr-x-frd-local'), 'Voix FRD');
    });

    test('no voice list: nothing to offer, the default voice is used', () {
      expect(frenchVoices(const []), isEmpty);
      expect(frenchVoices([{'name': 'Daniel', 'locale': 'en-GB'}]), isEmpty);
      expect(resolveVoice(const [], const VoiceChoice(name: 'Thomas', locale: 'fr-FR')), isNull);
    });

    test('a stored voice that disappeared falls back to the default', () {
      final options = frenchVoices(raw);
      expect(resolveVoice(options, const VoiceChoice(name: 'Thomas', locale: 'fr-FR')),
          const VoiceChoice(name: 'Thomas', locale: 'fr-FR'));
      expect(resolveVoice(options, const VoiceChoice(name: 'Audrey', locale: 'fr-FR')), isNull);
      expect(resolveVoice(options, null), isNull);
    });
  });
}
