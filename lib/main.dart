import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'core/dock_controller.dart';
import 'screens/standby_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  final controller = DockController();
  await controller.init();

  runApp(StandByDockApp(controller: controller));
}

class StandByDockApp extends StatelessWidget {
  const StandByDockApp({
    super.key,
    required this.controller,
  });

  final DockController controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'StandBy Dock',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: Colors.black,
      ),
      home: StandByScreen(controller: controller),
    );
  }
}
