import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'services/firebase_service.dart';
import 'services/local_stats_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocalStatsService.ensureLoaded();
  final firebaseReady = await FirebaseService.initialize();
  runApp(FrameByFrameApp(firebaseReady: firebaseReady));
}
