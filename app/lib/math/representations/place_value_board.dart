import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../shared/ui/app_theme.dart';
import 'base_ten_blocks.dart';

/// One block shown by a [PlaceValueBoard]. The board lays blocks out in the
/// column of their [kind]; the scene only decides which blocks exist.
class BoardBlock {
  const BoardBlock(
    this.id,
    this.kind, {
    this.counted = false,
    this.highlight = false,
    this.spawnFrom,
    this.spawnIndex = 0,
    this.absorbs = const [],
  });

  /// Unique and stable: the same block keeps its id while it moves.
  final int id;
  final BlockKind kind;

  /// The child counted this block (paler, with a check).
  final bool counted;
  final bool highlight;

  /// The block appears where the block [spawnFrom] (now gone) was: it is the
  /// [spawnIndex]-th (0..9) of the ten pieces it was broken into. Pieces slide
  /// from there to their column.
  final int? spawnFrom;
  final int spawnIndex;

  /// Ids of ten blocks (now gone) that slide together into this block, in
  /// piece order 0..9: "ten cubes make one rod".
  final List<int> absorbs;
}

/// Where each block goes: pure geometry, shared by the board and its tests.
class BoardLayout {
  BoardLayout._(this.cell, this.places, this.rects, this.size, this.columnX, this.columnW, this.areaTop, this.areaHeight);

  final double cell;
  final int places;

  /// Block id -> rectangle (block drawing only, board coordinates).
  final Map<int, Rect> rects;
  final Size size;

  /// Left and width of the panel of each place (0 units, 1 tens, 2 hundreds).
  final List<double> columnX;
  final List<double> columnW;
  final double areaTop;
  final double areaHeight;

  static const headerHeight = 70.0;
  static const counterHeight = 78.0;

  static double _gx(double c) => 0.9 * c;
  static double _gy(double c) => 0.9 * c;
  static double _slot(double c) => 1.35 * c + _gx(c);
  static double _rodH(double c) => 10.35 * c;
  static double _pad(double c) => 0.7 * c;
  static double _hundredsW(double c) => 10.35 * c + 8 * 0.8 * c;

  /// Units per row: 5 with clear gaps, more only when there are very many.
  static int unitsPerRow(int units) => units > 30 ? 7 : 5;

  static BoardLayout compute(List<BoardBlock> blocks, {int places = 3, double cell = 14, int minRodRows = 1}) {
    final c = cell;
    final h = [for (final b in blocks) if (b.kind == BlockKind.hundred) b];
    final t = [for (final b in blocks) if (b.kind == BlockKind.ten) b];
    final u = [for (final b in blocks) if (b.kind == BlockKind.unit) b];
    final pad = _pad(c);
    final gap = 0.7 * c;
    final unitsSlot = u.length > 30 ? 1.6 * c : _slot(c);
    final perRow = unitsPerRow(u.length);

    final widths = [5 * _slot(c) + 2 * pad, 5 * _slot(c) + 2 * pad, _hundredsW(c) + 2 * pad];
    final shown = places.clamp(2, 3);
    final xs = List<double>.filled(3, 0);
    // Left to right: hundreds, tens, units.
    var x = 0.0;
    for (var p = shown - 1; p >= 0; p--) {
      xs[p] = x;
      x += widths[p] + gap;
    }
    final totalW = x - gap;

    final rodRows = ((t.length + 4) ~/ 5).clamp(minRodRows, 99);
    final rodAreaH = rodRows * (_rodH(c) + _gy(c)) - _gy(c);
    final unitRows = (u.length + perRow - 1) ~/ perRow;
    final unitsAreaH = unitRows == 0 ? 0.0 : unitRows * (1.35 * c + _gy(c)) - _gy(c);
    final flatsH = h.isEmpty ? 0.0 : 10.35 * c + (h.length - 1) * 0.5 * c;
    final inner = [rodAreaH, unitsAreaH, flatsH, _rodH(c)].reduce((a, b) => a > b ? a : b);
    final areaH = inner + 2 * pad;
    final top = headerHeight;

    final rects = <int, Rect>{};
    for (var i = 0; i < h.length; i++) {
      rects[h[i].id] = Rect.fromLTWH(
        xs[2] + pad + i * 0.8 * c,
        top + pad + (h.length - 1 - i) * 0.5 * c,
        10.35 * c,
        10.35 * c,
      );
    }
    for (var i = 0; i < t.length; i++) {
      rects[t[i].id] = Rect.fromLTWH(
        xs[1] + pad + (i % 5) * _slot(c),
        top + pad + (i ~/ 5) * (_rodH(c) + _gy(c)),
        1.35 * c,
        _rodH(c),
      );
    }
    for (var i = 0; i < u.length; i++) {
      rects[u[i].id] = Rect.fromLTWH(
        xs[0] + pad + (i % perRow) * unitsSlot,
        top + pad + (i ~/ perRow) * (1.35 * c + _gy(c)),
        1.35 * c,
        1.35 * c,
      );
    }
    return BoardLayout._(
      c,
      shown,
      rects,
      Size(totalW, top + areaH + counterHeight),
      xs,
      widths,
      top,
      areaH,
    );
  }

  /// Where piece [i] (0..9) of a block that sits at [whole] is drawn: cubes
  /// stacked inside a rod, rods side by side inside a flat.
  static Rect pieceInside(Rect whole, BlockKind pieceKind, int i, double c) => switch (pieceKind) {
        BlockKind.unit => Rect.fromLTWH(whole.left, whole.top + i * c, 1.35 * c, 1.35 * c),
        _ => Rect.fromLTWH(whole.left + i * c, whole.top, 1.35 * c, 10.35 * c),
      };
}

/// Blocks laid out in columns Centaines / Dizaines / Unités, each with a
/// header (block icon + word) and a counter box underneath. Blocks keep their
/// identity: when a scene splits or groups them, they slide between columns
/// (a rod breaks into its ten cubes, ten cubes slide together into one rod).
///
/// - Counter boxes show [counters] (units, tens, hundreds); null hides them.
/// - Tapping a block calls [onBlockTap].
/// - With a zero [moveDuration] (reduced motion) blocks jump to their place
///   and the changed ones are highlighted for a moment instead.
class PlaceValueBoard extends StatefulWidget {
  const PlaceValueBoard({
    super.key,
    required this.blocks,
    this.places = 3,
    this.counters,
    this.onBlockTap,
    this.cell = 14,
    this.minRodRows = 1,
    this.moveDuration = const Duration(milliseconds: 650),
  });

  final List<BoardBlock> blocks;

  /// 2 (dizaines, unités) or 3 (+ centaines).
  final int places;

  /// Numbers under the columns, null to hide the boxes.
  final ({int h, int t, int u})? counters;
  final void Function(BoardBlock block)? onBlockTap;
  final double cell;

  /// Keeps room for this many rows of rods so the board does not jump.
  final int minRodRows;
  final Duration moveDuration;

  static const words = ['Unités', 'Dizaines', 'Centaines'];

  @override
  State<PlaceValueBoard> createState() => _PlaceValueBoardState();
}

class _Ghost {
  _Ghost(this.kind, this.rect);
  final BlockKind kind;
  Rect rect;
}

class _PlaceValueBoardState extends State<PlaceValueBoard> {
  late BoardLayout _layout = _compute();
  final Map<int, Rect> _everRects = {};
  final Map<int, Rect> _shown = {};
  final Map<int, _Ghost> _ghosts = {};
  final Set<int> _hidden = {};
  final Set<int> _pulse = {};
  Timer? _revealTimer;
  Timer? _pulseTimer;

  bool get _animated => widget.moveDuration > Duration.zero;

  BoardLayout _compute() =>
      BoardLayout.compute(widget.blocks, places: widget.places, cell: widget.cell, minRodRows: widget.minRodRows);

  @override
  void initState() {
    super.initState();
    _shown.addAll(_layout.rects);
  }

  @override
  void didUpdateWidget(PlaceValueBoard old) {
    super.didUpdateWidget(old);
    final prev = _layout;
    _everRects.addAll(prev.rects);
    _layout = _compute();
    final oldIds = {for (final b in old.blocks) b.id};
    final now = {for (final b in widget.blocks) b.id};
    final spawned = <int, Rect>{};
    var changed = false;

    for (final b in widget.blocks) {
      if (oldIds.contains(b.id)) continue;
      changed = true;
      final target = _layout.rects[b.id]!;
      final from = b.spawnFrom == null ? null : _everRects[b.spawnFrom];
      if (b.absorbs.isNotEmpty && _animated) {
        // Ghosts of the absorbed blocks slide into this block's place first.
        _hidden.add(b.id);
        // Cubes are painted from the bottom one up so that they read as a rod.
        final order = [for (var i = 0; i < b.absorbs.length; i++) i];
        if (b.kind == BlockKind.ten) order.setAll(0, order.reversed.toList());
        for (final i in order) {
          final r = _everRects[b.absorbs[i]];
          if (r != null && !now.contains(b.absorbs[i])) {
            _ghosts[b.absorbs[i]] = _Ghost(BlockKind.values[b.kind.index - 1], r);
          }
        }
        final blockId = b.id;
        final kind = b.kind;
        final c = widget.cell;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          setState(() {
            for (var i = 0; i < b.absorbs.length; i++) {
              final g = _ghosts[b.absorbs[i]];
              if (g != null) {
                g.rect = BoardLayout.pieceInside(_layout.rects[blockId] ?? target, BlockKind.values[kind.index - 1], i, c);
              }
            }
          });
        });
        _revealTimer?.cancel();
        _revealTimer = Timer(widget.moveDuration + const Duration(milliseconds: 80), () {
          if (!mounted) return;
          setState(() {
            _ghosts.clear();
            _hidden.remove(blockId);
          });
        });
      } else if (from != null && b.spawnFrom != null && _animated) {
        spawned[b.id] = BoardLayout.pieceInside(from, b.kind, b.spawnIndex, widget.cell);
      } else if (!_animated) {
        _pulse.add(b.id);
      }
    }
    if (changed && _pulse.isNotEmpty) {
      _pulseTimer?.cancel();
      _pulseTimer = Timer(const Duration(milliseconds: 700), () {
        if (mounted) setState(_pulse.clear);
      });
    }

    _shown.removeWhere((id, _) => !now.contains(id));
    for (final b in widget.blocks) {
      final target = _layout.rects[b.id]!;
      if (spawned.containsKey(b.id)) {
        _shown[b.id] = spawned[b.id]!;
      } else {
        _shown[b.id] = target;
      }
    }
    if (spawned.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        setState(() {
          for (final id in spawned.keys) {
            final r = _layout.rects[id];
            if (r != null) _shown[id] = r;
          }
        });
      });
    }
  }

  @override
  void dispose() {
    _revealTimer?.cancel();
    _pulseTimer?.cancel();
    super.dispose();
  }

  Widget _panel(int place) {
    final kind = BlockKind.ofPlace(place);
    final color = AppColors.placeValue(place);
    final l = _layout;
    final counters = widget.counters;
    final value = counters == null ? null : (place == 0 ? counters.u : (place == 1 ? counters.t : counters.h));
    return Positioned(
      key: ValueKey('panel-$place'),
      left: l.columnX[place],
      top: 0,
      width: l.columnW[place],
      height: l.size.height,
      child: Container(
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: color.withValues(alpha: 0.45), width: 2),
        ),
        child: Column(
          children: [
            SizedBox(
              key: ValueKey('head-$place'),
              height: BoardLayout.headerHeight,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  BlockIcon(kind, size: 34),
                  const SizedBox(width: 6),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        PlaceValueBoard.words[place],
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.ink),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            SizedBox(
              height: BoardLayout.counterHeight,
              child: Center(
                child: value == null
                    ? null
                    : Container(
                        key: ValueKey('counter-$place'),
                        width: 76,
                        height: 58,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: color, width: 2.5),
                        ),
                        child: Text(
                          '$value',
                          style: TextStyle(fontSize: 38, fontWeight: FontWeight.w800, color: AppColors.ink, height: 1.1),
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = _layout;
    final c = widget.cell;
    final tapPad = 0.45 * c;
    final dur = widget.moveDuration;
    final h = widget.blocks.where((b) => b.kind == BlockKind.hundred).length;
    final t = widget.blocks.where((b) => b.kind == BlockKind.ten).length;
    final u = widget.blocks.where((b) => b.kind == BlockKind.unit).length;
    return Semantics(
      label: '$h centaines, $t dizaines, $u unités',
      child: SizedBox(
        key: const ValueKey('place-value-board'),
        width: l.size.width,
        height: l.size.height,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            for (var p = l.places - 1; p >= 0; p--) _panel(p),
            for (final e in _ghosts.entries)
              AnimatedPositioned(
                key: ValueKey('ghost-${e.key}'),
                duration: dur,
                curve: Curves.easeInOutCubic,
                left: e.value.rect.left,
                top: e.value.rect.top,
                width: e.value.rect.width,
                height: e.value.rect.height,
                child: IgnorePointer(child: BlockView(e.value.kind, cell: c, tapPadding: 0)),
              ),
            for (final b in widget.blocks)
              AnimatedPositioned(
                key: ValueKey('block-${b.id}'),
                duration: dur,
                curve: Curves.easeInOutCubic,
                left: (_shown[b.id] ?? l.rects[b.id]!).left - tapPad,
                top: (_shown[b.id] ?? l.rects[b.id]!).top - tapPad,
                width: l.rects[b.id]!.width + 2 * tapPad,
                height: l.rects[b.id]!.height + 2 * tapPad,
                child: IgnorePointer(
                  ignoring: _hidden.contains(b.id),
                  child: AnimatedOpacity(
                    duration: dur == Duration.zero ? Duration.zero : const Duration(milliseconds: 180),
                    opacity: _hidden.contains(b.id) ? 0 : 1,
                    child: BlockView(
                      b.kind,
                      cell: c,
                      tapPadding: tapPad,
                      counted: b.counted,
                      highlight: b.highlight || _pulse.contains(b.id),
                      onTap: widget.onBlockTap == null ? null : () => widget.onBlockTap!(b),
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
