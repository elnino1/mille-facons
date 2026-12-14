import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'shared/audio_service.dart';
import 'shared/rewards.dart';
import 'shared/settings.dart';
import 'shared/speech_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString('assets/fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(['Nunito'], text);
  });
  final prefs = await SharedPreferences.getInstance();
  final audio = AudioPlayersService();
  runApp(MilleFaconsApp(
    settings: SettingsStore(prefs),
    rewards: RewardsStore(prefs),
    // The music goes down while the voice speaks.
    speech: FlutterTtsSpeechService(onSpeakingChanged: audio.setDucked),
    audio: audio,
  ));
}
