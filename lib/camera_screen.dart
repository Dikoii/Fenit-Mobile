import 'dart:io';
import 'dart:ui';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/app_theme.dart';

class CameraScreen extends StatefulWidget {
  final List<CameraDescription> cameras;
  const CameraScreen({super.key, required this.cameras});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  late CameraController _controller;
  bool _isCapturing = false;
  bool _isFlashOn = false;
  bool _showInstructions = false;
  final ImagePicker _picker = ImagePicker();
  XFile? _previewImage;

  Future<void> _pickFromGallery() async {
    final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile == null) return;

    HapticFeedback.mediumImpact();
    if (mounted) {
      Navigator.pop(context, pickedFile.path);
    }
  }

  Future<void> _toggleFlash() async {
    if (!_controller.value.isInitialized) return;
    HapticFeedback.selectionClick();
    
    try {
      final newMode = _isFlashOn ? FlashMode.off : FlashMode.always;
      await _controller.setFlashMode(newMode);
      setState(() => _isFlashOn = !_isFlashOn);
    } catch (e) {
      debugPrint('Failed to toggle flash: $e');
    }
  }

  @override
  void initState() {
    super.initState();
    _controller = CameraController(
      widget.cameras[0],
      ResolutionPreset.max,
      enableAudio: false,
    );
    _controller.initialize().then((_) {
      if (!mounted) return;
      setState(() {});
      _checkFirstLaunch();
    });
  }

  Future<void> _checkFirstLaunch() async {
    final prefs = await SharedPreferences.getInstance();
    final hasSeen = prefs.getBool('hasSeenCameraInstructions') ?? false;
    if (!hasSeen) {
      if (mounted) setState(() => _showInstructions = true);
      await prefs.setBool('hasSeenCameraInstructions', true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _capturePhoto() async {
    if (_controller.value.isTakingPicture || _isCapturing) return;

    HapticFeedback.mediumImpact();
    setState(() => _isCapturing = true);

    try {
      final XFile rawImage = await _controller.takePicture();
      HapticFeedback.heavyImpact();

      if (mounted) {
        setState(() => _previewImage = rawImage);
      }
    } catch (e) {
      HapticFeedback.vibrate();
      if (mounted) {
        showCupertinoDialog(
          context: context,
          builder: (ctx) => CupertinoAlertDialog(
            title: const Text('Capture Failed'),
            content: Text(e.toString()),
            actions: [
              CupertinoDialogAction(
                child: const Text('OK'),
                onPressed: () => Navigator.pop(ctx),
              ),
            ],
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isCapturing = false);
    }
  }

  Widget _buildInstructionOverlay() {
    return GestureDetector(
        onTap: () {},
        child: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              color: const Color(0xFF1C1C1E).withValues(alpha: 0.85),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  child: Column(
                    children: [
                    // Top Left close button
                    Align(
                      alignment: Alignment.topLeft,
                      child: GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _showInstructions = false);
                        },
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.4),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(CupertinoIcons.xmark, color: Colors.white, size: 24),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'How to Scan',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 20),
                    // User uploaded Hero Graphic
                    AspectRatio(
                      aspectRatio: 1.0,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.asset(
                          'assets/images/scan_instruction.jpeg',
                          fit: BoxFit.cover,
                          width: double.infinity,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    // Instructional Box
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2C2C2E),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(CupertinoIcons.circle_fill, color: Color(0xFF0A84FF), size: 10),
                              SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Make sure the photo is taken from the White side.',
                                  style: TextStyle(color: Colors.white, fontSize: 16, height: 1.3),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 16),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(CupertinoIcons.circle_fill, color: Color(0xFF0A84FF), size: 10),
                              SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Make sure all 4 corners of the board are visible.',
                                  style: TextStyle(color: Colors.white, fontSize: 16, height: 1.3),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    // 'Got it' button
                    SizedBox(
                      width: double.infinity,
                      child: CupertinoButton(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        color: const Color(0xFF0A84FF),
                        borderRadius: BorderRadius.circular(20.0),
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          setState(() => _showInstructions = false);
                        },
                        child: const Text(
                          'Got it!',
                          style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_controller.value.isInitialized) {
      return const Scaffold(backgroundColor: Colors.black);
    }

    final size = MediaQuery.of(context).size;
    var scale = size.aspectRatio * _controller.value.aspectRatio;
    if (scale < 1) scale = 1 / scale;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Full-screen camera preview
          Transform.scale(
            scale: scale,
            child: Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: _previewImage != null 
                    ? AspectRatio(
                        key: const ValueKey('previewImage'),
                        aspectRatio: 1 / _controller.value.aspectRatio,
                        child: Image.file(File(_previewImage!.path), fit: BoxFit.cover),
                      )
                    : SizedBox(
                        key: const ValueKey('cameraPreview'),
                        child: CameraPreview(_controller),
                      ),
              ),
            ),
          ),

          // Top controls
          if (_previewImage == null)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
            child: SafeArea(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Close button
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.4),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          CupertinoIcons.xmark,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ),
                    // Flash button
                    GestureDetector(
                      onTap: _toggleFlash,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: _isFlashOn ? const Color(0xFF0A84FF) : Colors.black.withValues(alpha: 0.4),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _isFlashOn ? CupertinoIcons.bolt_fill : CupertinoIcons.bolt,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Scanner overlay (corner brackets)
          if (_previewImage == null)
            Center(
            child: SizedBox(
              width: 280,
              height: 280,
              child: Stack(
                children: [
                  Align(
                    alignment: Alignment.topLeft,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        border: Border(
                          top: BorderSide(color: Color(0xFFFFCC00), width: 4),
                          left: BorderSide(color: Color(0xFFFFCC00), width: 4),
                        ),
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.topRight,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        border: Border(
                          top: BorderSide(color: Color(0xFFFFCC00), width: 4),
                          right: BorderSide(color: Color(0xFFFFCC00), width: 4),
                        ),
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.bottomLeft,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        border: Border(
                          bottom:
                              BorderSide(color: Color(0xFFFFCC00), width: 4),
                          left: BorderSide(color: Color(0xFFFFCC00), width: 4),
                        ),
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.bottomRight,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        border: Border(
                          bottom:
                              BorderSide(color: Color(0xFFFFCC00), width: 4),
                          right:
                              BorderSide(color: Color(0xFFFFCC00), width: 4),
                        ),
                      ),
                    ),
                  ),
                  if (_isCapturing)
                    const Center(
                      child: CupertinoActivityIndicator(
                        color: Colors.white,
                        radius: 20,
                      ),
                    ),
                ],
              ),
            ),
          ),

          // Bottom bar
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: _previewImage != null ? 100 : 160,
                  color: _previewImage != null ? Colors.black : Colors.black.withValues(alpha: 0.3),
                  alignment: Alignment.center,
                  child: SafeArea(
                    top: false,
                    child: _previewImage != null
                      ? Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              CupertinoButton(
                                onPressed: () {
                                  HapticFeedback.lightImpact();
                                  setState(() => _previewImage = null);
                                },
                                child: const Text('Retake', style: TextStyle(color: Colors.white, fontSize: 17)),
                              ),
                              CupertinoButton(
                                onPressed: () {
                                  HapticFeedback.mediumImpact();
                                  Navigator.pop(context, _previewImage!.path);
                                },
                                child: const Text('Use Photo', style: TextStyle(color: AppTheme.accent, fontSize: 17, fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            // Gallery button
                            GestureDetector(
                              onTap: () => _pickFromGallery(),
                              child: Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white.withValues(alpha: 0.1),
                                ),
                                child: const Icon(CupertinoIcons.photo, color: Colors.white, size: 24),
                              ),
                            ),
                            
                            // Shutter button
                            GestureDetector(
                              onTap: _isCapturing ? null : _capturePhoto,
                              child: Container(
                                width: 72,
                                height: 72,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 4),
                                  color: Colors.white.withValues(alpha: 0.1),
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

                            // Question Mark / Instructions Button
                            GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() => _showInstructions = true);
                              },
                              child: Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white.withValues(alpha: 0.1),
                                ),
                                child: const Icon(CupertinoIcons.question_circle, color: Colors.white, size: 24),
                              ),
                            ),
                          ],
                        ),
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: _showInstructions
                  ? _buildInstructionOverlay()
                  : const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }
}
