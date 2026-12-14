import 'dart:async';
import 'dart:collection';

/// Low-level text-to-speech engine driven by [SpeechQueue].
abstract class SpeechEngine {
  /// Starts speaking [text]. The future completes when the utterance ended,
  /// was cancelled or failed. It may never complete on some platforms: the
  /// queue never relies on it alone.
  Future<void> speakAndWait(String text);

  /// Stops whatever is being spoken.
  Future<void> cancel();
}

/// Safety timeout for an utterance whose completion callback never fires.
Duration defaultUtteranceTimeout(String text) =>
    Duration(milliseconds: 1500 + text.length * 120);

class _Item {
  _Item(this.text, this.cancelFirst, this.epoch);
  final String text;
  final bool cancelFirst;
  final int epoch;
}

/// Speaks utterances one after the other.
///
/// - `interrupt: true` (instructions): drops everything pending, cuts the
///   current utterance and speaks [text] right away.
/// - `interrupt: false` (counting): [text] waits for the previous utterances,
///   so every number is heard, in order.
///
/// A stalled engine (completion callback never called) cannot block the queue:
/// each utterance is given up after [timeoutFor].
class SpeechQueue {
  SpeechQueue(
    this._engine, {
    this.timeoutFor = defaultUtteranceTimeout,
    this.settleDelay = Duration.zero,
    this.onBusyChanged,
  });

  /// Called with true when the queue starts speaking and false when it has
  /// nothing left to say (used to lower the background music).
  final void Function(bool busy)? onBusyChanged;

  final SpeechEngine _engine;
  final Duration Function(String text) timeoutFor;

  /// Pause between a cancel and the next utterance (Chrome drops an utterance
  /// spoken right after `cancel()`).
  final Duration settleDelay;

  final Queue<_Item> _items = Queue();
  bool _pumping = false;
  int _epoch = 0;
  Completer<void>? _abort;

  /// Utterances waiting (not counting the one being spoken).
  int get pending => _items.length;

  void speak(String text, {bool interrupt = true}) {
    if (text.trim().isEmpty) return;
    if (interrupt) _discardAll();
    _items.add(_Item(text, interrupt, _epoch));
    _pump();
  }

  Future<void> stop() async {
    _discardAll();
    try {
      await _engine.cancel();
    } catch (_) {}
  }

  void _discardAll() {
    _epoch++;
    _items.clear();
    final abort = _abort;
    if (abort != null && !abort.isCompleted) abort.complete();
  }

  Future<void> _pump() async {
    if (_pumping) return;
    _pumping = true;
    onBusyChanged?.call(true);
    try {
      while (_items.isNotEmpty) {
        final item = _items.removeFirst();
        if (item.cancelFirst) {
          try {
            await _engine.cancel();
          } catch (_) {}
          if (settleDelay > Duration.zero) await Future<void>.delayed(settleDelay);
          // A newer interruption arrived meanwhile: this item is obsolete.
          if (item.epoch != _epoch) continue;
        }
        await _speakOne(item.text);
      }
    } finally {
      _pumping = false;
      onBusyChanged?.call(false);
    }
  }

  Future<void> _speakOne(String text) async {
    final done = Completer<void>();
    void finish() {
      if (!done.isCompleted) done.complete();
    }

    final timer = Timer(timeoutFor(text), finish);
    _abort = done;
    try {
      _engine.speakAndWait(text).then((_) => finish(), onError: (_) => finish());
    } catch (_) {
      finish();
    }
    await done.future;
    timer.cancel();
    if (identical(_abort, done)) _abort = null;
  }
}
