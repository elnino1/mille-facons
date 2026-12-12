import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mille_facons/math/representations/base_ten_blocks.dart';
import 'package:mille_facons/shared/monster.dart';
import 'package:mille_facons/shared/monster_painter.dart';
import 'package:mille_facons/shared/ui/app_theme.dart';

/// Renders the base-ten blocks and the water monster to PNGs when
/// BLOCKS_PNG_DIR is set (visual check); always checks that they paint.
void main() {
  Future<void> render(WidgetTester tester, Widget child, Size size, String name) async {
    final key = GlobalKey();
    final dir = Platform.environment['BLOCKS_PNG_DIR'];
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme(),
      home: RepaintBoundary(key: key, child: Container(color: AppColors.background, padding: const EdgeInsets.all(16), child: child)),
    ));
    expect(tester.takeException(), isNull);
    if (dir != null) {
      await tester.runAsync(() async {
        final boundary = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
        final image = await boundary.toImage();
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        File('$dir/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
      });
    }
  }

  testWidgets('base-ten blocks and tables paint', (tester) async {
    await render(
      tester,
      SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 30,
              crossAxisAlignment: WrapCrossAlignment.end,
              children: [
                const BlockView(BlockKind.unit, cell: 40),
                const BlockView(BlockKind.ten, cell: 22),
                const BlockView(BlockKind.hundred, cell: 14),
                const BlockView(BlockKind.thousand, cell: 9),
                for (final k in BlockKind.values) BlockIcon(k, size: 48),
              ],
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 30,
              runSpacing: 20,
              children: [
                BaseTenBlocks.number(243),
                BaseTenBlocks.number(305),
                BaseTenBlocks.number(87),
                BaseTenBlocks.number(1204, cell: 6),
              ],
            ),
            const SizedBox(height: 20),
            Wrap(spacing: 20, runSpacing: 20, children: [
              PlaceValueTable.number(243),
              PlaceValueTable.number(34, places: 2),
              PlaceValueTable.number(1305, places: 4, digitSize: 40),
            ]),
          ],
        ),
      ),
      const Size(1100, 800),
      'blocks',
    );
  });

  testWidgets('every monster family paints, water monster rendered', (tester) async {
    await render(
      tester,
      Wrap(spacing: 10, children: [
        for (final f in MonsterFamily.values) MonsterView(config: MonsterConfig(family: f), size: 220),
        MonsterView(config: const MonsterConfig(family: MonsterFamily.aquatique, colorIndex: 1, eyes: 3), size: 220),
        MonsterView(config: const MonsterConfig(family: MonsterFamily.aquatique, fur: Fur.spikes, accessory: Accessory.buoy), size: 220),
        MonsterView(config: const MonsterConfig(family: MonsterFamily.aquatique), size: 220, silhouette: true),
      ]),
      const Size(1000, 760),
      'monsters',
    );
  });
}
