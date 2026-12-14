import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Short sound effects, all synthesized by `tools/make_sounds.py`.
enum Sfx {
  /// Touching a counter, a cube, a button of a manipulation.
  tap('tap.wav'),

  /// Choosing an answer (no judgement in the sound).
  select('select.wav'),

  /// Cubes / rods gathering into a bigger block.
  merge('merge.wav'),

  /// A block splitting into smaller ones.
  split('break.wav'),

  /// Turning a card.
  flip('flip.wav'),

  /// A correct answer: a gentle two-note chime.
  correct('correct.wav'),

  /// A reward or a topic completion: a soft fanfare.
  reward('reward.wav');

  const Sfx(this.file);
  final String file;
}

const musicFile = 'music.wav';

/// Relative volume of the background music, and when the voice speaks.
const musicVolume = 0.25;
const duckedMusicVolume = 0.07;
const sfxVolume = 0.7;

/// Background music and sound effects. Implementations never throw: a missing
/// audio engine must not break the app.
abstract class AudioService {
  /// Plays [sfx] unless sounds are switched off.
  void play(Sfx sfx);

  /// Applies the two settings switches.
  void configure({required bool music, required bool sounds});

  /// The first touch of the user: browsers refuse to play before it, so the
  /// music only starts after it.
  void userInteracted();

  /// Lowers the music while the voice speaks.
  void setDucked(bool ducked);

  Future<void> dispose();
}

/// Does nothing.
class SilentAudioService implements AudioService {
  @override
  void play(Sfx sfx) {}
  @override
  void configure({required bool music, required bool sounds}) {}
  @override
  void userInteracted() {}
  @override
  void setDucked(bool ducked) {}
  @override
  Future<void> dispose() async {}
}

/// Settings gating, first-interaction rule and ducking, shared by the real
/// service and the test fake. Subclasses only talk to an audio engine.
abstract class GatedAudioService implements AudioService {
  bool _music = true;
  bool _sounds = true;
  bool _interacted = false;
  bool _ducked = false;
  bool _musicRunning = false;

  /// Whether the music should be audible right now.
  bool get musicWanted => _music && _interacted;
  bool get ducked => _ducked;
  double get currentMusicVolume => _ducked ? duckedMusicVolume : musicVolume;

  @protected
  void engineSfx(Sfx sfx);
  @protected
  void engineMusic({required bool on, required double volume});

  @override
  void play(Sfx sfx) {
    if (!_sounds) return;
    engineSfx(sfx);
  }

  @override
  void configure({required bool music, required bool sounds}) {
    _music = music;
    _sounds = sounds;
    _syncMusic();
  }

  @override
  void userInteracted() {
    if (_interacted) return;
    _interacted = true;
    _syncMusic();
  }

  @override
  void setDucked(bool ducked) {
    if (_ducked == ducked) return;
    _ducked = ducked;
    if (_musicRunning) engineMusic(on: true, volume: currentMusicVolume);
  }

  void _syncMusic() {
    final want = musicWanted;
    if (want == _musicRunning) return;
    _musicRunning = want;
    engineMusic(on: want, volume: currentMusicVolume);
  }
}

/// `audioplayers` implementation (web, iOS, macOS, Android...). Every call is
/// guarded: audio must never crash the app.
class AudioPlayersService extends GatedAudioService {
  AudioPlayersService() {
    _setup();
  }

  final AudioPlayer _musicPlayer = AudioPlayer(playerId: 'music');
  final Map<Sfx, AudioPlayer> _sfx = {};
  bool _musicLoaded = false;

  Future<void> _setup() async {
    try {
      // Mix with the voice and with other apps' audio; follow the silent switch.
      await AudioPlayer.global.setAudioContext(
        AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers, respectSilence: true).build(),
      );
    } catch (e) {
      debugPrint('Audio context unavailable: $e');
    }
  }

  @override
  void engineSfx(Sfx sfx) {
    () async {
      try {
        final p = _sfx.putIfAbsent(sfx, () => AudioPlayer(playerId: 'sfx-${sfx.name}'));
        await p.stop();
        await p.play(AssetSource('audio/${sfx.file}'), volume: sfxVolume);
      } catch (e) {
        debugPrint('Sound effect failed: $e');
      }
    }();
  }

  @override
  void engineMusic({required bool on, required double volume}) {
    () async {
      try {
        if (!on) {
          await _musicPlayer.pause();
          return;
        }
        await _musicPlayer.setVolume(volume);
        if (!_musicLoaded) {
          _musicLoaded = true;
          await _musicPlayer.setReleaseMode(ReleaseMode.loop);
          await _musicPlayer.play(AssetSource('audio/$musicFile'), volume: volume);
        } else if (_musicPlayer.state != PlayerState.playing) {
          await _musicPlayer.resume();
        }
      } catch (e) {
        debugPrint('Music failed: $e');
      }
    }();
  }

  @override
  Future<void> dispose() async {
    try {
      await _musicPlayer.dispose();
      for (final p in _sfx.values) {
        await p.dispose();
      }
    } catch (_) {}
  }
}
