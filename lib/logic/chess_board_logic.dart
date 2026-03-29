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
}
