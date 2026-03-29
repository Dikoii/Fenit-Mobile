import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../logic/chess_board_logic.dart';
import 'package:chess_vectors_flutter/chess_vectors_flutter.dart';

/// A lightweight, static board renderer for history previews and thumbnails.
/// Consumes [ChessBoardLogic] to ensure consistent rendering across the app.
class MiniBoardThumbnail extends StatelessWidget {
  final String fen;
  
  const MiniBoardThumbnail({super.key, required this.fen});

  Widget _getPieceWidget(String p, double size) {
    switch (p) {
      case 'P': return WhitePawn(size: size);
      case 'R': return WhiteRook(size: size);
      case 'N': return WhiteKnight(size: size);
      case 'B': return WhiteBishop(size: size);
      case 'Q': return WhiteQueen(size: size);
      case 'K': return WhiteKing(size: size);
      case 'p': return BlackPawn(size: size);
      case 'r': return BlackRook(size: size);
      case 'n': return BlackKnight(size: size);
      case 'b': return BlackBishop(size: size);
      case 'q': return BlackQueen(size: size);
      case 'k': return BlackKing(size: size);
      default: return const SizedBox();
    }
  }

  @override
  Widget build(BuildContext context) {
    final board = ChessBoardLogic.parseFenPosition(fen);

    return AbsorbPointer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final squareSize = constraints.maxWidth / 8;
          return Stack(
            children: [
              // 1. Board Background
              GridView.builder(
                padding: EdgeInsets.zero,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 8,
                ),
                itemCount: 64,
                itemBuilder: (context, index) {
                  final r = index ~/ 8;
                  final c = index % 8;
                  return Container(
                    color: (r + c) % 2 == 0 
                        ? AppTheme.boardLight 
                        : AppTheme.boardDark,
                  );
                },
              ),
              // 2. Pieces
              GridView.builder(
                padding: EdgeInsets.zero,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 8,
                ),
                itemCount: 64,
                itemBuilder: (context, index) {
                  final r = index ~/ 8;
                  final c = index % 8;
                  final p = board[r][c];
                  if (p.isEmpty) return const SizedBox();
                  return Center(
                    child: _getPieceWidget(p, squareSize * 0.8),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}
