import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mille_facons/math/representations/hands_view.dart';

Future<void> pumpHands(WidgetTester tester, Widget hands) => tester.pumpWidget(
      Directionality(textDirection: TextDirection.ltr, child: Center(child: hands)),
    );

void main() {
  group('split', () {
    test('first hand fills up to 5, the second gets the rest', () {
      for (var v = 0; v <= 10; v++) {
        final (a, b) = HandsView.split(v);
        expect(a + b, v);
        expect(a, v < 5 ? v : 5);
        expect(b, inInclusiveRange(0, 5));
      }
      expect(HandsView.split(7), (5, 2));
      expect(HandsView.split(-3), (0, 0));
      expect(HandsView.split(99), (5, 5));
    });

    testWidgets('value factory feeds the split', (tester) async {
      await pumpHands(tester, HandsView.value(8));
      final v = tester.widget<HandsView>(find.byType(HandsView));
      expect((v.leftUp, v.rightUp), (5, 3));
    });
  });

  group('assets', () {
    test('a path exists for every count and both hands', () {
      expect(HandsView.allAssets.length, 10);
      for (final path in HandsView.allAssets) {
        expect(File(path).existsSync(), isTrue, reason: path);
      }
    });

    test('every hand asset is declared in pubspec and loadable', () async {
      for (final path in HandsView.allAssets) {
        final data = await rootBundle.load(path);
        expect(data.lengthInBytes, greaterThan(1000), reason: path);
      }
    });
  });

  group('rendering', () {
    testWidgets('0 fingers: empty dashed slot, no image', (tester) async {
      await pumpHands(tester, const HandsView(leftUp: 0, rightUp: 0));
      expect(find.byKey(const ValueKey('empty-slot')), findsNWidgets(2));
      expect(find.byType(Image), findsNothing);
    });

    testWidgets('value 3: one image and one empty slot', (tester) async {
      await pumpHands(tester, HandsView.value(3));
      expect(find.byType(Image), findsOneWidget);
      expect(find.byKey(const ValueKey('empty-slot')), findsOneWidget);
    });

    testWidgets('thumbs point outward: left-thumb image on the left of the screen', (tester) async {
      await pumpHands(tester, const HandsView(leftUp: 2, rightUp: 4));
      final images = tester.widgetList<Image>(find.byType(Image)).toList();
      expect(images.length, 2);
      final names = images.map((i) => (i.image as AssetImage).assetName).toList();
      expect(names[0], 'assets/hands/hand_left_thumb_2.png');
      expect(names[1], 'assets/hands/hand_right_thumb_4.png');
      expect(tester.getCenter(find.byType(Image).first).dx, lessThan(tester.getCenter(find.byType(Image).last).dx));
    });

    testWidgets('ghostMissing adds a faint 5-finger hand behind each hand that is not full', (tester) async {
      await pumpHands(tester, const HandsView(leftUp: 5, rightUp: 3, ghostMissing: true));
      final names = tester.widgetList<Image>(find.byType(Image)).map((i) => (i.image as AssetImage).assetName).toList();
      expect(names, ['assets/hands/hand_left_thumb_5.png', 'assets/hands/hand_right_thumb_5.png', 'assets/hands/hand_right_thumb_3.png']);
      expect(find.byType(Opacity), findsOneWidget);
    });

    testWidgets('ghost replaces the empty slot for 0 fingers', (tester) async {
      await pumpHands(tester, const HandsView(leftUp: 5, rightUp: 0, ghostMissing: true));
      expect(find.byKey(const ValueKey('empty-slot')), findsNothing);
      expect(find.byType(Image), findsNWidgets(2));
    });

    testWidgets('size follows the width', (tester) async {
      await pumpHands(tester, const HandsView(leftUp: 5, rightUp: 5, width: 400));
      final size = tester.getSize(find.byType(HandsView));
      expect(size.width, 400);
      expect(size.height, closeTo(HandsView.heightFor(400), 0.01));
    });
  });
}
