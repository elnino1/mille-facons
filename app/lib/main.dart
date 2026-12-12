import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'shared/rewards.dart';
import 'shared/settings.dart';
import 'shared/speech_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(MilleFaconsApp(
    settings: SettingsStore(prefs),
    rewards: RewardsStore(prefs),
    speech: FlutterTtsSpeechService(),
  ));
}
