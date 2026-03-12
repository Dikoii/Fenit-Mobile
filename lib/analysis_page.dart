import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_chess_board/flutter_chess_board.dart' hide Color;
import 'package:share_plus/share_plus.dart';
import 'package:camera/camera.dart';
import 'api_service.dart';
import 'history_service.dart';
import 'gallery_page.dart';
import 'home_page.dart';

class AnalysisPage extends StatefulWidget {
  final String imagePath;
  final List<CameraDescription> cameras;
  // For loading saved results from gallery
  final String? savedFen;
  final bool isFromGallery;

  const AnalysisPage({
    super.key,
    required this.imagePath,
    required this.cameras,
    this.savedFen,
    this.isFromGallery = false,
  });

  @override
  State<AnalysisPage> createState() => _AnalysisPageState();
}

class _AnalysisPageState extends State<AnalysisPage> {
  late ChessBoardController _boardController;
  String _fen = '8/8/8/8/8/8/8/8 w - - 0 1';
  bool _isLoading = true;
  double _confidence = 1.0;
  bool _isSaved = false;

  @override
  void initState() {
    super.initState();
    _boardController = ChessBoardController();

    if (widget.isFromGallery && widget.savedFen != null) {
      // Loading from saved gallery item
      _fen = widget.savedFen!;
      _isLoading = false;
      _isSaved = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        try {
          _boardController.loadFen(_fen);
        } catch (e) {
          debugPrint('FEN load error: $e');
        }
      });
    } else {
      // New image — analyze via API
      _analyzeImage();
    }
  }

  Future<void> _analyzeImage() async {
    try {
      final result = await ApiService.uploadAndAnalyze(File(widget.imagePath));
      if (mounted) {
        setState(() {
          _fen = result['fen'] ?? _fen;
          _confidence = (result['confidence'] ?? 1.0).toDouble();
          _isLoading = false;
        });
        try {
          _boardController.loadFen(_fen);
        } catch (e) {
          debugPrint('FEN load error: $e');
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showErrorDialog(e.toString());
      }
    }
  }

  void _showErrorDialog(String message) {
    showCupertinoDialog(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Analysis Failed'),
        content: Text(message),
        actions: [
          CupertinoDialogAction(
            child: const Text('OK'),
            onPressed: () => Navigator.pop(ctx),
          ),
        ],
      ),
    );
  }

  void _onBoardChanged() {
    // Update FEN when pieces are moved
    final currentFen = _boardController.getFen();
    if (currentFen != null && mounted) {
      setState(() {
        _fen = currentFen;
      });
    }
  }

  void _copyFen() {
    Clipboard.setData(ClipboardData(text: _fen));
    HapticFeedback.lightImpact();

    // Show brief toast via overlay
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('FEN copied to clipboard'),
        backgroundColor: const Color(0xFF1C1C1E),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  void _shareGeneral() {
    Share.share('Chess Position FEN: $_fen');
  }

  void _shareWhatsApp() async {
    // General share with pre-filled text (WhatsApp will be an option)
    Share.share('Check out this chess position!\n\nFEN: $_fen');
  }

  void _shareEmail() {
    Share.share(
      'Chess Position FEN:\n\n$_fen',
      subject: 'Chess Position from Fenit',
    );
  }

  Future<void> _saveToGallery() async {
    HapticFeedback.mediumImpact();
    await HistoryService.saveScan(_fen, widget.imagePath);
    setState(() => _isSaved = true);

    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        CupertinoPageRoute(
          builder: (_) => GalleryPage(cameras: widget.cameras),
        ),
        (route) => false,
      );
      // Push home beneath so back from gallery goes home
      Navigator.push(
        context,
        CupertinoPageRoute(
          builder: (_) => HomePage(cameras: widget.cameras),
        ),
      );
      Navigator.push(
        context,
        CupertinoPageRoute(
          builder: (_) => GalleryPage(cameras: widget.cameras),
        ),
      );
    }
  }

  Future<bool> _onBackPressed() async {
    if (_isSaved || widget.isFromGallery) {
      return true; // Already saved or just viewing, allow back
    }

    final result = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Save Result?'),
        content: const Text(
          'Do you want to save this analysis before leaving?',
        ),
        actions: [
          CupertinoDialogAction(
            isDestructiveAction: true,
            child: const Text('Discard'),
            onPressed: () => Navigator.pop(ctx, false),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            child: const Text('Save'),
            onPressed: () => Navigator.pop(ctx, true),
          ),
        ],
      ),
    );

    if (result == true) {
      await HistoryService.saveScan(_fen, widget.imagePath);
    }
    return true; // Allow pop
  }

  void _retakePhoto() {
    Navigator.pop(context); // Go back to HomePage/Camera
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldPop = await _onBackPressed();
        if (shouldPop && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: _isLoading ? _buildLoadingState() : _buildAnalysisContent(),
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Column(
      children: [
        _buildNavBar(),
        Expanded(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CupertinoActivityIndicator(
                  radius: 20,
                  color: Color(0xFF0A84FF),
                ),
                const SizedBox(height: 20),
                Text(
                  'Analyzing position...',
                  style: TextStyle(color: Colors.grey[500], fontSize: 15),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAnalysisContent() {
    return Column(
      children: [
        _buildNavBar(),

        // Chess Board
        Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0A84FF).withOpacity(0.15),
                  blurRadius: 24,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: ChessBoard(
                controller: _boardController,
                enableUserMoves: true,
                boardColor: BoardColor.green,
                onMove: () => _onBoardChanged(),
              ),
            ),
          ),
        ),

        // Bottom panel
        Container(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          decoration: const BoxDecoration(
            color: Color(0xFF1C1C1E),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Retake button (conditional)
              if (_confidence < 0.7)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: CupertinoButton(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    color: const Color(0xFFFF453A),
                    borderRadius: BorderRadius.circular(10),
                    onPressed: _retakePhoto,
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(CupertinoIcons.camera, size: 16),
                        SizedBox(width: 6),
                        Text(
                          'Low confidence — Retake photo',
                          style: TextStyle(fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ),

              // FEN label + copy
              const Text(
                'FEN STRING',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.black,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Text(
                        _fen,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontFamily: 'Courier',
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _copyFen,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2C2C2E),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        CupertinoIcons.doc_on_clipboard,
                        color: Color(0xFF0A84FF),
                        size: 18,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Share buttons row
              Row(
                children: [
                  _buildShareButton(
                    icon: CupertinoIcons.chat_bubble_fill,
                    label: 'Message',
                    onTap: _shareWhatsApp,
                  ),
                  const SizedBox(width: 10),
                  _buildShareButton(
                    icon: CupertinoIcons.mail_solid,
                    label: 'Email',
                    onTap: _shareEmail,
                  ),
                  const SizedBox(width: 10),
                  _buildShareButton(
                    icon: CupertinoIcons.share,
                    label: 'Share',
                    onTap: _shareGeneral,
                  ),
                  const Spacer(),
                  // Save to Gallery
                  if (!_isSaved)
                    GestureDetector(
                      onTap: _saveToGallery,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF0A84FF), Color(0xFF5E5CE6)],
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              CupertinoIcons.tray_arrow_down_fill,
                              color: Colors.white,
                              size: 16,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Save',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF30D158).withOpacity(0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            CupertinoIcons.checkmark_circle_fill,
                            color: Color(0xFF30D158),
                            size: 16,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Saved',
                            style: TextStyle(
                              color: Color(0xFF30D158),
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNavBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: () async {
              final shouldPop = await _onBackPressed();
              if (shouldPop && context.mounted) {
                Navigator.of(context).pop();
              }
            },
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF1C1C1E),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                CupertinoIcons.chevron_back,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
          const Text(
            'ANALYSIS',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 15,
              letterSpacing: 1.2,
            ),
          ),
          GestureDetector(
            onTap: _shareGeneral,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF1C1C1E),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                CupertinoIcons.share,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShareButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF2C2C2E),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white70, size: 14),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
