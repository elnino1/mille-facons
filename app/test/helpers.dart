import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mille_facons/math/scenes/scene_base.dart';
import 'package:mille_facons/shared/audio_service.dart';
import 'package:mille_facons/shared/rewards.dart';
import 'package:mille_facons/shared/settings.dart';
import 'package:mille_facons/shared/speech_service.dart';
import 'package:mille_facons/shared/ui/equation.dart';
import 'package:mille_facons/shared/ui/widgets.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Records what would be spoken, never touches a TTS engine.
class FakeSpeechService implements SpeechService {
  final List<String> spoken = [];

  /// Same order as [spoken]: whether each utterance interrupted the previous ones.
  final List<bool> interrupts = [];
  int stops = 0;
  VoiceChoice? voice;
  List<VoiceOption> voices = const [];
  double? speed;

  @override
  Future<void> speak(String text, {bool interrupt = true}) async {
    spoken.add(text);
    interrupts.add(interrupt);
  }

  @override
  Future<void> stop() async => stops++;

  @override
  Future<void> configure({VoiceChoice? voice, required double speed}) async {
    this.voice = voice;
    this.speed = speed;
  }

  @override
  Future<List<VoiceOption>> availableVoices() async => voices;
}

/// Records the sound effects and the music state; never plays anything. It
/// reuses the real gating (switches, first touch, ducking).
class FakeAudioService extends GatedAudioService {
  /// Effects that were really played (not blocked by the "Sons" switch).
  final List<Sfx> played = [];

  /// Every music change: (on, volume).
  final List<(bool, double)> musicEvents = [];
  bool get musicOn => musicEvents.isNotEmpty && musicEvents.last.$1;
  double? get musicVolumeNow => musicEvents.isEmpty ? null : musicEvents.last.$2;

  @override
  void engineSfx(Sfx sfx) => played.add(sfx);

  @override
  void engineMusic({required bool on, required double volume}) => musicEvents.add((on, volume));

  @override
  Future<void> dispose() async {}
}

class TestEnv {
  TestEnv(this.prefs)
      : settings = SettingsStore(prefs),
        rewards = RewardsStore(prefs) {
    syncAudio();
    settings.addListener(syncAudio);
  }

  /// Like the app: the audio follows the settings switches.
  void syncAudio() =>
      audio.configure(music: settings.value.musicEnabled, sounds: settings.value.soundsEnabled);

  final SharedPreferences prefs;
  final SettingsStore settings;
  final RewardsStore rewards;
  final FakeSpeechService speech = FakeSpeechService();
  final FakeAudioService audio = FakeAudioService();

  static Future<TestEnv> create([Map<String, Object> initial = const {}]) async {
    SharedPreferences.setMockInitialValues(initial);
    return TestEnv(await SharedPreferences.getInstance());
  }

  Widget wrap(Widget home, {ThemeData? theme}) => MultiProvider(
        providers: [
          ChangeNotifierProvider<SettingsStore>.value(value: settings),
          ChangeNotifierProvider<RewardsStore>.value(value: rewards),
          Provider<SpeechService>.value(value: speech),
          Provider<AudioService>.value(value: audio),
        ],
        child: MaterialApp(theme: theme, home: home),
      );
}

void useTabletSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(1180, 820);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Hosts a scene with a controller and a flag telling whether it finished.
class SceneHarness {
  SceneHarness(this.env) : controller = SceneController(env.speech, env.audio) {
    controller.onFinished = () => finished = true;
  }
  final TestEnv env;
  final SceneController controller;
  bool finished = false;

  Future<void> pump(WidgetTester tester, Widget Function(SceneController) build) async {
    useTabletSurface(tester);
    await tester.pumpWidget(env.wrap(Scaffold(body: build(controller))));
    await tester.pump();
  }
}

Finder choice(int value) =>
    find.byWidgetPredicate((w) => w is ChoiceButton && w.value == value, description: 'choice $value');

Finder get anyChoice => find.byType(ChoiceButton);

Future<void> unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
}

Random seeded([int seed = 1]) => Random(seed);

/// An [Equation] whose plain text is [plain], e.g. `5 + ? = 10`.
Finder equation(String plain) =>
    find.byWidgetPredicate((w) => w is Equation && w.plain == plain, description: 'equation "$plain"');
