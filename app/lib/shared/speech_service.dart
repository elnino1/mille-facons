import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'speech_queue.dart';

/// A text-to-speech voice, as reported by the engine.
class VoiceChoice {
  const VoiceChoice({required this.name, required this.locale});
  final String name;
  final String locale;

  Map<String, dynamic> toJson() => {'name': name, 'locale': locale};

  static VoiceChoice? fromJson(Object? json) {
    if (json is! Map) return null;
    final name = json['name'];
    final locale = json['locale'];
    if (name is! String || locale is! String || name.isEmpty) return null;
    return VoiceChoice(name: name, locale: locale);
  }

  @override
  bool operator ==(Object other) => other is VoiceChoice && other.name == name && other.locale == locale;

  @override
  int get hashCode => Object.hash(name, locale);
}

/// A French voice offered in the settings, with a friendly display name.
class VoiceOption {
  const VoiceOption({required this.voice, required this.label, required this.region});
  final VoiceChoice voice;

  /// Display name without technical suffixes ("Denise", not
  /// "Microsoft Denise Online (Natural) - French (France)").
  final String label;

  /// "France", "Canada"...
  final String region;
}

/// Sentence spoken by the "écouter" buttons of the voice picker.
const voicePreviewSentence = 'Bonjour, je compte avec toi : un, deux, trois.';

/// Strips technical suffixes from an engine voice name.
String friendlyVoiceName(String raw) {
  var n = raw.trim();
  // Android: "fr-fr-x-frd-local" -> "Voix FRD".
  final android = RegExp(r'^[a-z]{2,3}[-_][a-z]{2,3}-x-([a-z0-9]+)(?:-(?:local|network))?$', caseSensitive: false)
      .firstMatch(n);
  if (android != null) return 'Voix ${android.group(1)!.toUpperCase()}';
  n = n.replaceFirst(RegExp(r'^Microsoft\s+'), '');
  // "- French (France)" suffix.
  n = n.replaceFirst(RegExp(r'\s+-\s+.*$'), '');
  n = n.replaceAll(RegExp(r'\s+Online\b', caseSensitive: false), '');
  // Trailing parenthetical groups, possibly nested: "(Premium)", "(French (France))".
  while (n.endsWith(')')) {
    var depth = 0;
    var start = -1;
    for (var i = n.length - 1; i >= 0; i--) {
      if (n[i] == ')') depth++;
      if (n[i] == '(') {
        depth--;
        if (depth == 0) {
          start = i;
          break;
        }
      }
    }
    if (start <= 0) break;
    n = n.substring(0, start).trimRight();
  }
  n = n.replaceAll(RegExp(r'\s+'), ' ').trim();
  return n.isEmpty ? raw.trim() : n;
}

String _regionOf(String locale) {
  final l = locale.toLowerCase().replaceAll('_', '-');
  return switch (l) {
    'fr-fr' || 'fr' => 'France',
    'fr-ca' => 'Canada',
    'fr-be' => 'Belgique',
    'fr-ch' => 'Suisse',
    _ => locale,
  };
}

/// French voices among the raw engine voices (maps with `name` and `locale`),
/// without duplicates, France first, then alphabetical.
List<VoiceOption> frenchVoices(List<dynamic> raw) {
  final seen = <VoiceChoice>{};
  final out = <VoiceOption>[];
  for (final v in raw.whereType<Map>()) {
    final locale = '${v['locale'] ?? ''}';
    final name = '${v['name'] ?? ''}';
    if (name.isEmpty || !locale.toLowerCase().startsWith('fr')) continue;
    final choice = VoiceChoice(name: name, locale: locale);
    if (!seen.add(choice)) continue;
    out.add(VoiceOption(voice: choice, label: friendlyVoiceName(name), region: _regionOf(locale)));
  }
  int rank(VoiceOption o) => o.region == 'France' ? 0 : 1;
  out.sort((a, b) {
    final r = rank(a).compareTo(rank(b));
    return r != 0 ? r : a.label.toLowerCase().compareTo(b.label.toLowerCase());
  });
  return out;
}

/// The stored [chosen] voice if the engine still offers it; null (= use the
/// default French voice) when nothing was chosen or the voice has disappeared.
VoiceChoice? resolveVoice(List<VoiceOption> available, VoiceChoice? chosen) {
  if (chosen == null) return null;
  for (final o in available) {
    if (o.voice == chosen) return o.voice;
  }
  return null;
}

/// Relative speech speed offered to the user: 1.0 = normal speed, whatever
/// the platform.
const double minSpeechSpeed = 0.6;
const double maxSpeechSpeed = 1.4;
const double defaultSpeechSpeed = 1.2;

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

  /// [speed] is relative: 1.0 = normal speed. A null [voice] means the default
  /// French voice.
  Future<void> configure({VoiceChoice? voice, required double speed});

  /// French voices available on this device (empty when unknown).
  Future<List<VoiceOption>> availableVoices();
}

/// Does nothing. Used in tests and as a fallback.
class SilentSpeechService implements SpeechService {
  @override
  Future<void> speak(String text, {bool interrupt = true}) async {}
  @override
  Future<void> stop() async {}
  @override
  Future<void> configure({VoiceChoice? voice, required double speed}) async {}
  @override
  Future<List<VoiceOption>> availableVoices() async => const [];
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
  FlutterTtsSpeechService({void Function(bool speaking)? onSpeakingChanged}) : _tts = FlutterTts() {
    _queue = SpeechQueue(
      _FlutterTtsEngine(_tts, _init),
      timeoutFor: (t) => Duration(milliseconds: ((1500 + t.length * 110) / _speed).round()),
      settleDelay: kIsWeb ? const Duration(milliseconds: 80) : Duration.zero,
      onBusyChanged: onSpeakingChanged,
    );
  }

  final FlutterTts _tts;
  late final SpeechQueue _queue;
  bool _initialised = false;
  VoiceChoice? _voice;
  bool _voiceWasSet = false;
  List<VoiceOption>? _voices;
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
      final options = await availableVoices();
      // A voice that is no longer offered falls back to the default one.
      final chosen = resolveVoice(options, _voice);
      if (chosen != null) {
        await _tts.setVoice({'name': chosen.name, 'locale': chosen.locale});
        _voiceWasSet = true;
      } else if (_voiceWasSet && options.isNotEmpty) {
        // Back to the first (France) voice: an engine cannot "unset" a voice.
        await _tts.setVoice({'name': options.first.voice.name, 'locale': options.first.voice.locale});
        _voiceWasSet = false;
      }
      await _tts.setPitch(1.0);
    } catch (e) {
      debugPrint('TTS voice selection failed: $e');
    }
  }

  @override
  Future<List<VoiceOption>> availableVoices() async {
    final cached = _voices;
    if (cached != null && cached.isNotEmpty) return cached;
    Future<List<VoiceOption>> load() async {
      try {
        final raw = await _tts.getVoices;
        return raw is List ? frenchVoices(raw) : const <VoiceOption>[];
      } catch (e) {
        debugPrint('TTS voices unavailable: $e');
        return const <VoiceOption>[];
      }
    }

    var options = await load();
    // Browsers fill their voice list asynchronously.
    if (options.isEmpty && kIsWeb) {
      await Future<void>.delayed(const Duration(milliseconds: 700));
      options = await load();
    }
    return _voices = options;
  }

  @override
  Future<void> configure({VoiceChoice? voice, required double speed}) async {
    _voice = voice;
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
