import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart'; // iOS Widgets
import 'package:flutter/services.dart';
import 'package:flutter_chess_board/flutter_chess_board.dart' hide Color;

class ResultScreen extends StatelessWidget {
  final String imagePath;
  final Map<String, dynamic> apiResult;

  const ResultScreen({super.key, required this.imagePath, required this.apiResult});

  @override
  Widget build(BuildContext context) {
    // Parse result
    String fen = apiResult['fen'] ?? "8/8/8/8/8/8/8/8 w - - 0 1";
    String bestMove = apiResult['best_move'] ?? "Evaluating...";
    
    ChessBoardController controller = ChessBoardController();
    try {
      controller.loadFen(fen);
    } catch (e) {
      print("FEN Error: $e");
    }

    return Scaffold(
      backgroundColor: Colors.black, // Dark Mode Background
      body: SafeArea(
        child: Column(
          children: [
            // 1. Custom Navigation Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(CupertinoIcons.xmark, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Text("ANALYSIS", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                  IconButton(
                    icon: const Icon(CupertinoIcons.share, color: Colors.white),
                    onPressed: () {},
                  ),
                ],
              ),
            ),

            // 2. The Board (Center Stage)
            Expanded(
              child: Container(
                margin: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(color: Colors.blue.withOpacity(0.2), blurRadius: 20, spreadRadius: 2)
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: ChessBoard(
                    controller: controller,
                    enableUserMoves: false,
                    boardColor: BoardColor.green, // Classic look
                  ),
                ),
              ),
            ),

            // 3. Info Card (Bottom Sheet style)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF1C1C1E), // iOS System Gray 6
                borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Best Move Indicator
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: const BoxDecoration(
                          color: Color(0xFF0A84FF),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(CupertinoIcons.arrow_up_right, color: Colors.white),
                      ),
                      const SizedBox(width: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("BEST MOVE", style: TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold)),
                          Text(bestMove, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  
                  // FEN String with Copy
                  const Text("FEN STRING", style: TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: () {
                       Clipboard.setData(ClipboardData(text: fen));
                       HapticFeedback.lightImpact();
                    },
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.black,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Text(
                        fen,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white70, fontFamily: 'Courier', fontSize: 13),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
