import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class EditableTitle extends StatefulWidget {
  final String initialName;
  final Function(String) onNameChanged;

  const EditableTitle({
    super.key, 
    required this.initialName, 
    required this.onNameChanged,
  });

  @override
  State<EditableTitle> createState() => _EditableTitleState();
}

class _EditableTitleState extends State<EditableTitle> {
  bool _isEditing = false;
  late TextEditingController _controller;
  late FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
    _focusNode = FocusNode();
    
    // Listen for focus loss to automatically save
    _focusNode.addListener(() {
      if (!_focusNode.hasFocus && _isEditing) {
        _submitName();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _submitName() {
    if (!mounted) return;
    setState(() => _isEditing = false);
    widget.onNameChanged(_controller.text); // Send new name to database
    HapticFeedback.lightImpact(); // Rule 3: Feedback that save occurred
  }

  @override
  Widget build(BuildContext context) {
    if (_isEditing) {
      // THE EDIT STATE: A sleek iOS text field
      return SizedBox(
        width: 200,
        height: 36,
        child: CupertinoTextField(
          controller: _controller,
          focusNode: _focusNode,
          autofocus: true,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          decoration: BoxDecoration(
            color: const Color(0xFF2C2C2E), // System Gray 5
            borderRadius: BorderRadius.circular(8),
          ),
          cursorColor: const Color(0xFF0A84FF),
          onSubmitted: (_) => _submitName(),
          textInputAction: TextInputAction.done,
        ),
      );
    }

    // THE VIEW STATE: Tappable text with a subtle edit hint
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        setState(() => _isEditing = true);
        HapticFeedback.selectionClick();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                _controller.text.isEmpty ? "Untitled Scan" : _controller.text,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white, 
                  fontWeight: FontWeight.bold, 
                  letterSpacing: 1.2
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Rule 3: Visual cue that this text is interactive
            Icon(CupertinoIcons.pencil, size: 16, color: Colors.white.withValues(alpha: 0.3)), 
          ],
        ),
      ),
    );
  }
}
