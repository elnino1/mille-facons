import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mille_facons/math/representations/base_ten_blocks.dart';
import 'package:mille_facons/math/representations/place_value_board.dart';
import 'package:mille_facons/math/texts_fr.dart';

Future<void> pumpBoard(
  WidgetTester tester,
  List<BoardBlock> blocks, {
  ({int h, int t, int u})? counters,
  void Function(BoardBlock)? onTap,
  int places = 3,
}) =>
    tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: PlaceValueBoard(
          blocks: blocks,
          places: places,
          counters: counters,
          onBlockTap: onTap,
          moveDuration: Duration.zero,
        ),
      ),
    ));

void main() {
  group('layout', () {
    test('rods sit side by side with gaps and wrap onto a second row after 5', () {
      final blocks = [for (var i = 0; i < 8; i++) BoardBlock(i, BlockKind.ten)];
      final l = BoardLayout.compute(blocks);
      final r = [for (final b in blocks) l.rects[b.id]!];
      // Same row: strictly increasing x with a clear gap between neighbours.
      for (var i = 1; i < 5; i++) {
        expect(r[i].left - r[i - 1].right, greaterThan(8));
        expect(r[i].top, r[0].top);
      }
      expect(r[5].top, greaterThan(r[0].bottom));
      expect(r[5].left, r[0].left);
      // Every rod stays inside its column.
      for (final x in r) {
        expect(x.left, greaterThanOrEqualTo(l.columnX[1]));
        expect(x.right, lessThanOrEqualTo(l.columnX[1] + l.columnW[1]));
      }
    });

    test('flats are stacked with an offset, inside the centaines column', () {
      final blocks = [for (var i = 0; i < 4; i++) BoardBlock(i, BlockKind.hundred)];
      final l = BoardLayout.compute(blocks);
      final r = [for (final b in blocks) l.rects[b.id]!];
      for (var i = 1; i < 4; i++) {
        expect(r[i].left, greaterThan(r[i - 1].left));
        expect(r[i].top, lessThan(r[i - 1].top));
        expect(r[i].overlaps(r[i - 1]), isTrue);
      }
      expect(r.last.right, lessThanOrEqualTo(l.columnX[2] + l.columnW[2]));
    });

    test('columns go hundreds, tens, units from left to right; two places drop the hundreds', () {
      final l3 = BoardLayout.compute(const [], places: 3);
      expect(l3.columnX[2], lessThan(l3.columnX[1]));
      expect(l3.columnX[1], lessThan(l3.columnX[0]));
      final l2 = BoardLayout.compute(const [], places: 2);
      expect(l2.size.width, lessThan(l3.size.width));
    });

    test('pieces of a block sit inside it', () {
      const whole = Rect.fromLTWH(100, 50, 20, 150);
      final cube0 = BoardLayout.pieceInside(whole, BlockKind.unit, 0, 14);
      final cube9 = BoardLayout.pieceInside(whole, BlockKind.unit, 9, 14);
      expect(cube0.left, whole.left);
      expect(cube9.top - cube0.top, 9 * 14);
      final rod3 = BoardLayout.pieceInside(const Rect.fromLTWH(0, 0, 150, 150), BlockKind.ten, 3, 14);
      expect(rod3.left, 3 * 14);
    });
  });

  group('widget', () {
    testWidgets('headers with icon and word, counters under the columns', (tester) async {
      await pumpBoard(tester, const [BoardBlock(0, BlockKind.ten)], counters: (h: 0, t: 1, u: 0));
      expect(find.text('Centaines'), findsOneWidget);
      expect(find.text('Dizaines'), findsOneWidget);
      expect(find.text('Unités'), findsOneWidget);
      for (final p in [0, 1, 2]) {
        expect(find.byKey(ValueKey('head-$p')), findsOneWidget);
        expect(find.byKey(ValueKey('counter-$p')), findsOneWidget);
      }
      expect(find.descendant(of: find.byKey(const ValueKey('counter-1')), matching: find.text('1')), findsOneWidget);
    });

    testWidgets('counters null: the boxes are hidden but the headers stay', (tester) async {
      await pumpBoard(tester, const [BoardBlock(0, BlockKind.ten)]);
      expect(find.byKey(const ValueKey('counter-1')), findsNothing);
      expect(find.text('Dizaines'), findsOneWidget);
    });

    testWidgets('tapping a block reports it; a counted block is drawn counted', (tester) async {
      final tapped = <int>[];
      await pumpBoard(
        tester,
        const [BoardBlock(7, BlockKind.unit), BoardBlock(8, BlockKind.unit, counted: true)],
        onTap: (b) => tapped.add(b.id),
      );
      final blocks = find.byWidgetPredicate((w) => w is BlockView && w.onTap != null);
      expect(blocks, findsNWidgets(2));
      expect([for (final w in tester.widgetList<BlockView>(blocks)) w.counted], [false, true]);
      await tester.tap(blocks.first);
      expect(tapped, [7]);
    });

    testWidgets('places: 2 shows no centaines column', (tester) async {
      await pumpBoard(tester, const [BoardBlock(0, BlockKind.unit)], places: 2);
      expect(find.text('Centaines'), findsNothing);
    });

    testWidgets('blocks stay where the layout puts them with no animation', (tester) async {
      final blocks = [for (var i = 0; i < 3; i++) BoardBlock(i, BlockKind.unit)];
      await pumpBoard(tester, blocks);
      final l = BoardLayout.compute(blocks);
      final box = tester.getTopLeft(find.byKey(const ValueKey('place-value-board')));
      final first = tester.getTopLeft(find.byKey(const ValueKey('block-0'))) - box;
      expect(first.dx, closeTo(l.rects[0]!.left - 0.45 * 14, 0.5));
    });
  });

  test('spoken total names every place and the number in words', () {
    expect(Fr.placeSumSpoken(2, 3, 7), 'deux centaines plus trois dizaines plus sept unités, ça fait deux cent trente sept.');
    expect(Fr.placeSumSpoken(3, 0, 5), 'trois centaines plus cinq unités, ça fait trois cent cinq.');
    expect(Fr.placeSumSpoken(0, 1, 1), 'une dizaine plus une unité, ça fait onze.');
  });
}
