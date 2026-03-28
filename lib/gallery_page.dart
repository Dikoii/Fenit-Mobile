import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:camera/camera.dart';
import 'package:intl/intl.dart';
import 'history_service.dart';
import 'analysis_page.dart';

class GalleryPage extends StatefulWidget {
  final List<CameraDescription> cameras;
  const GalleryPage({super.key, required this.cameras});

  @override
  State<GalleryPage> createState() => _GalleryPageState();
}

class _GalleryPageState extends State<GalleryPage> {
  List<Map<String, dynamic>> _scans = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final scans = await HistoryService.getScans();
    if (mounted) {
      setState(() {
        _scans = scans;
        _isLoading = false;
      });
    }
  }

  Future<void> _deleteScan(int index) async {
    final scan = _scans[index];
    final timestamp = scan['timestamp'] as String;

    HapticFeedback.mediumImpact();

    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Delete Result?'),
        content: const Text('This action cannot be undone.'),
        actions: [
          CupertinoDialogAction(
            child: const Text('Cancel'),
            onPressed: () => Navigator.pop(ctx, false),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            child: const Text('Delete'),
            onPressed: () => Navigator.pop(ctx, true),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await HistoryService.deleteScan(timestamp);
      setState(() => _scans.removeAt(index));
      HapticFeedback.lightImpact();
    }
  }

  void _openResult(Map<String, dynamic> scan) {
    HapticFeedback.selectionClick();
    Navigator.push(
      context,
      CupertinoPageRoute(
        builder: (_) => AnalysisPage(
          imagePath: scan['imagePath'] ?? '',
          cameras: widget.cameras,
          savedFen: scan['fen'],
          isFromGallery: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: CustomScrollView(
        slivers: [
          // iOS-style navigation bar
          CupertinoSliverNavigationBar(
            largeTitle:
                const Text('Results', style: TextStyle(color: Colors.white)),
            backgroundColor: Colors.black,
            border: null,
            leading: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: const Icon(
                CupertinoIcons.chevron_back,
                color: Color(0xFF0A84FF),
              ),
            ),
          ),

          if (_isLoading)
            const SliverFillRemaining(
              child: Center(
                child: CupertinoActivityIndicator(
                  color: Color(0xFF0A84FF),
                  radius: 14,
                ),
              ),
            )
          else if (_scans.isEmpty)
            SliverFillRemaining(child: _buildEmptyState())
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.82,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) => _buildGridItem(index),
                  childCount: _scans.length,
                ),
              ),
            ),

          // Bottom padding
          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ],
      ),
    );
  }

  Widget _buildGridItem(int index) {
    final scan = _scans[index];
    final date = DateTime.parse(scan['timestamp']);
    final formattedDate = DateFormat('MMM d').format(date);
    final formattedTime = DateFormat('h:mm a').format(date);
    final imagePath = scan['imagePath'] as String?;
    final bool hasImage =
        imagePath != null && imagePath.isNotEmpty && File(imagePath).existsSync();

    return GestureDetector(
      onTap: () => _openResult(scan),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1C1C1E),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.05)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Image thumbnail
            Expanded(
              child: ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(16)),
                child: hasImage
                    ? Image.file(
                        File(imagePath),
                        fit: BoxFit.cover,
                      )
                    : Container(
                        color: const Color(0xFF2C2C2E),
                        child: const Center(
                          child: Icon(
                            CupertinoIcons.square_grid_2x2,
                            color: Colors.white24,
                            size: 36,
                          ),
                        ),
                      ),
              ),
            ),

            // Info row
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          formattedDate,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          formattedTime,
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Delete button
                  GestureDetector(
                    onTap: () => _deleteScan(index),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2C2C2E),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        CupertinoIcons.trash,
                        color: Color(0xFFFF453A),
                        size: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF1C1C1E),
            border: Border.all(color: Colors.white10),
          ),
          child: const Icon(
            CupertinoIcons.tray,
            size: 48,
            color: Colors.white24,
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'No Saved Results',
          style: TextStyle(
            color: Colors.white54,
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Scan a chess position to get started',
          style: TextStyle(color: Colors.grey[700], fontSize: 13),
        ),
      ],
    );
  }
}
