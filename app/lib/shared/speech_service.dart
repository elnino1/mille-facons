import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'speech_queue.dart';

enum VoiceGender { male, female }

/// Relative speech speed offered to the user: 1.0 = normal speed, whatever
/// the platform.
const double minSpeechSpeed = 0.6;
const double maxSpeechSpeed = 1.4;
const double defaultSpeechSpeed = 1.0;

/// Maps the relative [speed] (1.0 = normal) to the `flutter_tts` rate, whose
/// scale differs per platform: Web Speech API 1.0 = normal; iOS / macOS
/// (AVSpeechUtterance) and Android 0.5 = normal.
double platformSpeechRate(double speed, {required bool isWeb, TargetPlatform? platform}) {
  final s = speed.clamp(minSpeechSpeed, maxSpeechSpeed);
  if (isWeb) return s * 1.0;
  switch (platform) {
    case TargetPlatform.iOS:
    case TargetPlatform.macOS:
      return s * 0.5;
    default:
      // Android and desktop engines use the same scale as Apple's.
      return s * 0.5;
  }
}

/// Abstraction over text-to-speech so that tests and unsupported platforms
/// never depend on a real engine.
abstract class SpeechService {
  /// With [interrupt] (default) the utterance replaces anything being said or
  /// waiting. With `interrupt: false` it is queued after the current ones:
  /// use it when counting so that every number is heard in order.
  Future<void> speak(String text, {bool interrupt = true});
  Future<void> stop();

  /// [speed] is relative: 1.0 = normal speed.
  Future<void> configure({required VoiceGender gender, required double speed});
}

/// Does nothing. Used in tests and as a fallback.
class SilentSpeechService implements SpeechService {
  @override
  Future<void> speak(String text, {bool interrupt = true}) async {}
  @override
  Future<void> stop() async {}
  @override
  Future<void> configure({required VoiceGender gender, required double speed}) async {}
}

const _maleNames = [
  'thomas', 'daniel', 'jacques', 'antoine', 'nicolas', 'paul', 'henri',
  'claude', 'mathieu', 'bernard', 'guillaume', 'male', 'homme',
];
const _femaleNames = [
  'amelie', 'amélie', 'audrey', 'aurelie', 'aurélie', 'marie', 'julie',
  'claire', 'hortense', 'denise', 'eloise', 'éloise', 'sylvie', 'virginie',
  'female', 'femme', 'lea', 'léa', 'chantal',
];

bool _isFrench(Map voice) {
  final locale = '${voice['locale'] ?? ''}'.toLowerCase();
  return locale.startsWith('fr');
}

VoiceGender? _guessGender(Map voice) {
  final g = '${voice['gender'] ?? ''}'.toLowerCase();
  if (g == 'male') return VoiceGender.male;
  if (g == 'female') return VoiceGender.female;
  final name = '${voice['name'] ?? ''}'.toLowerCase();
  // "female" contains "male": test female names first.
  if (_femaleNames.any(name.contains)) return VoiceGender.female;
  if (_maleNames.any(name.contains)) return VoiceGender.male;
  return null;
}

/// Picks a French voice matching [gender] among [voices] (maps with `name` and
/// `locale`). Returns null when no French voice of that gender is known; the
/// caller then falls back to the default voice with a pitch change.
Map<String, String>? pickFrenchVoice(List<dynamic> voices, VoiceGender gender) {
  final french = voices.whereType<Map>().where(_isFrench).toList();
  final matching = french.where((v) => _guessGender(v) == gender).toList();
  if (matching.isEmpty) return null;
  matching.sort((a, b) {
    int score(Map v) => '${v['locale']}'.toLowerCase().replaceAll('_', '-') == 'fr-fr' ? 0 : 1;
    return score(a).compareTo(score(b));
  });
  final v = matching.first;
  return {'name': '${v['name']}', 'locale': '${v['locale']}'};
}

/// `flutter_tts` engine. Completion, cancel and error callbacks all end the
/// current utterance; the queue adds a timeout on top in case none fires.
class _FlutterTtsEngine implements SpeechEngine {
  _FlutterTtsEngine(this.tts, this.prepare) {
    tts.setCompletionHandler(_finish);
    tts.setCancelHandler(_finish);
    tts.setErrorHandler((_) => _finish());
  }

  final FlutterTts tts;
  final Future<void> Function() prepare;
  Completer<void>? _current;

  void _finish() {
    final c = _current;
    if (c != null && !c.isCompleted) c.complete();
  }

  @override
  Future<void> speakAndWait(String text) async {
    await prepare();
    final c = _current = Completer<void>();
    try {
      await tts.speak(text);
    } catch (e) {
      debugPrint('TTS speak failed: $e');
      _finish();
    }
    await c.future;
  }

  @override
  Future<void> cancel() async {
    _finish();
    await tts.stop();
  }
}

/// `flutter_tts` implementation. Every call is guarded: a missing voice or an
/// unsupported platform must never crash the app.
class FlutterTtsSpeechService implements SpeechService {
  FlutterTtsSpeechService() : _tts = FlutterTts() {
    _queue = SpeechQueue(
      _FlutterTtsEngine(_tts, _init),
      timeoutFor: (t) => Duration(milliseconds: ((1500 + t.length * 110) / _speed).round()),
      settleDelay: kIsWeb ? const Duration(milliseconds: 80) : Duration.zero,
    );
  }

  final FlutterTts _tts;
  late final SpeechQueue _queue;
  bool _initialised = false;
  VoiceGender _gender = VoiceGender.female;
  double _speed = defaultSpeechSpeed;

  Future<void> _init() async {
    if (_initialised) return;
    _initialised = true;
    try {
      await _tts.setLanguage('fr-FR');
    } catch (e) {
      debugPrint('TTS language unavailable: $e');
    }
    await _applyVoice();
  }

  Future<void> _applyVoice() async {
    try {
      await _tts.setSpeechRate(platformSpeechRate(_speed, isWeb: kIsWeb, platform: defaultTargetPlatform));
    } catch (_) {}
    try {
      final voices = await _tts.getVoices;
      final picked = voices is List ? pickFrenchVoice(voices, _gender) : null;
      if (picked != null) {
        await _tts.setVoice(picked);
        await _tts.setPitch(1.0);
      } else {
        await _tts.setPitch(_gender == VoiceGender.male ? 0.75 : 1.0);
      }
    } catch (e) {
      debugPrint('TTS voice selection failed: $e');
    }
  }

  @override
  Future<void> configure({required VoiceGender gender, required double speed}) async {
    _gender = gender;
    _speed = speed.clamp(minSpeechSpeed, maxSpeechSpeed);
    if (_initialised) await _applyVoice();
  }

  @override
  Future<void> speak(String text, {bool interrupt = true}) async {
    _queue.speak(text, interrupt: interrupt);
  }

  @override
  Future<void> stop() => _queue.stop();
}
