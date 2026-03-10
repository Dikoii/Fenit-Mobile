import 'dart:io';
import 'dart:ui';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart'; // Specific iOS widgets
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'api_service.dart';
import 'result_screen.dart';
import 'history_service.dart';

class CameraScreen extends StatefulWidget {
  final List<CameraDescription> cameras;
  const CameraScreen({super.key, required this.cameras});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  late CameraController _controller;
  bool _isProcessing = false;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    // Use MAX resolution for the preview to look crisp like native iOS
    _controller = CameraController(widget.cameras[0], ResolutionPreset.max, enableAudio: false);
    _controller.initialize().then((_) {
      if (!mounted) return;
      setState(() {});
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _scanBoard() async {
    HapticFeedback.mediumImpact(); // Physical click feel
    if (_controller.value.isTakingPicture) return;
    
    setState(() => _isProcessing = true);

    try {
      final XFile rawImage = await _controller.takePicture();
      HapticFeedback.heavyImpact(); // Success thud

      final result = await ApiService.uploadAndAnalyze(File(rawImage.path));
      
      // Save to History
      await HistoryService.saveScan(result['fen'] ?? '', rawImage.path);

      if (mounted) {
        Navigator.pop(context); // Close camera modal first
        Navigator.push(
          context,
          CupertinoPageRoute(
            builder: (context) => ResultScreen(imagePath: rawImage.path, apiResult: result),
          ),
        );
      }
    } catch (e) {
      HapticFeedback.vibrate();
      // Use iOS style Alert Dialog instead of SnackBar (Native feel)
      showCupertinoDialog(
        context: context,
        builder: (ctx) => CupertinoAlertDialog(
          title: const Text("Scan Failed"),
          content: Text(e.toString()),
          actions: [CupertinoDialogAction(child: const Text("OK"), onPressed: () => Navigator.pop(ctx))],
        ),
      );
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _pickFromGallery() async {
    final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile == null) return; // User cancelled

    HapticFeedback.mediumImpact();
    setState(() => _isProcessing = true);

    try {
      final result = await ApiService.uploadAndAnalyze(File(pickedFile.path));
      await HistoryService.saveScan(result['fen'] ?? '', pickedFile.path);

      if (mounted) {
        Navigator.pop(context);
        Navigator.push(
          context,
          CupertinoPageRoute(
            builder: (context) => ResultScreen(imagePath: pickedFile.path, apiResult: result),
          ),
        );
      }
    } catch (e) {
      HapticFeedback.vibrate();
      showCupertinoDialog(
        context: context,
        builder: (ctx) => CupertinoAlertDialog(
          title: const Text("Analysis Failed"),
          content: Text(e.toString()),
          actions: [CupertinoDialogAction(child: const Text("OK"), onPressed: () => Navigator.pop(ctx))],
        ),
      );
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_controller.value.isInitialized) return const Scaffold(backgroundColor: Colors.black);

    // This scales the camera to fill the screen correctly (Crop-to-fill)
    final size = MediaQuery.of(context).size;
    var scale = size.aspectRatio * _controller.value.aspectRatio;
    if (scale < 1) scale = 1 / scale;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // 1. Full Screen Camera Preview
          Transform.scale(
            scale: scale,
            child: Center(child: CameraPreview(_controller)),
          ),

          // 2. Top Controls (SafeArea)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Close Button
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.4),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(CupertinoIcons.xmark, color: Colors.white, size: 24),
                      ),
                    ),
                    
                    // Flash Button
                    GestureDetector(
                      onTap: () {
                        // Toggle flash logic
                      },
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.4),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(CupertinoIcons.bolt_fill, color: Colors.white, size: 24),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 3. Scanner Overlay (iOS Corners)
          Center(
            child: SizedBox(
              width: 280,
              height: 280,
              child: Stack(
                children: [
                  // Top Left
                  Align(
                    alignment: Alignment.topLeft,
                    child: Container(
                      width: 40, height: 40,
                      decoration: const BoxDecoration(
                        border: Border(
                          top: BorderSide(color: Color(0xFFFFCC00), width: 4), // iOS Yellow
                          left: BorderSide(color: Color(0xFFFFCC00), width: 4),
                        )
                      ),
                    ),
                  ),
                  // Top Right
                  Align(
                    alignment: Alignment.topRight,
                    child: Container(
                      width: 40, height: 40,
                      decoration: const BoxDecoration(
                        border: Border(
                          top: BorderSide(color: Color(0xFFFFCC00), width: 4),
                          right: BorderSide(color: Color(0xFFFFCC00), width: 4),
                        )
                      ),
                    ),
                  ),
                  // Bottom Left
                  Align(
                    alignment: Alignment.bottomLeft,
                    child: Container(
                      width: 40, height: 40,
                      decoration: const BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: Color(0xFFFFCC00), width: 4),
                          left: BorderSide(color: Color(0xFFFFCC00), width: 4),
                        )
                      ),
                    ),
                  ),
                  // Bottom Right
                  Align(
                    alignment: Alignment.bottomRight,
                    child: Container(
                      width: 40, height: 40,
                      decoration: const BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: Color(0xFFFFCC00), width: 4),
                          right: BorderSide(color: Color(0xFFFFCC00), width: 4),
                        )
                      ),
                    ),
                  ),
                  
                  if (_isProcessing) 
                    const Center(child: CupertinoActivityIndicator(color: Colors.white, radius: 20))
                ],
              ),
            ),
          ),

          // 5. Native iOS Bottom Bar
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20), // The "Frosted Glass" effect
                child: Container(
                  height: 160,
                  color: Colors.black.withOpacity(0.3),
                  alignment: Alignment.center,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      // Gallery Button (Bottom Left)
                      IconButton(
                        icon: const Icon(CupertinoIcons.photo_on_rectangle, color: Colors.white, size: 28),
                        onPressed: _isProcessing ? null : _pickFromGallery,
                      ),

                      // Shutter Button (The Native Look)
                      GestureDetector(
                        onTap: _isProcessing ? null : _scanBoard,
                        child: Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 4),
                            color: Colors.white.withOpacity(0.1),
                          ),
                          child: Container(
                            margin: const EdgeInsets.all(3),
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),

                      // Rotate Camera
                      IconButton(
                        icon: const Icon(CupertinoIcons.switch_camera, color: Colors.white, size: 28),
                        onPressed: () {}, 
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
