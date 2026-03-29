import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;

import 'core/app_theme.dart';

class ApiService {
  static const String _baseUrl = AppConstants.apiBaseUrl;

  static Future<Map<String, dynamic>> uploadAndAnalyze(File image) async {
    try {
      var uri = Uri.parse(_baseUrl);

      var request = http.MultipartRequest('POST', uri)
        ..files.add(await http.MultipartFile.fromPath('file', image.path));

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        var jsonResponse = jsonDecode(response.body);
        if (jsonResponse['success'] == true) {
          // Returning a Map so it doesn't break `camera_screen.dart` and `result_screen.dart`
          return {"fen": jsonResponse['fen']};
        } else {
          throw Exception('API returned success: false - ${response.body}');
        }
      } else {
        throw Exception(
          'Failed to get FEN. Error: ${response.statusCode} - ${response.body}',
        );
      }
    } catch (e) {
      throw Exception('Failed to connect to API: $e');
    }
  }
}
