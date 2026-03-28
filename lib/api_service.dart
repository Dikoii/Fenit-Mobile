import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  // Replace with your laptop's actual local IPv4 address if testing on a physical device over WiFi
  // E.g., http://192.168.1.5:8000/predict/
  // If using Android Emulator pointing to localhost, use http://10.0.2.2:8000/predict/
  static final String _baseUrl = 'http://localhost:8000/predict/';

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
