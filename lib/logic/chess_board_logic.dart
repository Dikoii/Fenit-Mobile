/// Pure business logic for chess board state management.
/// Handles FEN parsing, board generation, and validation.
class ChessBoardLogic {
  /// Parse FEN position string into 8x8 grid
  static List<List<String>> parseFenPosition(String fen) {
    final position = fen.split(' ')[0];
    final rows = position.split('/');
    List<List<String>> board = [];
    for (final row in rows) {
      List<String> boardRow = [];
      for (int i = 0; i < row.length; i++) {
        final c = row[i];
        final num = int.tryParse(c);
        if (num != null) {
          boardRow.addAll(List.filled(num, ''));
        } else {
          boardRow.add(c);
        }
      }
      while (boardRow.length < 8) {
        boardRow.add('');
      }
      board.add(boardRow.sublist(0, 8));
    }
    while (board.length < 8) {
      board.add(List.filled(8, ''));
    }
    return board;
  }

  /// Generate FEN position string from 8x8 grid
  static String generateFenFromBoard(List<List<String>> board) {
    String fen = "";
    for (int r = 0; r < 8; r++) {
      int emptyCount = 0;
      for (int c = 0; c < 8; c++) {
        final piece = board[r][c];
        if (piece.isEmpty) {
          emptyCount++;
        } else {
          if (emptyCount > 0) {
            fen += emptyCount.toString();
            emptyCount = 0;
          }
          fen += piece;
        }
      }
      if (emptyCount > 0) {
        fen += emptyCount.toString();
      }
      if (r < 7) fen += "/";
    }
    return '$fen w - - 0 1';
  }

  /// Validates if a FEN string is at least structurally plausible for the board
  static bool isValidFen(String fen) {
    // Simple structural check
    final parts = fen.split(' ');
    if (parts.isEmpty) return false;
    final rows = parts[0].split('/');
    return rows.length == 8;
  }

  /// Evaluates board state and returns a list of human-readable warnings
  static List<String> getValidationWarnings(List<List<String>> board) {
    int whiteKings = 0;
    int blackKings = 0;
    bool pawnOnFirstOrEighth = false;

    for (int r = 0; r < 8; r++) {
      for (int c = 0; c < 8; c++) {
        final p = board[r][c];
        if (p == 'K') whiteKings++;
        if (p == 'k') blackKings++;
        if ((r == 0 || r == 7) && (p == 'P' || p == 'p')) {
          pawnOnFirstOrEighth = true;
        }
      }
    }

    List<String> warnings = [];
    if (whiteKings == 0) {
      warnings.add('Missing White King');
    } else if (whiteKings > 1) {
      warnings.add('Too many White Kings ($whiteKings)');
    }

    if (blackKings == 0) {
      warnings.add('Missing Black King');
    } else if (blackKings > 1) {
      warnings.add('Too many Black Kings ($blackKings)');
    }

    if (pawnOnFirstOrEighth) warnings.add('Pawns cannot be on the 1st or 8th rank');

    return warnings;
  }
}
