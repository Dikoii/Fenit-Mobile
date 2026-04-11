import 'package:flutter/material.dart';
import '../../core/app_theme.dart';
import 'package:chess_vectors_flutter/chess_vectors_flutter.dart';

/// A highly optimized chessboard grid that supports drag-and-drop interactions.
/// Renders an 8x8 grid with mathematical precision for piece alignment.
class BoardGridWidget extends StatelessWidget {
  final List<List<String>> board;
  final Function(int row, int col, String piece) onPieceDropped;
  final Function(int row, int col)? onSquareTapped;
  final GlobalKey? boundaryKey;

  const BoardGridWidget({
    super.key,
    required this.board,
    required this.onPieceDropped,
    this.onSquareTapped,
    this.boundaryKey,
  });

  Widget _getPieceWidget(String code, double size) {
    switch (code) {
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
    return AspectRatio(
      aspectRatio: 1.0,
      child: RepaintBoundary(
        key: boundaryKey,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: Colors.white10),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final squareSize = constraints.maxWidth / 8;
                return Stack(
                  children: [
                    // 1. Background Grid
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
                        final isLightSquare = (r + c) % 2 == 0;
                        final bgColor = isLightSquare ? AppTheme.boardLight : AppTheme.boardDark;
                        final textColor = isLightSquare ? AppTheme.boardDark : AppTheme.boardLight;

                        return Stack(
                          children: [
                            Container(color: bgColor),
                            // Draw rank (1-8) on the first column
                            if (c == 0)
                              Positioned(
                                top: 2,
                                left: 4,
                                child: Text(
                                  '${8 - r}',
                                  style: TextStyle(
                                    color: textColor,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            // Draw file (A-H) on the last row
                            if (r == 7)
                              Positioned(
                                bottom: 1,
                                right: 4,
                                child: Text(
                                  String.fromCharCode(97 + c), // 'a' to 'h'
                                  style: TextStyle(
                                    color: textColor,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                    // 2. Piece Overlay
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

                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            if (onSquareTapped != null) {
                              onSquareTapped!(r, c);
                            }
                          },
                          child: DragTarget<String>(
                            onWillAcceptWithDetails: (_) => true,
                            onAcceptWithDetails: (details) => onPieceDropped(r, c, details.data),
                            builder: (context, candidateData, rejectedData) {
                              return Center(
                                child: p.isEmpty 
                                    ? const SizedBox() 
                                    : Draggable<String>(
                                        data: 'board_${p}_${r}_$c',
                                        feedback: _getPieceWidget(p, squareSize * 0.9),
                                        childWhenDragging: Opacity(
                                          opacity: 0.3,
                                          child: _getPieceWidget(p, squareSize * 0.8),
                                        ),
                                        child: _getPieceWidget(p, squareSize * 0.8),
                                      ),
                              );
                            },
                          ),
                        );
                      },
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
