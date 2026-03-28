import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:camera/camera.dart';
import 'package:image_picker/image_picker.dart';
import 'camera_screen.dart';
import 'analysis_page.dart';
import 'gallery_page.dart';
import 'api_service.dart';

class HomePage extends StatefulWidget {
  final List<CameraDescription> cameras;
  const HomePage({super.key, required this.cameras});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final ImagePicker _picker = ImagePicker();

  // Left button: pick from gallery → analyze
  Future<void> _pickFromGallery() async {
    final XFile? pickedFile =
        await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile == null) return;

    HapticFeedback.mediumImpact();
    if (mounted) {
      Navigator.push(
        context,
        CupertinoPageRoute(
          builder: (_) => AnalysisPage(
            imagePath: pickedFile.path,
            cameras: widget.cameras,
          ),
        ),
      );
    }
  }

  // Middle button: open camera → capture → analyze
  Future<void> _openCamera() async {
    HapticFeedback.mediumImpact();
    final String? capturedPath = await Navigator.push<String>(
      context,
      CupertinoPageRoute(
        fullscreenDialog: true,
        builder: (_) => CameraScreen(cameras: widget.cameras),
      ),
    );

    if (capturedPath != null && mounted) {
      Navigator.push(
        context,
        CupertinoPageRoute(
          builder: (_) => AnalysisPage(
            imagePath: capturedPath,
            cameras: widget.cameras,
          ),
        ),
      );
    }
  }

  // Right button: go to gallery
  void _openGallery() {
    HapticFeedback.mediumImpact();
    Navigator.push(
      context,
      CupertinoPageRoute(
        builder: (_) => GalleryPage(cameras: widget.cameras),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            // Top: App title
            const SizedBox(height: 20),
            const Text(
              'Fenit',
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Chess Position Scanner',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 13,
                letterSpacing: 0.5,
              ),
            ),

            // Center: Camera preview area
            Expanded(
              child: Center(
                child: Container(
                  width: 280,
                  height: 280,
                  margin: const EdgeInsets.symmetric(vertical: 40),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1C1C1E),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white10, width: 1),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0A84FF).withOpacity(0.08),
                        blurRadius: 40,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF2C2C2E),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: const Icon(
                          CupertinoIcons.camera_viewfinder,
                          size: 36,
                          color: Color(0xFF0A84FF),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Scan a chess position',
                        style: TextStyle(
                          color: Colors.grey[500],
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Take a photo or choose from gallery',
                        style: TextStyle(
                          color: Colors.grey[700],
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Bottom: Three action buttons
            Padding(
              padding: const EdgeInsets.only(bottom: 60),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Left: Gallery Picker
                  _buildActionButton(
                    icon: CupertinoIcons.photo_on_rectangle,
                    label: 'Gallery',
                    onTap: _pickFromGallery,
                  ),

                  // Center: Camera (larger, primary)
                  _buildPrimaryButton(
                    onTap: _openCamera,
                  ),

                  // Right: Saved Results
                  _buildActionButton(
                    icon: CupertinoIcons.square_grid_2x2,
                    label: 'Results',
                    onTap: _openGallery,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: const Color(0xFF1C1C1E),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white10),
            ),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              color: Colors.grey[500],
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrimaryButton({required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF0A84FF), Color(0xFF5E5CE6)],
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0A84FF).withOpacity(0.4),
                  blurRadius: 20,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: const Icon(
              CupertinoIcons.camera_fill,
              color: Colors.white,
              size: 30,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Scan',
            style: TextStyle(
              color: Colors.grey[500],
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
