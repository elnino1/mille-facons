import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../shared/monster.dart';
import '../shared/monster_painter.dart';
import '../shared/speech_service.dart';
import '../shared/ui/app_theme.dart';
import '../shared/ui/widgets.dart';

class _IntroPage {
  const _IntroPage(this.spoken, this.caption, this.visual);
  final String spoken;
  final String caption;
  final Widget Function() visual;
}

/// Short spoken and written introduction: the goal is to collect monsters.
/// Shown on first launch and replayable from the settings.
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key, required this.onDone});

  /// Called when the child finishes (or skips) the introduction.
  final VoidCallback onDone;

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  late final SpeechService _speech = context.read<SpeechService>();
  int _index = 0;

  static Widget _row(List<Widget> children) =>
      Row(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: children);

  static final List<_IntroPage> pages = [
    _IntroPage(
      'Bonjour ! Ici, tu vas collectionner des monstres.',
      'Collectionne des monstres !',
      () => _row([
        for (final f in MonsterFamily.values)
          MonsterView(config: const MonsterConfig().copyWith(family: f, colorIndex: f.index), size: 110),
      ]),
    ),
    _IntroPage(
      'Chaque thème réveille un nouveau monstre.',
      'Chaque thème réveille un nouveau monstre.',
      () => _row([
        MonsterView(config: const MonsterConfig(), size: 130, silhouette: true),
        const Icon(Icons.arrow_forward_rounded, size: 48, color: AppColors.inkSoft),
        MonsterView(config: const MonsterConfig(family: MonsterFamily.dragon, colorIndex: 1), size: 150),
      ]),
    ),
    _IntroPage(
      'Chaque exercice lui donne un accessoire.',
      'Chaque exercice lui donne un accessoire.',
      () => _row([
        MonsterView(config: const MonsterConfig(colorIndex: 2, accessory: Accessory.crown), size: 130),
        MonsterView(config: const MonsterConfig(colorIndex: 4, accessory: Accessory.glasses), size: 130),
        MonsterView(config: const MonsterConfig(colorIndex: 5, accessory: Accessory.cap), size: 130),
      ]),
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
                    semanticLabel: 'Répéter',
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
                  child: Padding(padding: const EdgeInsets.all(16), child: page.visual()),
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
                  fontSize: MediaQuery.sizeOf(context).width < 600 ? 26 : 34,
                  fontWeight: FontWeight.w600,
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
                semanticLabel: last ? 'C\'est parti' : 'Suite',
                minSize: 88,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
