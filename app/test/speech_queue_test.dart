import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mille_facons/shared/speech_queue.dart';

/// Engine whose utterances last [duration]; can be told never to call back.
class FakeEngine implements SpeechEngine {
  FakeEngine({this.duration = const Duration(milliseconds: 20), this.neverCompletes = false});
  final Duration duration;
  final bool neverCompletes;
  final List<String> started = [];
  int cancels = 0;
  int overlaps = 0;
  int _active = 0;

  @override
  Future<void> speakAndWait(String text) async {
    started.add(text);
    if (_active > 0) overlaps++;
    _active++;
    try {
      if (neverCompletes) {
        await Completer<void>().future;
        return;
      }
      await Future<void>.delayed(duration);
    } finally {
      _active--;
    }
  }

  @override
  Future<void> cancel() async {
    cancels++;
    _active = 0;
  }
}

Future<void> settle([int ms = 200]) => Future<void>.delayed(Duration(milliseconds: ms));

void main() {
  test('queued utterances are spoken in order, one at a time', () async {
    final engine = FakeEngine();
    final q = SpeechQueue(engine);
    for (final n in ['cinq', 'six', 'sept']) {
      q.speak(n, interrupt: false);
    }
    await settle();
    expect(engine.started, ['cinq', 'six', 'sept']);
    expect(engine.overlaps, 0);
    expect(engine.cancels, 0);
  });

  test('interrupt drops the waiting utterances and cuts the current one', () async {
    final engine = FakeEngine(duration: const Duration(milliseconds: 100));
    final q = SpeechQueue(engine);
    q.speak('un', interrupt: false);
    q.speak('deux', interrupt: false);
    q.speak('trois', interrupt: false);
    await settle(20);
    q.speak('Regarde bien');
    await settle(300);
    expect(engine.started, ['un', 'Regarde bien']);
    expect(engine.cancels, greaterThanOrEqualTo(1));
  });

  test('queued speech after an instruction waits for it', () async {
    final engine = FakeEngine();
    final q = SpeechQueue(engine);
    q.speak('consigne');
    q.speak('six', interrupt: false);
    await settle();
    expect(engine.started, ['consigne', 'six']);
  });

  test('rapid interrupts: only the last one is spoken', () async {
    final engine = FakeEngine();
    final q = SpeechQueue(engine, settleDelay: const Duration(milliseconds: 10));
    for (var i = 0; i < 5; i++) {
      q.speak('phrase $i');
    }
    await settle(300);
    expect(engine.started.last, 'phrase 4');
    expect(engine.started.where((s) => s == 'phrase 4').length, 1);
  });

  test('an engine that never calls back cannot stall the queue (timeout)', () async {
    final engine = FakeEngine(neverCompletes: true);
    final q = SpeechQueue(engine, timeoutFor: (_) => const Duration(milliseconds: 30));
    q.speak('cinq', interrupt: false);
    q.speak('six', interrupt: false);
    q.speak('sept', interrupt: false);
    await settle(300);
    expect(engine.started, ['cinq', 'six', 'sept']);
  });

  test('an engine that throws does not stop the queue', () async {
    final q = SpeechQueue(_ThrowingEngine());
    q.speak('a', interrupt: false);
    q.speak('b', interrupt: false);
    await settle();
    expect(q.pending, 0);
  });

  test('stop clears everything', () async {
    final engine = FakeEngine(duration: const Duration(milliseconds: 100));
    final q = SpeechQueue(engine);
    q.speak('a', interrupt: false);
    q.speak('b', interrupt: false);
    await settle(10);
    await q.stop();
    await settle(300);
    expect(engine.started, ['a']);
    expect(q.pending, 0);
  });

  test('blank text is ignored', () async {
    final engine = FakeEngine();
    SpeechQueue(engine).speak('   ');
    await settle(50);
    expect(engine.started, isEmpty);
  });
}

class _ThrowingEngine implements SpeechEngine {
  @override
  Future<void> speakAndWait(String text) => throw StateError('boom');
  @override
  Future<void> cancel() async {}
}
