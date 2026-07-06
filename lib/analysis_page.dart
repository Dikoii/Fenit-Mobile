import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:camera/camera.dart';
import 'local_inference/local_analysis_service.dart';
import 'history_service.dart';
import 'widgets/editable_title.dart';
import 'package:url_launcher/url_launcher.dart';
import 'core/app_theme.dart';
import 'logic/chess_board_logic.dart';
import 'widgets/analysis/board_grid_widget.dart';
import 'widgets/analysis/piece_palette_widget.dart';
import 'widgets/analysis/fen_panel_widget.dart';

class AnalysisPage extends StatefulWidget {
  final String imagePath;
  final List<CameraDescription> cameras;
  final String? savedFen;
  final bool isFromGallery;
  final bool isBlankBoard;
  final String? scanTimestamp;
  final String? scanTitle;

  const AnalysisPage({
    super.key,
    required this.imagePath,
    required this.cameras,
    this.savedFen,
    this.isFromGallery = false,
    this.isBlankBoard = false,
    this.scanTimestamp,
    this.scanTitle,
  });

  @override
  State<AnalysisPage> createState() => _AnalysisPageState();
}

class _AnalysisPageState extends State<AnalysisPage> {
  String _fen = '8/8/8/8/8/8/8/8 w - - 0 1';
  bool _isLoading = true;
  double _confidence = 1.0;
  bool _isSaved = false;

  // Editor state
  String? _selectedPiece;

  late String _title;
  String? _currentScanId;

  final GlobalKey _boardKey = GlobalKey();

  Future<String?> _captureBoardThumbnail() async {
    try {
      final boundary =
          _boardKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) return null;

      final image = await boundary.toImage(pixelRatio: 2.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final pngBytes = byteData?.buffer.asUint8List();
      if (pngBytes == null) return null;

      final directory = await getApplicationDocumentsDirectory();
      final File imgFile = File(
        '${directory.path}/scan_thumb_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await imgFile.writeAsBytes(pngBytes);
      return imgFile.path;
    } catch (e) {
      return null;
    }
  }

  String _generateDefaultTitle() {
    final now = DateTime.now();
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return "Scan - ${months[now.month - 1]} ${now.day}, ${now.hour}:${now.minute.toString().padLeft(2, '0')}";
  }

  @override
  void initState() {
    super.initState();
    _title = widget.scanTitle ?? _generateDefaultTitle();
    _currentScanId = widget.scanTimestamp;

    if (widget.isBlankBoard) {
      _fen = '8/8/8/8/8/8/8/8 w - - 0 1';
      _isLoading = false;
      _isSaved = false;
    } else if (widget.isFromGallery && widget.savedFen != null) {
      _fen = widget.savedFen!;
      _isLoading = false;
      _isSaved = true;
    } else {
      _analyzeImage();
    }
  }

  // ─── ON-DEVICE ANALYSIS ─────────────────────────────────────────────

  Future<void> _analyzeImage() async {
    try {
      final result = await LocalAnalysisService.uploadAndAnalyze(File(widget.imagePath));
      if (mounted) {
        setState(() {
          _fen = result['fen'] ?? _fen;
          _confidence = (result['confidence'] ?? 1.0).toDouble();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showErrorDialog(e.toString());
      }
    }
  }

  void _showErrorDialog(String rawMessage) {
    // Clean up technical exception jargon
    final message = rawMessage.startsWith('Exception: ') 
        ? rawMessage.substring(11) 
        : rawMessage;

    showCupertinoDialog(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Analysis Failed'),
        content: Text(message),
        actions: [
          CupertinoDialogAction(
            child: const Text('Cancel'),
            onPressed: () => Navigator.pop(ctx),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            child: const Text('Try Again'),
            onPressed: () {
              Navigator.pop(ctx); // Close dialog
              setState(() => _isLoading = true);
              _analyzeImage(); // Retry
            },
          ),
        ],
      ),
    );
  }

  void _copyFen() {
    Clipboard.setData(ClipboardData(text: _fen));
    HapticFeedback.lightImpact();
    
    // Show iOS System Toast
    final overlay = Overlay.of(context);
    late OverlayEntry entry;
    
    entry = OverlayEntry(
      builder: (context) => Positioned(
        top: MediaQuery.of(context).padding.top + 12,
        left: 0,
        right: 0,
        child: SafeArea(
          child: Center(
            child: Material(
              color: Colors.transparent,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF1C1C1E),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.accent, width: 1),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(CupertinoIcons.checkmark_alt, color: Colors.white, size: 16),
                    const SizedBox(width: 8),
                    const Text(
                      'Copied to Clipboard',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    overlay.insert(entry);
    
    Future.delayed(const Duration(milliseconds: 1500), () {
      entry.remove();
    });
  }

  void _shareGeneral() async {
    HapticFeedback.mediumImpact();
    // This triggers the native iOS slide-up Share Sheet
    final box = context.findRenderObject() as RenderBox?;

    await Share.share(
      'Check out this chess position from Fenit: $_fen',
      subject: 'Chess Position FEN',
      sharePositionOrigin: box != null
          ? box.localToGlobal(Offset.zero) & box.size
          : null,
    );
  }

  Future<void> _openInLichess() async {
    HapticFeedback.lightImpact();
    final String encodedFen = Uri.encodeComponent(_fen);
    final Uri url = Uri.parse('https://lichess.org/analysis/$encodedFen');
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not launch Lichess')),
        );
      }
    }
  }

  Future<void> _openInChessCom() async {
    HapticFeedback.lightImpact();
    final String encodedFen = Uri.encodeComponent(_fen);
    final Uri url = Uri.parse('https://www.chess.com/analysis?fen=$encodedFen');
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not launch Chess.com')),
        );
      }
    }
  }

  void _showExportSheet() {
    HapticFeedback.mediumImpact();
    showCupertinoModalPopup<void>(
      context: context,
      builder: (BuildContext context) => CupertinoActionSheet(
        title: const Text('Export Position'),
        message: const Text('Where would you like to analyze this board?'),
        actions: <CupertinoActionSheetAction>[
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
              _shareGeneral();
            },
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(width: 10),
                Text('Share FEN...'),
              ],
            ),
          ),
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
              _openInLichess();
            },
            child: const Text('Open in Lichess'),
          ),
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
              _openInChessCom();
            },
            child: const Text('Open in Chess.com'),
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

  Future<void> _saveToGallery() async {
    HapticFeedback.mediumImpact();

    final capturedPath = await _captureBoardThumbnail();

    if (_currentScanId == null) {
      _currentScanId = await HistoryService.saveScan(
        _fen,
        capturedPath ?? widget.imagePath,
        _title,
      );
    } else {
      await HistoryService.updateScan(
        _currentScanId!,
        newFen: _fen,
        newTitle: _title,
        newImagePath: capturedPath,
      );
    }

    setState(() => _isSaved = true);
    
    // Redirect back to home after saving
    if (mounted) {
      Navigator.pop(context);
    }
  }

  Future<bool> _onBackPressed() async {
    final bool isEmptyBoard = _fen.startsWith('8/8/8/8/8/8/8/8');
    final bool hasUnsavedChanges = !_isSaved && _fen != widget.savedFen;

    if (!hasUnsavedChanges || isEmptyBoard) return true;

    // If they try to go back, show our native Alert instead
    _showExitConfirmationDialog(context);
    return false; // Don't pop yet, we handle it in the Dialog
  }

  void _showExitConfirmationDialog(BuildContext context) {
    showCupertinoDialog<void>(
      context: context,
      builder: (BuildContext context) => CupertinoAlertDialog(
        title: const Text('Unsaved Position'),
        content: const Text('Are you sure you want to discard your changes?'),
        actions: <CupertinoDialogAction>[
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () {
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Go back without saving
            },
            child: const Text('Discard'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(context),
            child: const Text('Keep Editing'),
          ),
        ],
      ),
    );
  }

  // ─── BOARD EDITOR LOGIC ────────────────────────────────────────────

  void _onPieceDropped(int row, int col, String pieceData) {
    HapticFeedback.lightImpact();
    final board = ChessBoardLogic.parseFenPosition(_fen);

    if (pieceData == 'trash') {
      board[row][col] = '';
    } else if (pieceData.startsWith('board_')) {
      final parts = pieceData.split('_');
      final fromRow = int.parse(parts[2]);
      final fromCol = int.parse(parts[3]);
      final piece = parts[1];
      board[fromRow][fromCol] = '';
      board[row][col] = piece;
    } else {
      board[row][col] = pieceData;
    }

    setState(() {
      _fen = ChessBoardLogic.generateFenFromBoard(board);
      _isSaved = false;
    });
  }

  void _onPalettePieceSelected(String pieceKey) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedPiece = (_selectedPiece == pieceKey) ? null : pieceKey;
    });
  }

  void _onSquareTapped(int row, int col) {
    if (_selectedPiece == null) return;
    
    HapticFeedback.lightImpact();
    final board = ChessBoardLogic.parseFenPosition(_fen);
    
    if (_selectedPiece == 'trash') {
      board[row][col] = '';
    } else {
      board[row][col] = _selectedPiece!;
    }
    
    setState(() {
      _fen = ChessBoardLogic.generateFenFromBoard(board);
      _isSaved = false;
    });
  }

  void _clearBoard() {
    showCupertinoDialog<void>(
      context: context,
      builder: (BuildContext context) => CupertinoAlertDialog(
        title: const Text('Clear Board'),
        content: const Text('Are you sure you want to clear all pieces from the board?'),
        actions: <CupertinoDialogAction>[
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () {
              Navigator.pop(context);
              HapticFeedback.mediumImpact();
              setState(() {
                _fen = '8/8/8/8/8/8/8/8 w - - 0 1';
                _isSaved = false;
              });
            },
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }

  void _resetBoard() {
    showCupertinoDialog<void>(
      context: context,
      builder: (BuildContext context) => CupertinoAlertDialog(
        title: const Text('Reset Board'),
        content: const Text('Revert to the standard starting position? This will overwrite your current board.'),
        actions: <CupertinoDialogAction>[
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () {
              Navigator.pop(context);
              HapticFeedback.mediumImpact();
              setState(() {
                _fen = 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';
                _isSaved = false;
              });
            },
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }

  // ─── UI ────────────────────────────────────────────────────────────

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
        resizeToAvoidBottomInset: false,
        body: SafeArea(
          maintainBottomViewPadding: true,
          child: DragTarget<String>(
            onWillAcceptWithDetails: (_) => true,
            onAcceptWithDetails: (details) {
              final draggedData = details.data;
              if (draggedData.startsWith('board_')) {
                final parts = draggedData.split('_');
                final fromRow = int.parse(parts[2]);
                final fromCol = int.parse(parts[3]);
                final board = ChessBoardLogic.parseFenPosition(_fen);
                board[fromRow][fromCol] = '';
                setState(
                  () => _fen = ChessBoardLogic.generateFenFromBoard(board),
                );
                HapticFeedback.lightImpact();
              }
            },
            builder: (context, candidateData, rejectedData) =>
                _isLoading ? _buildLoadingState() : _buildAnalysisContent(),
          ),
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
                  color: AppTheme.accent,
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
    final board = ChessBoardLogic.parseFenPosition(_fen);

    return Column(
      children: [
        _buildNavBar(),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      CupertinoButton(
                        padding: EdgeInsets.zero,
                        minSize: 32,
                        onPressed: _resetBoard,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(CupertinoIcons.refresh_thick, size: 16, color: AppTheme.accent),
                            const SizedBox(width: 4),
                            Text('Default Start', style: TextStyle(fontSize: 14, color: AppTheme.accent.withValues(alpha: 0.9))),
                          ],
                        ),
                      ),
                      CupertinoButton(
                        padding: EdgeInsets.zero,
                        minSize: 32,
                        onPressed: _clearBoard,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(CupertinoIcons.clear, size: 16, color: AppTheme.error.withValues(alpha: 0.8)),
                            const SizedBox(width: 4),
                            Text('Clear Board', style: TextStyle(fontSize: 14, color: AppTheme.error.withValues(alpha: 0.8))),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                PiecePaletteWidget(
                  selectedPiece: _selectedPiece,
                  onPieceSelected: _onPalettePieceSelected,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: BoardGridWidget(
                    board: board,
                    onPieceDropped: _onPieceDropped,
                    onSquareTapped: _onSquareTapped,
                    boundaryKey: _boardKey,
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        ),
        _buildBottomPanel(),
      ],
    );
  }

  Widget _buildBottomPanel() {
    final board = ChessBoardLogic.parseFenPosition(_fen);
    final warnings = ChessBoardLogic.getValidationWarnings(board);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Low confidence warning
          if (_confidence < 0.7)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.error.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(
                      CupertinoIcons.exclamationmark_triangle,
                      color: AppTheme.error,
                      size: 14,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Low confidence — consider retaking',
                      style: TextStyle(
                        color: AppTheme.error.withValues(alpha: 0.9),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
          if (warnings.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.error.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: Icon(
                        CupertinoIcons.exclamationmark_triangle,
                        color: AppTheme.error,
                        size: 14,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        warnings.join('\n'),
                        style: TextStyle(
                          color: AppTheme.error.withValues(alpha: 0.9),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          FenPanelWidget(fen: _fen, onCopy: _copyFen),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: CupertinoButton(
              padding: const EdgeInsets.symmetric(vertical: 12),
              color: _isSaved
                  ? AppTheme.success.withValues(alpha: 0.12)
                  : AppTheme.accent,
              borderRadius: BorderRadius.circular(14),
              onPressed: _isSaved ? null : _saveToGallery,
              child: Text(
                _isSaved ? 'Saved' : 'Save',
                style: TextStyle(
                  color: _isSaved ? AppTheme.success : Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }

  Widget _buildNavBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          CupertinoButton(
            padding: const EdgeInsets.all(8),
            onPressed: _isLoading 
                ? null 
                : () async {
                    final navigator = Navigator.of(context);
                    final shouldPop = await _onBackPressed();
                    if (shouldPop && mounted) {
                      navigator.pop();
                    }
                  },
            child: const Icon(
              CupertinoIcons.chevron_back,
              color: AppTheme.accent,
              size: 22,
            ),
          ),
          IgnorePointer(
            ignoring: _isLoading,
            child: Opacity(
              opacity: _isLoading ? 0.4 : 1.0,
              child: EditableTitle(
                initialName: _title,
                onNameChanged: (newName) async {
                  setState(() => _title = newName);
                  if (_currentScanId != null) {
                    await HistoryService.updateScan(
                      _currentScanId!,
                      newTitle: newName,
                    );
                  }
                },
              ),
            ),
          ),
          CupertinoButton(
            padding: const EdgeInsets.all(8),
            onPressed: _isLoading ? null : _showExportSheet,
            child: const Icon(
              CupertinoIcons.share,
              color: AppTheme.accent,
              size: 22,
            ),
          ),
        ],
      ),
    );
  }
}
