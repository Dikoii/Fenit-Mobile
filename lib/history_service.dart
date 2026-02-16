import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class HistoryService {
  static const String _key = 'scan_history';

  // Save a new scan
  static Future<void> saveScan(String fen, String? imagePath) async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> history = prefs.getStringList(_key) ?? [];

    final newScan = {
      'fen': fen,
      'imagePath': imagePath ?? '',
      'timestamp': DateTime.now().toIso8601String(),
    };

    history.insert(0, jsonEncode(newScan)); // Add to top
    await prefs.setStringList(_key, history);
  }

  // Get all scans
  static Future<List<Map<String, dynamic>>> getScans() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> history = prefs.getStringList(_key) ?? [];

    return history.map((e) => jsonDecode(e) as Map<String, dynamic>).toList();
  }
}
