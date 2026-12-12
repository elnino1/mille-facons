import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

enum VoiceGender { male, female }

/// Abstraction over text-to-speech so that tests and unsupported platforms
/// never depend on a real engine.
abstract class SpeechService {
  Future<void> speak(String text);
  Future<void> stop();
  Future<void> configure({required VoiceGender gender, required double rate});
}

/// Does nothing. Used in tests and as a fallback.
class SilentSpeechService implements SpeechService {
  @override
  Future<void> speak(String text) async {}
  @override
  Future<void> stop() async {}
  @override
  Future<void> configure({required VoiceGender gender, required double rate}) async {}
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

/// `flutter_tts` implementation. Every call is guarded: a missing voice or an
/// unsupported platform must never crash the app.
class FlutterTtsSpeechService implements SpeechService {
  FlutterTtsSpeechService() : _tts = FlutterTts();

  final FlutterTts _tts;
  bool _initialised = false;
  VoiceGender _gender = VoiceGender.female;
  double _rate = 0.4;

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
      await _tts.setSpeechRate(_rate);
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
  Future<void> configure({required VoiceGender gender, required double rate}) async {
    _gender = gender;
    _rate = rate;
    if (_initialised) await _applyVoice();
  }

  @override
  Future<void> speak(String text) async {
    if (text.trim().isEmpty) return;
    try {
      await _init();
      await _tts.stop();
      await _tts.speak(text);
    } catch (e) {
      debugPrint('TTS speak failed: $e');
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
