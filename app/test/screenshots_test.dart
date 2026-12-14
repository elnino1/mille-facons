import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show FontLoader;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mille_facons/math/representations/base_ten_blocks.dart';
import 'package:mille_facons/math/scenes/break_scene.dart';
import 'package:mille_facons/math/scenes/doubles_scene.dart';
import 'package:mille_facons/math/scenes/friends_of_ten_scene.dart';
import 'package:mille_facons/math/scenes/pack_scene.dart';
import 'package:mille_facons/math/scenes/read_number_scene.dart';
import 'package:mille_facons/math/scenes/scene_base.dart' show SceneController;
import 'package:mille_facons/math/topics.dart';
import 'package:mille_facons/screens/scene_player_screen.dart';
import 'package:mille_facons/shared/ui/app_theme.dart';

import 'helpers.dart';

/// Renders scenes to PNGs when SHOTS_DIR is set (visual check); otherwise it
/// only checks that every shot scene builds.
Future<void> loadFonts() async {
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
    }
    await loader.load();
  }

  await load('Nunito', [
    'assets/fonts/Nunito-Regular.ttf',
    'assets/fonts/Nunito-SemiBold.ttf',
    'assets/fonts/Nunito-Bold.ttf',
    'assets/fonts/Nunito-ExtraBold.ttf',
  ]);
  await load('MaterialIcons', ['/opt/homebrew/share/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf']);
}

void main() {
  final dir = Platform.environment['SHOTS_DIR'];
  final key = GlobalKey();
  setUpAll(() async {
    if (dir != null) await loadFonts();
  });

  Future<void> show(WidgetTester tester, TestEnv env, Widget screen, {Size size = const Size(1180, 820)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(RepaintBoundary(key: key, child: env.wrap(screen, theme: buildAppTheme())));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> shot(WidgetTester tester, String name) async {
    expect(tester.takeException(), isNull);
    if (dir == null) return;
    await tester.runAsync(() async {
      final boundary = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage();
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$dir/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    });
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 16));
  }

  Widget player(TestEnv env, String topicId, String id, Widget Function(SceneController) build) {
    final topic = topics.firstWhere((t) => t.id == topicId);
    final def = topic.scenes.firstWhere((s) => s.id == id);
    return ScenePlayerScreen(
      topic: topic,
      scene: SceneDef(id: def.id, title: def.title, icon: def.icon, reward: def.reward, builder: (c, ctrl) => build(ctrl)),
    );
  }

  Finder blocks(BlockKind k) => find.byWidgetPredicate((w) => w is BlockView && w.kind == k && w.onTap != null);

  testWidgets('read number, counters visible', (tester) async {
    final env = await TestEnv.create();
    await show(tester, env, player(env, 'basedix', 'read', (c) => ReadNumberScene(controller: c, random: seeded())));
    final n = ReadNumberScene.plan(seeded()).first;
    final tens = blocks(BlockKind.ten);
    for (var i = 0; i < 2 && i < tens.evaluate().length; i++) {
      await tester.tap(tens.at(i));
      await tester.pump();
    }
    await shot(tester, 'v3_read_counters_$n');
    // Everything counted.
    final all = find.byWidgetPredicate((w) => w is BlockView && w.onTap != null);
    for (var i = 0; i < all.evaluate().length; i++) {
      final r = tester.getRect(all.at(i));
      await tester.tapAt(Offset(r.left + r.width * 0.045, r.bottom - r.height * 0.045));
      await tester.pump();
    }
    await shot(tester, 'v3_read_counted_$n');
  });

  testWidgets('read number, counters hidden (3-digit)', (tester) async {
    final env = await TestEnv.create();
    await show(tester, env, player(env, 'basedix', 'read', (c) => ReadNumberScene(controller: c, random: seeded())));
    final plan = ReadNumberScene.plan(seeded());
    for (var i = 0; i < 2; i++) {
      await tester.tap(choice(plan[i]));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('next')));
      await tester.pump();
    }
    final all = find.byWidgetPredicate((w) => w is BlockView && w.onTap != null);
    final count = all.evaluate().length;
    for (var i = 0; i < count ~/ 2; i++) {
      final r = tester.getRect(all.at(i));
      await tester.tapAt(Offset(r.left + r.width * 0.045, r.bottom - r.height * 0.045));
      await tester.pump();
    }
    await shot(tester, 'v3_read_hidden_${plan[2]}');
  });

  testWidgets('break: flat then a rod broken', (tester) async {
    final env = await TestEnv.create();
    await show(tester, env, player(env, 'basedix', 'break', (c) => BreakScene(controller: c)));
    await tester.tap(blocks(BlockKind.ten));
    await settle(tester);
    await shot(tester, 'v3_break_rod');
    await tester.tap(find.byKey(const ValueKey('next')));
    await tester.pump();
    await tester.tap(blocks(BlockKind.hundred));
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 250));
    await shot(tester, 'v3_break_flat_midway');
    await settle(tester);
    await shot(tester, 'v3_break_flat');
    await tester.tap(blocks(BlockKind.ten).first);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 250));
    await shot(tester, 'v3_break_rod_midway');
    await settle(tester);
    await shot(tester, 'v3_break_flat_and_rod');
    await tester.tap(find.byKey(const ValueKey('regroup')));
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 300));
    await shot(tester, 'v3_break_regroup_midway');
    await settle(tester);
  });

  testWidgets('pack', (tester) async {
    final env = await TestEnv.create();
    await show(tester, env, player(env, 'basedix', 'pack', (c) => PackScene(controller: c, random: seeded())));
    final cubes = blocks(BlockKind.unit);
    for (var i = 0; i < 6; i++) {
      await tester.tap(cubes.at(i));
      await tester.pump();
    }
    await shot(tester, 'v3_pack_selected');
    await settle(tester);
  });

  testWidgets('friends of ten with unit cells', (tester) async {
    final env = await TestEnv.create();
    await show(tester, env, player(env, 'complements', 'friends', (c) => FriendsOfTenScene(controller: c, random: seeded())));
    await shot(tester, 'v3_friends_asking');
    env.speech.spoken.clear();
    final k = FriendsOfTenScene.plan(seeded()).first;
    await tester.tap(choice(10 - k));
    await tester.pump();
    await shot(tester, 'v3_friends_solved');
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('doubles with outward thumbs', (tester) async {
    final env = await TestEnv.create();
    await show(tester, env, player(env, 'quantites', 'doubles', (c) => DoublesScene(controller: c, random: seeded())));
    await shot(tester, 'v3_doubles');
  });

  testWidgets('topic celebration', (tester) async {
    final env = await TestEnv.create();
    await env.settings.update(env.settings.value.copyWith(name: 'Sam'));
    final topic = topics.firstWhere((t) => t.id == 'basedix');
    for (final sc in topic.scenes.where((x) => x.id != 'zoom')) {
      await env.rewards.completeScene(
          topicId: topic.id, sceneId: sc.id, accessory: sc.reward, topicFamily: topic.unlocks);
    }
    await show(tester, env, ScenePlayerScreen(topic: topic, scene: topic.scenes.firstWhere((x) => x.id == 'zoom')));
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.byKey(i < 4 ? const ValueKey('times10') : const ValueKey('done')));
      await tester.pump(const Duration(milliseconds: 800));
    }
    await tester.tap(find.byKey(const ValueKey('continue')));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const ValueKey('celebration')), findsOneWidget);
    await shot(tester, 'v3_celebration');
    await tester.pump(const Duration(seconds: 2));
    await shot(tester, 'v3_celebration_2');
  });
}
