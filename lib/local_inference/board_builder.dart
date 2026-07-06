/// Port of the board-assembly + FEN logic in `Fenit/inference_eval.py`
/// (`process_single_image`, `estimate_board_from_pieces`,
/// `get_square_from_grid`, `board_to_fen`, and the orientation-rotation
/// block). Debug/visualization code is not ported — only what's needed to
/// go from decoded detections to a FEN string.
library;

import 'chess_board_processor.dart';
import 'detection.dart';
import 'geometry.dart';

/// Result of running the full board pipeline on one image's detections.
class BoardResult {
  final String? fen;
  final String? error;

  const BoardResult.success(this.fen) : error = null;
  const BoardResult.failure(this.error) : fen = null;
}

BoardResult buildFenFromDetections(List<Detection> detections) {
  // 1. Pick best board candidate (class 0, >=4 keypoints, highest conf).
  Detection? bestBoard;
  for (final d in detections) {
    if (!d.isBoard) continue;
    if (d.keypoints.length < 4) continue;
    if (bestBoard == null || d.confidence > bestBoard.confidence) {
      bestBoard = d;
    }
  }

  final pieces = detections.where((d) => !d.isBoard).toList();

  // 2. Estimate board from piece footprints (used as fallback, or to
  // provide piece points for dynamic corner expansion).
  final pieceBasePoints = <Point2D>[]; // mean of first 3 kpts, per piece
  final pieceExpansionPoints = <Point2D>[]; // all first-3 kpts, per piece

  for (final d in pieces) {
    if (d.keypoints.length < 3) continue;
    final base = d.keypoints.sublist(0, 3);
    final mx = base.fold(0.0, (s, p) => s + p.x) / base.length;
    final my = base.fold(0.0, (s, p) => s + p.y) / base.length;
    pieceBasePoints.add(Point2D(mx, my));
    pieceExpansionPoints.addAll(base);
  }

  List<Point2D>? boardCorners = bestBoard?.keypoints.sublist(0, 4);

  if (boardCorners == null && pieceBasePoints.length >= 4) {
    boardCorners = _estimateBoardFromPieces(pieceBasePoints);
  }

  if (boardCorners == null) {
    return const BoardResult.failure(
      'Could not detect board or generate FEN.',
    );
  }

  // 3. Warp + ideal grid.
  final processor = ChessBoardProcessor();
  final grid = processor.process(boardCorners, pieceExpansionPoints);
  final transform = processor.transformMatrix!;

  // 4. Assign each piece to a square.
  final board = List.generate(8, (_) => List.filled(8, '.'));
  final candidates = <_PlacedPiece>[];

  for (final d in pieces) {
    if (d.keypoints.length < 3) continue;
    final base = d.keypoints.sublist(0, 3);
    final mx = base.fold(0.0, (s, p) => s + p.x) / base.length;
    final my = base.fold(0.0, (s, p) => s + p.y) / base.length;

    final warped = transform.apply(Point2D(mx, my));
    final square = _getSquareFromGrid(
      warped.x,
      warped.y,
      grid.hGrid,
      grid.vGrid,
    );
    if (square == null) continue;

    final char = pieceMapping[d.classId];
    if (char == null) continue;

    candidates.add(
      _PlacedPiece(char: char, confidence: d.confidence, col: square.$1, row: square.$2),
    );
  }

  // Highest confidence wins on conflicts; first-come on a sorted-desc list.
  candidates.sort((a, b) => b.confidence.compareTo(a.confidence));
  for (final c in candidates) {
    if (board[c.row][c.col] == '.') {
      board[c.row][c.col] = c.char;
    }
  }

  final oriented = _applyOrientation(board);
  return BoardResult.success(_boardToFen(oriented));
}

class _PlacedPiece {
  final String char;
  final double confidence;
  final int col;
  final int row;
  _PlacedPiece({
    required this.char,
    required this.confidence,
    required this.col,
    required this.row,
  });
}

/// Estimates board corners from the min-area rect around piece footprints,
/// expanded 15% to include the squares/margins. Mirrors
/// `estimate_board_from_pieces`.
List<Point2D>? _estimateBoardFromPieces(List<Point2D> piecePoints) {
  if (piecePoints.length < 4) return null;

  final rect = minAreaRect(piecePoints);
  final expanded = RotatedRect(rect.center, rect.width * 1.15, rect.height * 1.15, rect.angleRad);
  return expanded.boxPoints();
}

/// Finds which (col, row), 0-7, a warped point falls into, with a 25px
/// snap-to-edge tolerance. Mirrors `get_square_from_grid`.
(int, int)? _getSquareFromGrid(
  double x,
  double y,
  List<double> hGrid,
  List<double> vGrid,
) {
  const marginTolerance = 25.0;
  int col = -1, row = -1;

  if (x >= vGrid.first && x < vGrid.last) {
    for (int i = 0; i < 8; i++) {
      if (vGrid[i] <= x && x < vGrid[i + 1]) {
        col = i;
        break;
      }
    }
  } else if (x >= vGrid.first - marginTolerance && x < vGrid.first) {
    col = 0;
  } else if (x >= vGrid.last && x < vGrid.last + marginTolerance) {
    col = 7;
  }

  if (y >= hGrid.first && y < hGrid.last) {
    for (int i = 0; i < 8; i++) {
      if (hGrid[i] <= y && y < hGrid[i + 1]) {
        row = i;
        break;
      }
    }
  } else if (y >= hGrid.first - marginTolerance && y < hGrid.first) {
    row = 0;
  } else if (y >= hGrid.last && y < hGrid.last + marginTolerance) {
    row = 7;
  }

  if (col == -1 || row == -1) return null;
  return (col, row);
}

/// Detects orientation from white/black piece centroids and rotates the
/// board so White is at the bottom (rank 1), matching the Python
/// "ORIENTATION LOGIC" block.
List<List<String>> _applyOrientation(List<List<String>> board) {
  double whiteY = 0, whiteX = 0, blackY = 0, blackX = 0;
  int whiteCount = 0, blackCount = 0;

  for (int r = 0; r < 8; r++) {
    for (int c = 0; c < 8; c++) {
      final ch = board[r][c];
      if (ch == '.') continue;
      final isUpper = ch == ch.toUpperCase();
      if (isUpper) {
        whiteY += r;
        whiteX += c;
        whiteCount++;
      } else {
        blackY += r;
        blackX += c;
        blackCount++;
      }
    }
  }

  if (whiteCount == 0 || blackCount == 0) return board;

  final avgWhiteY = whiteY / whiteCount;
  final avgBlackY = blackY / blackCount;
  final avgWhiteX = whiteX / whiteCount;
  final avgBlackX = blackX / blackCount;

  int rotation = 0;
  if ((avgWhiteY - avgBlackY).abs() > 2.0) {
    if (avgWhiteY < avgBlackY) rotation = 180; // White is Up -> flip
  } else if ((avgWhiteX - avgBlackX).abs() > 2.0) {
    rotation = avgWhiteX > avgBlackX ? 90 : 270;
  }

  if (rotation == 0) return board;

  final rotated = List.generate(8, (_) => List.filled(8, '.'));
  for (int r = 0; r < 8; r++) {
    for (int c = 0; c < 8; c++) {
      final ch = board[r][c];
      if (rotation == 90) {
        rotated[c][7 - r] = ch;
      } else if (rotation == 180) {
        rotated[7 - r][7 - c] = ch;
      } else if (rotation == 270) {
        rotated[7 - c][r] = ch;
      }
    }
  }
  return rotated;
}

String _boardToFen(List<List<String>> board) {
  final rows = <String>[];
  for (final row in board) {
    var empty = 0;
    final buf = StringBuffer();
    for (final cell in row) {
      if (cell == '.') {
        empty++;
      } else {
        if (empty > 0) {
          buf.write(empty);
          empty = 0;
        }
        buf.write(cell);
      }
    }
    if (empty > 0) buf.write(empty);
    rows.add(buf.toString());
  }
  return '${rows.join('/')} w - - 0 1';
}
