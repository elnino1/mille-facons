import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mille_facons/app.dart';
import 'package:mille_facons/math/scenes/count_on_scene.dart';
import 'package:mille_facons/math/scenes/doubles_scene.dart';
import 'package:mille_facons/math/scenes/memory_scene.dart';
import 'package:mille_facons/shared/audio_service.dart';
import 'package:mille_facons/shared/settings.dart';
import 'package:mille_facons/shared/speech_queue.dart';
import 'package:mille_facons/shared/ui/widgets.dart';

import 'helpers.dart';

void main() {
  group('audio service gating', () {
    test('sound effects play only while "Sons" is on', () {
      final a = FakeAudioService();
      a.play(Sfx.tap);
      expect(a.played, [Sfx.tap]);
      a.configure(music: true, sounds: false);
      a.play(Sfx.merge);
      expect(a.played, [Sfx.tap]);
      a.configure(music: true, sounds: true);
      a.play(Sfx.correct);
      expect(a.played, [Sfx.tap, Sfx.correct]);
    });

    test('music waits for the first interaction, then follows the "Musique" switch', () {
      final a = FakeAudioService();
      a.configure(music: true, sounds: true);
      expect(a.musicEvents, isEmpty, reason: 'browsers block autoplay');
      a.userInteracted();
      expect(a.musicOn, isTrue);
      expect(a.musicVolumeNow, musicVolume);
      expect(musicVolume, closeTo(0.25, 0.001));
      a.configure(music: false, sounds: true);
      expect(a.musicOn, isFalse);
      a.configure(music: true, sounds: true);
      expect(a.musicOn, isTrue);
    });

    test('music off: nothing plays after the first touch; sounds still work', () {
      final a = FakeAudioService();
      a.configure(music: false, sounds: true);
      a.userInteracted();
      expect(a.musicEvents, isEmpty);
      a.play(Sfx.flip);
      expect(a.played, [Sfx.flip]);
    });

    test('both switches can be off', () {
      final a = FakeAudioService();
      a.configure(music: false, sounds: false);
      a.userInteracted();
      a.play(Sfx.reward);
      expect(a.played, isEmpty);
      expect(a.musicEvents, isEmpty);
    });

    test('the music is ducked while the voice speaks', () {
      final a = FakeAudioService();
      a.configure(music: true, sounds: true);
      a.userInteracted();
      a.setDucked(true);
      expect(a.musicVolumeNow, duckedMusicVolume);
      expect(duckedMusicVolume, lessThan(musicVolume));
      a.setDucked(false);
      expect(a.musicVolumeNow, musicVolume);
    });

    test('ducking before the music starts does not start it', () {
      final a = FakeAudioService();
      a.configure(music: true, sounds: true);
      a.setDucked(true);
      expect(a.musicEvents, isEmpty);
      a.userInteracted();
      expect(a.musicVolumeNow, duckedMusicVolume);
    });
  });

  group('speech queue reports when the voice is busy', () {
    test('busy while speaking, free when the queue is empty', () async {
      final events = <bool>[];
      final q = SpeechQueue(_QuickEngine(), onBusyChanged: events.add);
      q.speak('un', interrupt: false);
      q.speak('deux', interrupt: false);
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(events, [true, false]);
    });
  });

  group('settings', () {
    test('music and sounds default to on and are persisted', () async {
      final env = await TestEnv.create();
      expect(env.settings.value.musicEnabled, isTrue);
      expect(env.settings.value.soundsEnabled, isTrue);
      await env.settings.update(env.settings.value.copyWith(musicEnabled: false));
      final again = SettingsStore(env.prefs).value;
      expect(again.musicEnabled, isFalse);
      expect(again.soundsEnabled, isTrue);
      await env.settings.update(env.settings.value.copyWith(soundsEnabled: false));
      expect(SettingsStore(env.prefs).value.soundsEnabled, isFalse);
    });

    test('old saved settings without the switches keep the defaults', () {
      final s = AppSettings.fromJson({'name': 'Sam'});
      expect(s.musicEnabled, isTrue);
      expect(s.soundsEnabled, isTrue);
    });

    testWidgets('the app starts the music at the first touch and follows the switches', (tester) async {
      final env = await TestEnv.create();
      useTabletSurface(tester);
      await env.settings.update(env.settings.value.copyWith(introSeen: true));
      await tester.pumpWidget(MilleFaconsApp(settings: env.settings, rewards: env.rewards, speech: env.speech, audio: env.audio));
      await tester.pump();
      expect(env.audio.musicEvents, isEmpty);
      await tester.tapAt(const Offset(10, 10));
      await tester.pump();
      expect(env.audio.musicOn, isTrue);
      await env.settings.update(env.settings.value.copyWith(musicEnabled: false));
      expect(env.audio.musicOn, isFalse);
    });
  });

  group('sounds in scenes', () {
    testWidgets('a correct answer plays the chime, another answer a neutral select sound', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => DoublesScene(controller: c, random: seeded()));
      final n = DoublesScene.plan(seeded()).first;
      final wrong = tester.widgetList<ChoiceButton>(anyChoice).firstWhere((w) => w.value != 2 * n).value;
      await tester.tap(choice(wrong));
      await tester.pump();
      expect(h.env.audio.played, [Sfx.select]);
      await tester.tap(choice(2 * n));
      await tester.pump();
      expect(h.env.audio.played, [Sfx.select, Sfx.correct]);
    });

    testWidgets('counting a counter taps, answering right chimes', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => CountOnScene(controller: c, random: seeded(2)));
      await tester.tap(find.byKey(const ValueKey('counter0')));
      await tester.pump();
      expect(h.env.audio.played, [Sfx.tap]);
    });

    testWidgets('memory: turning a card flips', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => MemoryScene(controller: c, random: seeded()));
      await tester.tap(find.byKey(const ValueKey('card-0')));
      await tester.pump();
      expect(h.env.audio.played, [Sfx.flip]);
    });

    testWidgets('no sound at all while the "Sons" switch is off', (tester) async {
      final env = await TestEnv.create();
      await env.settings.update(env.settings.value.copyWith(soundsEnabled: false));
      final h = SceneHarness(env);
      await h.pump(tester, (c) => DoublesScene(controller: c, random: seeded()));
      final n = DoublesScene.plan(seeded()).first;
      await tester.tap(choice(2 * n));
      await tester.pump();
      expect(env.audio.played, isEmpty);
      // The voice is not affected by the sound switch.
      expect(env.speech.spoken, isNotEmpty);
    });
  });
}

class _QuickEngine implements SpeechEngine {
  @override
  Future<void> speakAndWait(String text) => Future<void>.delayed(const Duration(milliseconds: 20));
  @override
  Future<void> cancel() async {}
}
