import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import '../../core/app_theme.dart';
import 'package:chess_vectors_flutter/chess_vectors_flutter.dart';

/// Top-mounted piece selection palette with "Pro Graphite" styling.
/// Supports both tap-to-select and drag-and-drop piece placement.
class PiecePaletteWidget extends StatelessWidget {
  final String? selectedPiece;
  final Function(String pieceKey) onPieceSelected;

  const PiecePaletteWidget({
    super.key,
    required this.selectedPiece,
    required this.onPieceSelected,
  });

  Widget _buildPieceKey(String code, String label) {
    final bool isSelected = selectedPiece == code;

    return GestureDetector(
      onTap: () => onPieceSelected(code),
      child: Column(
        children: [
          Draggable<String>(
            data: code,
            feedback: _getPieceIcon(code, 40),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isSelected ? AppTheme.accent : AppTheme.secondarySurface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isSelected ? Colors.white30 : Colors.transparent,
                  width: 1.5,
                ),
              ),
              child: _getPieceIcon(code, isSelected ? 32 : 28),
            ),
          ),
          if (isSelected)
            Container(
              margin: const EdgeInsets.only(top: 4),
              width: 4,
              height: 4,
              decoration: const BoxDecoration(
                color: AppTheme.accent,
                shape: BoxShape.circle,
              ),
            ),
        ],
      ),
    );
  }

  Widget _getPieceIcon(String code, double size) {
    if (code == 'trash') return Icon(CupertinoIcons.trash, color: AppTheme.error, size: size * 0.8);
    switch (code) {
      case 'K': return WhiteKing(size: size);
      case 'Q': return WhiteQueen(size: size);
      case 'R': return WhiteRook(size: size);
      case 'B': return WhiteBishop(size: size);
      case 'N': return WhiteKnight(size: size);
      case 'P': return WhitePawn(size: size);
      case 'k': return BlackKing(size: size);
      case 'q': return BlackQueen(size: size);
      case 'r': return BlackRook(size: size);
      case 'b': return BlackBishop(size: size);
      case 'n': return BlackKnight(size: size);
      case 'p': return BlackPawn(size: size);
      default: return const SizedBox();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildPieceKey('K', 'WK'),
              _buildPieceKey('Q', 'WQ'),
              _buildPieceKey('R', 'WR'),
              _buildPieceKey('B', 'WB'),
              _buildPieceKey('N', 'WN'),
              _buildPieceKey('P', 'WP'),
              _buildPieceKey('trash', 'DEL'),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildPieceKey('k', 'BK'),
              _buildPieceKey('q', 'BQ'),
              _buildPieceKey('r', 'BR'),
              _buildPieceKey('b', 'BB'),
              _buildPieceKey('n', 'BN'),
              _buildPieceKey('p', 'BP'),
              const SizedBox(width: 44), // Alignment spacer
            ],
          ),
        ],
      ),
    );
  }
}
