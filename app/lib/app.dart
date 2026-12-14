import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'screens/home_screen.dart';
import 'screens/intro_screen.dart';
import 'shared/audio_service.dart';
import 'shared/rewards.dart';
import 'shared/settings.dart';
import 'shared/speech_service.dart';
import 'shared/ui/app_theme.dart';

class MilleFaconsApp extends StatefulWidget {
  const MilleFaconsApp({
    super.key,
    required this.settings,
    required this.rewards,
    required this.speech,
    this.audio,
  });

  final SettingsStore settings;
  final RewardsStore rewards;
  final SpeechService speech;

  /// Music and sound effects; silent when null (tests).
  final AudioService? audio;

  @override
  State<MilleFaconsApp> createState() => _MilleFaconsAppState();
}

class _MilleFaconsAppState extends State<MilleFaconsApp> {
  late final AudioService _audio = widget.audio ?? SilentAudioService();

  @override
  void initState() {
    super.initState();
    _applySettings();
    widget.settings.addListener(_applySettings);
  }

  void _applySettings() {
    final s = widget.settings.value;
    widget.speech.configure(voice: s.voice, speed: s.speechSpeed);
    _audio.configure(music: s.musicEnabled, sounds: s.soundsEnabled);
  }

  @override
  void dispose() {
    widget.settings.removeListener(_applySettings);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsStore>.value(value: widget.settings),
        ChangeNotifierProvider<RewardsStore>.value(value: widget.rewards),
        Provider<SpeechService>.value(value: widget.speech),
        Provider<AudioService>.value(value: _audio),
      ],
      child: MaterialApp(
        title: 'Mille Façons',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        locale: const Locale('fr', 'FR'),
        // Browsers only allow sound after a touch: the music starts at the first one.
        builder: (context, child) => Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (_) => _audio.userInteracted(),
          child: child,
        ),
        home: _Root(settings: widget.settings),
      ),
    );
  }
}

/// First launch: introduction, then the home screen.
class _Root extends StatelessWidget {
  const _Root({required this.settings});
  final SettingsStore settings;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => settings.value.introSeen
          ? const HomeScreen()
          : IntroScreen(onDone: () => settings.update(settings.value.copyWith(introSeen: true))),
    );
  }
}
