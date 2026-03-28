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

    history.insert(0, jsonEncode(newScan));
    await prefs.setStringList(_key, history);
  }

  // Get all scans
  static Future<List<Map<String, dynamic>>> getScans() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> history = prefs.getStringList(_key) ?? [];

    return history.map((e) => jsonDecode(e) as Map<String, dynamic>).toList();
  }

  // Delete a scan by timestamp
  static Future<void> deleteScan(String timestamp) async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> history = prefs.getStringList(_key) ?? [];

    history.removeWhere((e) {
      final decoded = jsonDecode(e) as Map<String, dynamic>;
      return decoded['timestamp'] == timestamp;
    });

    await prefs.setStringList(_key, history);
  }

  // Clear all scans
  static Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
