import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:flutter/services.dart'; // For status bar color
import 'camera_screen.dart';
import 'home_screen.dart';

List<CameraDescription> cameras = [];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    cameras = await availableCameras();
  } on CameraException catch (e) {
    print('Error: $e.code');
  }
  
  // Set Status Bar to Light (White text on Black background)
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
      theme: ThemeData(
        brightness: Brightness.dark, // Force Dark Mode
        scaffoldBackgroundColor: Colors.black, // True Black for OLED
        primaryColor: const Color(0xFF0A84FF), // iOS System Blue
        useMaterial3: true,
        fontFamily: 'Roboto', // Or 'San Francisco' if you add the font asset
      ),
      home: cameras.isEmpty 
          ? const Center(child: Text("No Camera Found", style: TextStyle(color: Colors.white))) 
          : HomeScreen(cameras: cameras),
    );
  }
}
