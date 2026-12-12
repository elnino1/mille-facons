import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'screens/home_screen.dart';
import 'screens/intro_screen.dart';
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
  });

  final SettingsStore settings;
  final RewardsStore rewards;
  final SpeechService speech;

  @override
  State<MilleFaconsApp> createState() => _MilleFaconsAppState();
}

class _MilleFaconsAppState extends State<MilleFaconsApp> {
  @override
  void initState() {
    super.initState();
    _applyVoice();
    widget.settings.addListener(_applyVoice);
  }

  void _applyVoice() {
    final s = widget.settings.value;
    widget.speech.configure(gender: s.voice, speed: s.speechSpeed);
  }

  @override
  void dispose() {
    widget.settings.removeListener(_applyVoice);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsStore>.value(value: widget.settings),
        ChangeNotifierProvider<RewardsStore>.value(value: widget.rewards),
        Provider<SpeechService>.value(value: widget.speech),
      ],
      child: MaterialApp(
        title: 'Mille Façons',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        locale: const Locale('fr', 'FR'),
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
