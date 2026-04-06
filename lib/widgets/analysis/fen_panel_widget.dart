import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import '../../core/app_theme.dart';

/// A compact, stylized display for the current board FEN notation.
/// Includes support for copying to the system clipboard and haptic feedback.
class FenPanelWidget extends StatefulWidget {
  final String fen;
  final VoidCallback onCopy;

  const FenPanelWidget({
    super.key,
    required this.fen,
    required this.onCopy,
  });

  @override
  State<FenPanelWidget> createState() => _FenPanelWidgetState();
}

class _FenPanelWidgetState extends State<FenPanelWidget> {
  bool _isCopied = false;

  void _handleCopy() {
    widget.onCopy();
    
    if (mounted) {
      setState(() => _isCopied = true);
      Future.delayed(const Duration(milliseconds: 1500), () {
        if (mounted) {
          setState(() => _isCopied = false);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'FEN NOTATION',
          style: TextStyle(
            color: Colors.grey,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 60,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  alignment: Alignment.centerLeft,
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Text(
                    widget.fen,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontFamily: 'Courier',
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            GestureDetector(
              onTap: _handleCopy,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _isCopied 
                      ? AppTheme.success.withValues(alpha: 0.15) 
                      : AppTheme.secondarySurface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _isCopied ? CupertinoIcons.checkmark_alt : CupertinoIcons.doc_on_clipboard,
                  color: _isCopied ? AppTheme.success : AppTheme.accent,
                  size: 20,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
