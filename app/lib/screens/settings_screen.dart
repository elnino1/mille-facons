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
  late final SettingsStore _store = context.read<SettingsStore>();
  late final SpeechService _speech = context.read<SpeechService>();
  late final TextEditingController _name = TextEditingController(text: _store.value.name);
  List<VoiceOption>? _voices;

  @override
  void initState() {
    super.initState();
    _speech.availableVoices().then((v) {
      if (mounted) setState(() => _voices = v);
    });
  }

  @override
  void dispose() {
    _name.dispose();
    // A preview may have switched the engine to another voice: restore the chosen one.
    _speech.configure(voice: _store.value.voice, speed: _store.value.speechSpeed);
    super.dispose();
  }

  /// Says the sample sentence with [voice] (null = default) at the current speed.
  Future<void> _preview(VoiceChoice? voice, double speed) async {
    await _speech.configure(voice: voice, speed: speed);
    await _speech.speak(voicePreviewSentence);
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
                      _VoicePicker(
                        options: _voices,
                        selected: resolveVoice(_voices ?? const [], s.voice),
                        onSelect: (v) {
                          store.update(v == null ? store.value.copyWith(clearVoice: true) : store.value.copyWith(voice: v));
                          _preview(v, store.value.speechSpeed);
                        },
                        onListen: (v) => _preview(v, store.value.speechSpeed),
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
                              onChangeEnd: (v) => _preview(store.value.voice, v),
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
                        key: const ValueKey('music-switch'),
                        title: const Text('Musique', style: TextStyle(fontSize: 22)),
                        secondary: const Icon(Icons.music_note_outlined, size: 32),
                        value: s.musicEnabled,
                        onChanged: (v) => store.update(store.value.copyWith(musicEnabled: v)),
                      ),
                      SwitchListTile(
                        key: const ValueKey('sounds-switch'),
                        title: const Text('Sons', style: TextStyle(fontSize: 22)),
                        secondary: const Icon(Icons.volume_up_outlined, size: 32),
                        value: s.soundsEnabled,
                        onChanged: (v) => store.update(store.value.copyWith(soundsEnabled: v)),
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

/// The French voices of the device, each with an "écouter" button. The first
/// entry is always the default voice, the only one when no list is available.
class _VoicePicker extends StatelessWidget {
  const _VoicePicker({
    required this.options,
    required this.selected,
    required this.onSelect,
    required this.onListen,
  });

  /// Null while the list is loading.
  final List<VoiceOption>? options;
  final VoiceChoice? selected;
  final ValueChanged<VoiceChoice?> onSelect;
  final ValueChanged<VoiceChoice?> onListen;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.record_voice_over_outlined, color: AppColors.inkSoft),
            const SizedBox(width: 10),
            Text('Voix', style: Theme.of(context).textTheme.titleLarge),
          ],
        ),
        const SizedBox(height: 12),
        _VoiceRow(
          key: const ValueKey('voice-default'),
          label: 'Voix par défaut',
          subtitle: null,
          selected: selected == null,
          onSelect: () => onSelect(null),
          onListen: () => onListen(null),
        ),
        for (final o in options ?? const <VoiceOption>[]) ...[
          const SizedBox(height: 10),
          _VoiceRow(
            key: ValueKey('voice-${o.voice.name}'),
            listenKey: ValueKey('listen-${o.voice.name}'),
            label: o.label,
            subtitle: o.region,
            selected: selected == o.voice,
            onSelect: () => onSelect(o.voice),
            onListen: () => onListen(o.voice),
          ),
        ],
      ],
    );
  }
}

class _VoiceRow extends StatelessWidget {
  const _VoiceRow({
    super.key,
    this.listenKey,
    required this.label,
    required this.subtitle,
    required this.selected,
    required this.onSelect,
    required this.onListen,
  });

  final Key? listenKey;
  final String label;
  final String? subtitle;
  final bool selected;
  final VoidCallback onSelect;
  final VoidCallback onListen;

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
          onTap: onSelect,
          child: Container(
            constraints: const BoxConstraints(minHeight: 80),
            padding: const EdgeInsets.only(left: 20, right: 12, top: 8, bottom: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: selected ? AppColors.accent : AppColors.line, width: selected ? 3 : 2),
            ),
            child: Row(
              children: [
                Icon(selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                    color: selected ? AppColors.accent : AppColors.inkSoft),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(label, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
                      if (subtitle != null)
                        Text(subtitle!, style: const TextStyle(fontSize: 16, color: AppColors.inkSoft)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                BigButton(
                  key: listenKey,
                  onPressed: onListen,
                  icon: Icons.volume_up_rounded,
                  label: 'Écouter',
                  color: AppColors.accent,
                  minSize: 64,
                  semanticLabel: 'Écouter la voix $label',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
