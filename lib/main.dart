import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ui/play_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final prefs = await SharedPreferences.getInstance();
  final level = prefs.getInt('furthestLevel') ?? 1;
  runApp(WaterSortApp(initialLevel: level));
}

class WaterSortApp extends StatelessWidget {
  const WaterSortApp({super.key, this.initialLevel = 1});

  final int initialLevel;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Water Sort',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        brightness: Brightness.light,
      ),
      home: PlayScreen(level: initialLevel, seed: initialLevel),
    );
  }
}
