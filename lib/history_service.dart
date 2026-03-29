import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'models/scan_model.dart';

class HistoryService {
  static const String _key = 'scan_history';

  // Save a new scan and return its generated ID
  static Future<String> saveScan(String fen, String? imagePath, String title) async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> history = prefs.getStringList(_key) ?? [];
    
    final timestamp = DateTime.now().toIso8601String();
    final newScan = Scan(
      id: timestamp,
      fen: fen,
      imagePath: imagePath,
      title: title,
      timestamp: DateTime.parse(timestamp),
    );

    history.insert(0, jsonEncode(newScan.toJson()));
    await prefs.setStringList(_key, history);
    
    return timestamp;
  }

  // Update an existing scan
  static Future<void> updateScan(String scanId, {String? newFen, String? newTitle, String? newImagePath}) async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> history = prefs.getStringList(_key) ?? [];
    
    final index = history.indexWhere((e) {
      final decoded = jsonDecode(e) as Map<String, dynamic>;
      return (decoded['timestamp'] ?? decoded['id']) == scanId;
    });

    if (index != -1) {
      final existingScan = Scan.fromJson(jsonDecode(history[index]));
      final updatedScan = existingScan.copyWith(
        fen: newFen,
        title: newTitle,
        imagePath: newImagePath,
      );
      
      history[index] = jsonEncode(updatedScan.toJson());
      await prefs.setStringList(_key, history);
    }
  }

  // Get all scans
  static Future<List<Scan>> getScans() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> history = prefs.getStringList(_key) ?? [];

    return history.map((e) => Scan.fromJson(jsonDecode(e))).toList();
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
