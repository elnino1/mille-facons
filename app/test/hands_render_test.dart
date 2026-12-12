import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mille_facons/math/representations/hands_view.dart';

/// Renders the hands to a PNG when HANDS_PNG_DIR is set (visual check during
/// development); always checks that every finger count paints without error.
void main() {
  testWidgets('hands paint for every finger count', (tester) async {
    final key = GlobalKey();
    final dir = Platform.environment['HANDS_PNG_DIR'];
    tester.view.physicalSize = const Size(1000, 1300);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: RepaintBoundary(
        key: key,
        child: Container(
          color: Colors.white,
          child: Wrap(
            children: [
              for (final v in [0, 3, 5, 7, 9, 10])
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: HandsView.value(v, width: 460, highlightDown: v == 7 || v == 3),
                ),
            ],
          ),
        ),
      ),
    ));
    expect(tester.takeException(), isNull);
    if (dir != null) {
      await tester.runAsync(() async {
        final boundary = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
        final image = await boundary.toImage();
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        File('$dir/hands.png').writeAsBytesSync(data!.buffer.asUint8List());
      });
    }
  });
}
