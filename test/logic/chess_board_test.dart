import 'package:flutter_test/flutter_test.dart';
import 'package:fenit_mobile/logic/chess_board_logic.dart';

void main() {
  group('ChessBoardLogic Tests', () {
    test('Should correctly parse a standard starting FEN', () {
      const fen = 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';
      final board = ChessBoardLogic.parseFenPosition(fen);

      expect(board.length, 8);
      expect(board[0][0], 'r');
      expect(board[0][4], 'k');
      expect(board[7][4], 'K');
      expect(board[3][3], '');
    });

    test('Should correctly generate FEN from a board state', () {
      final board = List.generate(8, (_) => List.filled(8, ''));
      board[0][0] = 'r';
      board[0][4] = 'k';
      board[7][4] = 'K';

      final generatedFen = ChessBoardLogic.generateFenFromBoard(board);
      // FEN contains the board part + move metadata
      expect(generatedFen, 'r3k3/8/8/8/8/8/8/4K3 w - - 0 1');
    });

    test('Should handle empty squares correctly in generation', () {
      final board = List.generate(8, (_) => List.filled(8, ''));
      final generatedFen = ChessBoardLogic.generateFenFromBoard(board);
      expect(generatedFen, '8/8/8/8/8/8/8/8 w - - 0 1');
    });

    test('Should handle full rows correctly', () {
      final board = List.generate(8, (_) => List.filled(8, 'P'));
      final generatedFen = ChessBoardLogic.generateFenFromBoard(board);
      expect(generatedFen, 'PPPPPPPP/PPPPPPPP/PPPPPPPP/PPPPPPPP/PPPPPPPP/PPPPPPPP/PPPPPPPP/PPPPPPPP w - - 0 1');
    });
  });
}
