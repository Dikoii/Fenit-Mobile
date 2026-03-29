import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'history_screen.dart';
import 'core/app_theme.dart';

List<CameraDescription> cameras = [];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    cameras = await availableCameras();
  } on CameraException catch (_) {
    // Silence or handle appropriately for production
  }

  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);

  runApp(const FenitApp());
}

class FenitApp extends StatelessWidget {
  const FenitApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Fenit',
      theme: AppTheme.darkTheme,
      home: HistoryScreen(cameras: cameras),
    );
  }
}
