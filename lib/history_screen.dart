import 'dart:io';
import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:camera/camera.dart';

import 'widgets/mini_board_thumbnail.dart';
import 'camera_screen.dart';
import 'analysis_page.dart';
import 'history_service.dart';
import 'models/scan_model.dart';
import 'core/app_theme.dart';

class HistoryScreen extends StatefulWidget {
  final List<CameraDescription> cameras;
  
  const HistoryScreen({super.key, required this.cameras});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<Scan> _savedScans = [];
  bool _isLoading = true;
  bool _isGridView = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final history = await HistoryService.getScans();
    if (mounted) {
      setState(() {
        _savedScans = history;
        _isLoading = false;
      });
    }
  }

  void _openCamera() async {
    final String? resultPath = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (context) => CameraScreen(cameras: widget.cameras),
        fullscreenDialog: true, 
      ),
    );
    if (resultPath != null && mounted) {
      // Refresh history when coming back in case they saved it!
      _loadHistory();
      
      // Navigate to analysis page
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => AnalysisPage(
            imagePath: resultPath, // It might be a gallery image or camera capture
            cameras: widget.cameras,
          ),
        ),
      ).then((_) => _loadHistory());
    }
  }

  void _openAnalysis(String fen, String timestamp, String title) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AnalysisPage(
          imagePath: '',
          savedFen: fen,
          isFromGallery: true,
          cameras: widget.cameras,
          scanTimestamp: timestamp,
          scanTitle: title,
        ),
      ),
    ).then((_) => _loadHistory()); // Refresh history on return
  }

  void _showScanContextMenu(Scan scan) {
    HapticFeedback.heavyImpact();
    showCupertinoModalPopup<void>(
      context: context,
      builder: (BuildContext context) => CupertinoActionSheet(
        title: Text(scan.title),
        message: const Text('Manage your saved analysis'),
        actions: <CupertinoActionSheetAction>[
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
              _renameScan(scan);
            },
            child: const Text('Rename'),
          ),
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () {
              Navigator.pop(context);
              _deleteScan(scan);
            },
            child: const Text('Delete'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ),
    );
  }

  void _renameScan(Scan scan) {
    String newTitle = scan.title;
    showCupertinoDialog<void>(
      context: context,
      builder: (BuildContext context) => CupertinoAlertDialog(
        title: const Text('Rename Scan'),
        content: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: CupertinoTextField(
            autofocus: true,
            controller: TextEditingController(text: scan.title),
            style: const TextStyle(color: Colors.white),
            onChanged: (value) => newTitle = value,
          ),
        ),
        actions: <CupertinoDialogAction>[
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () async {
              Navigator.pop(context);
              if (newTitle.trim().isNotEmpty && newTitle != scan.title) {
                await HistoryService.updateScan(scan.id, newTitle: newTitle.trim());
                _loadHistory();
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteScan(Scan scan) async {
    // If the timestamp string was used for the ID, we pass it down
    await HistoryService.deleteScan(scan.id);
    _loadHistory();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              CupertinoSliverNavigationBar(
                largeTitle: const Text('Fenit', style: TextStyle(color: Colors.white)),
                backgroundColor: Colors.black,
                border: null,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        setState(() {
                          _isGridView = !_isGridView;
                        });
                      },
                      child: Icon(
                        _isGridView ? CupertinoIcons.list_bullet : CupertinoIcons.square_grid_2x2,
                        color: const Color(0xFF0A84FF),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 8),
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => AnalysisPage(
                              imagePath: '',
                              cameras: widget.cameras,
                              isBlankBoard: true,
                            ),
                          ),
                        ).then((_) => _loadHistory());
                      },
                      child: const Icon(CupertinoIcons.add, color: Color(0xFF0A84FF), size: 28),
                    ),
                  ],
                ),
              ),
              if (_isLoading)
                const SliverFillRemaining(
                  child: Center(child: CupertinoActivityIndicator()),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 120),
                  sliver: _savedScans.isEmpty 
                      ? _buildEmptyState() 
                      : (_isGridView ? _buildHistoryGrid() : _buildHistoryList()),
                ),
            ],
          ),
          Positioned(
            bottom: 0, left: 0, right: 0,
            child: ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: Container(
                  padding: const EdgeInsets.only(top: 16, bottom: 32, left: 24, right: 24),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.6),
                    border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.1), width: 0.5)),
                  ),
                  child: CupertinoButton(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    color: const Color(0xFF0A84FF),
                    borderRadius: BorderRadius.circular(16),
                    onPressed: _openCamera,
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(CupertinoIcons.camera, color: Colors.white),
                        SizedBox(width: 8),
                        Text("New Scan", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryGrid() {
    return SliverGrid(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        childAspectRatio: 0.7,
      ),
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          final scan = _savedScans[index];
          final dt = scan.timestamp;
          final dateStr = '${dt.month}/${dt.day}/${dt.year}';
          final timeStr = '${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';

          final titleStr = scan.title;

          return GestureDetector(
            onTap: () => _openAnalysis(scan.fen, scan.id, titleStr),
            onLongPress: () => _showScanContextMenu(scan),
            child: Container(
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AspectRatio(
                    aspectRatio: 1.0,
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                      child: SizedBox(
                        width: double.infinity,
                        child: (scan.imagePath != null && 
                                scan.imagePath!.isNotEmpty && 
                                File(scan.imagePath!).existsSync())
                            ? Image.file(
                                File(scan.imagePath!),
                                fit: BoxFit.contain,
                              )
                            : MiniBoardThumbnail(fen: scan.fen), 
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(titleStr, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text('$dateStr • $timeStr', style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
        childCount: _savedScans.length,
      ),
    );
  }

  Widget _buildEmptyState() {
    return SliverFillRemaining(
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(CupertinoIcons.doc_text_viewfinder, size: 64, color: Colors.white.withValues(alpha: 0.2)),
            const SizedBox(height: 16),
            const Text("No Scans Yet", style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text("Tap the button below to analyze your first position.", style: TextStyle(color: Colors.white.withValues(alpha: 0.5))),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryList() {
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          final scan = _savedScans[index];
          final dt = scan.timestamp;
          final dateStr = '${dt.month}/${dt.day}/${dt.year}';
          final timeStr = '${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';

          final titleStr = scan.title;

          return GestureDetector(
            onTap: () => _openAnalysis(scan.fen, scan.id, titleStr),
            onLongPress: () => _showScanContextMenu(scan),
            child: Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 70,
                    height: 70,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: (scan.imagePath != null && 
                              scan.imagePath!.isNotEmpty && 
                              File(scan.imagePath!).existsSync())
                          ? Image.file(
                              File(scan.imagePath!),
                              fit: BoxFit.cover,
                            )
                          : MiniBoardThumbnail(fen: scan.fen), 
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(titleStr, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text('$dateStr • $timeStr', style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 13)),
                        const SizedBox(height: 4),
                        Text(scan.fen.split(' ')[0], maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white.withValues(alpha: 0.3), fontSize: 11, fontFamily: 'monospace')),
                      ],
                    ),
                  ),
                  Icon(CupertinoIcons.chevron_forward, color: Colors.white.withValues(alpha: 0.2), size: 18),
                ],
              ),
            ),
          );
        },
        childCount: _savedScans.length,
      ),
    );
  }
}
