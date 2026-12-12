import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mille_facons/math/scenes/scene_base.dart';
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

class TestEnv {
  TestEnv(this.prefs)
      : settings = SettingsStore(prefs),
        rewards = RewardsStore(prefs);

  final SharedPreferences prefs;
  final SettingsStore settings;
  final RewardsStore rewards;
  final FakeSpeechService speech = FakeSpeechService();

  static Future<TestEnv> create([Map<String, Object> initial = const {}]) async {
    SharedPreferences.setMockInitialValues(initial);
    return TestEnv(await SharedPreferences.getInstance());
  }

  Widget wrap(Widget home) => MultiProvider(
        providers: [
          ChangeNotifierProvider<SettingsStore>.value(value: settings),
          ChangeNotifierProvider<RewardsStore>.value(value: rewards),
          Provider<SpeechService>.value(value: speech),
        ],
        child: MaterialApp(home: home),
      );
}

void useTabletSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(1180, 820);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Hosts a scene with a controller and a flag telling whether it finished.
class SceneHarness {
  SceneHarness(this.env) : controller = SceneController(env.speech) {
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
