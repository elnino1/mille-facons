import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'intro_screen.dart';

import '../shared/settings.dart';
import '../shared/speech_service.dart';
import '../shared/ui/app_theme.dart';
import '../shared/ui/widgets.dart';

/// Parent-facing settings, reached through the long-press gate on the home screen.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _name =
      TextEditingController(text: context.read<SettingsStore>().value.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _testVoice(AppSettings s) async {
    final speech = context.read<SpeechService>();
    await speech.configure(gender: s.voice, speed: s.speechSpeed);
    await speech.speak(s.name.isEmpty ? 'Bonjour, voici ma voix.' : 'Bonjour ${s.name}, voici ma voix.');
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<SettingsStore>();
    final s = store.value;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  RoundIconButton(
                    key: const ValueKey('settings-back'),
                    icon: Icons.arrow_back,
                    semanticLabel: 'Retour',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 16),
                  Text('Réglages', style: Theme.of(context).textTheme.titleLarge),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: ListView(
                    padding: const EdgeInsets.all(24),
                    children: [
                      TextField(
                        key: const ValueKey('name-field'),
                        controller: _name,
                        style: const TextStyle(fontSize: 24),
                        decoration: const InputDecoration(
                          labelText: 'Prénom',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        onChanged: (v) => store.update(store.value.copyWith(name: v.trim())),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: _VoiceChoice(
                              key: const ValueKey('voice-male'),
                              label: 'Voix d\'homme',
                              selected: s.voice == VoiceGender.male,
                              onTap: () {
                                final next = store.value.copyWith(voice: VoiceGender.male);
                                store.update(next);
                                _testVoice(next);
                              },
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _VoiceChoice(
                              key: const ValueKey('voice-female'),
                              label: 'Voix de femme',
                              selected: s.voice == VoiceGender.female,
                              onTap: () {
                                final next = store.value.copyWith(voice: VoiceGender.female);
                                store.update(next);
                                _testVoice(next);
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          const Icon(Icons.hourglass_bottom, color: AppColors.inkSoft),
                          Expanded(
                            child: Slider(
                              key: const ValueKey('rate-slider'),
                              min: minSpeechSpeed,
                              max: maxSpeechSpeed,
                              divisions: 4,
                              value: s.speechSpeed.clamp(minSpeechSpeed, maxSpeechSpeed),
                              onChanged: (v) => store.update(store.value.copyWith(speechSpeed: v)),
                              onChangeEnd: (v) => _testVoice(store.value.copyWith(speechSpeed: v)),
                            ),
                          ),
                          const Icon(Icons.speed, color: AppColors.inkSoft),
                        ],
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('plus lent', style: TextStyle(fontSize: 16, color: AppColors.inkSoft)),
                            Text('plus rapide', style: TextStyle(fontSize: 16, color: AppColors.inkSoft)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      ListTile(
                        key: const ValueKey('replay-intro'),
                        leading: const Icon(Icons.replay, size: 32),
                        title: const Text('Revoir l\'introduction', style: TextStyle(fontSize: 22)),
                        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                          builder: (ctx) => IntroScreen(onDone: () => Navigator.of(ctx).pop()),
                        )),
                      ),
                      SwitchListTile(
                        key: const ValueKey('rewards-switch'),
                        title: const Text('Récompenses', style: TextStyle(fontSize: 22)),
                        secondary: const Icon(Icons.star_outline_rounded, size: 32),
                        value: s.rewardsEnabled,
                        onChanged: (v) => store.update(store.value.copyWith(rewardsEnabled: v)),
                      ),
                      SwitchListTile(
                        key: const ValueKey('motion-switch'),
                        title: const Text('Animations réduites', style: TextStyle(fontSize: 22)),
                        secondary: const Icon(Icons.motion_photos_off_outlined, size: 32),
                        value: s.reducedMotion,
                        onChanged: (v) => store.update(store.value.copyWith(reducedMotion: v)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VoiceChoice extends StatelessWidget {
  const _VoiceChoice({super.key, required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: selected ? AppColors.accentSoft : Colors.white,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap,
          child: Container(
            height: 88,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: selected ? AppColors.accent : AppColors.line, width: selected ? 3 : 2),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.record_voice_over_outlined, size: 32),
                const SizedBox(width: 10),
                Flexible(child: Text(label, style: const TextStyle(fontSize: 20))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
