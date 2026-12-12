import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../math/texts_fr.dart';
import '../math/topics.dart';
import '../shared/monster.dart';
import '../shared/monster_goal.dart';
import '../shared/monster_painter.dart';
import '../shared/settings.dart';
import '../shared/speech_service.dart';
import '../shared/ui/app_theme.dart';
import '../shared/ui/monster_lineup.dart';
import '../shared/ui/pop_in.dart';
import '../shared/ui/widgets.dart';

class _IntroPage {
  const _IntroPage(this.spoken, this.caption, this.visual);
  final String spoken;
  final String caption;
  final Widget Function() visual;
}

/// Short story in three pages, spoken and written: the monsters have hidden in
/// the lands of numbers (the topics); the goal is to find them all. Shown on
/// first launch and replayable from the settings; always skippable.
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key, required this.onDone});

  /// Called when the child finishes (or skips) the introduction.
  final VoidCallback onDone;

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  late final SpeechService _speech = context.read<SpeechService>();
  late final String _name = context.read<SettingsStore>().value.name;
  int _index = 0;

  late final List<_IntroPage> pages = [
    // 1. The round monster greets the child by name.
    _IntroPage(
      Fr.introHello(_name),
      Fr.introHelloCaption,
      () => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            key: const ValueKey('intro-greeting'),
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.accentSoft,
              borderRadius: BorderRadius.circular(28),
            ),
            child: Text(
              Fr.introGreeting(_name),
              style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800, color: AppColors.ink),
            ),
          ),
          const SizedBox(height: 12),
          PopIn(children: [MonsterView(config: const MonsterConfig(), size: 220)]),
        ],
      ),
    ),
    // 2. Each topic is a land where a monster hides.
    _IntroPage(
      Fr.introLands,
      Fr.introLandsCaption,
      () => PopIn(
        spacing: 40,
        stagger: 250,
        children: [
          for (var i = 0; i < topics.length; i++)
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: AppColors.line, width: 2),
                  ),
                  child: Icon(topics[i].icon, size: 64, color: AppColors.accent),
                ),
                const SizedBox(height: 12),
                Stack(
                  alignment: Alignment.center,
                  children: [
                    MonsterView(
                      config: const MonsterConfig().copyWith(family: MonsterFamily.values[(i + 1) % MonsterFamily.values.length]),
                      size: 130,
                      silhouette: true,
                    ),
                    const Text('?', style: TextStyle(fontSize: 52, fontWeight: FontWeight.w800, color: AppColors.inkSoft)),
                  ],
                ),
              ],
            ),
        ],
      ),
    ),
    // 3. The goal: find them all.
    _IntroPage(
      Fr.introGoal(totalMonsters),
      Fr.monstersToFind(totalMonsters),
      () => ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: const MonsterLineup(found: {}, base: MonsterConfig(), size: 120, pop: true),
      ),
    ),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _say());
  }

  @override
  void dispose() {
    _speech.stop();
    super.dispose();
  }

  void _say() {
    if (mounted) _speech.speak(pages[_index].spoken);
  }

  void _next() {
    if (_index + 1 >= pages.length) {
      widget.onDone();
      return;
    }
    setState(() => _index++);
    _say();
  }

  @override
  Widget build(BuildContext context) {
    final page = pages[_index];
    final last = _index == pages.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  RoundIconButton(
                    key: const ValueKey('intro-repeat'),
                    icon: Icons.volume_up_rounded,
                    semanticLabel: Fr.repeat,
                    color: AppColors.accent,
                    iconColor: Colors.white,
                    onPressed: _say,
                  ),
                  const Spacer(),
                  RoundIconButton(
                    key: const ValueKey('intro-skip'),
                    icon: Icons.close,
                    semanticLabel: 'Passer',
                    onPressed: widget.onDone,
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    // A new key per page restarts the pop-in animations.
                    child: KeyedSubtree(key: ValueKey('intro-page-$_index'), child: page.visual()),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Text(
                page.caption,
                key: const ValueKey('intro-caption'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: MediaQuery.sizeOf(context).width < 600 ? 28 : 38,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < pages.length; i++)
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 5),
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i <= _index ? AppColors.accent : AppColors.line,
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: BigButton(
                key: const ValueKey('intro-next'),
                onPressed: _next,
                icon: last ? Icons.check : Icons.arrow_forward,
                color: last ? AppColors.unit : AppColors.accent,
                semanticLabel: last ? Fr.introGoalLabel : Fr.next,
                minSize: 88,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
