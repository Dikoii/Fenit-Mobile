import 'dart:io';
import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;

import 'core/app_theme.dart';

class ApiService {
  static const String _baseUrl = AppConstants.apiBaseUrl;

  static Future<Map<String, dynamic>> uploadAndAnalyze(File image) async {
    try {
      var uri = Uri.parse(_baseUrl);

      var request = http.MultipartRequest('POST', uri)
        ..files.add(await http.MultipartFile.fromPath('file', image.path));

      var streamedResponse = await request.send().timeout(const Duration(seconds: 20));
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        var jsonResponse = jsonDecode(response.body);
        if (jsonResponse['success'] == true) {
          // Returning a Map so it doesn't break `camera_screen.dart` and `result_screen.dart`
          return {"fen": jsonResponse['fen']};
        } else {
          throw Exception('The image couldn\'t be analyzed. Please ensure the chess board is clearly visible and try again.');
        }
      } else if (response.statusCode >= 400 && response.statusCode < 500) {
        throw Exception('We couldn\'t process this image. Please ensure the chess board is clearly visible and well-lit.');
      } else if (response.statusCode >= 500) {
        throw Exception('Our servers are currently experiencing issues. Please try again in a moment.');
      } else {
        throw Exception('Something went wrong while analyzing the position. Please try again.');
      }
    } on SocketException catch (_) {
      throw Exception('We couldn\'t reach the server. Please check your internet connection and try again.');
    } on TimeoutException catch (_) {
      throw Exception('The connection timed out. Please check your internet connection and try again.');
    } catch (e) {
      // If it's already one of our human-readable exceptions, re-throw it
      if (e.toString().startsWith('Exception: The') || 
          e.toString().startsWith('Exception: We') || 
          e.toString().startsWith('Exception: Our') || 
          e.toString().startsWith('Exception: Something')) {
        rethrow;
      }
      // Otherwise mask the technical error
      throw Exception('Something went wrong while analyzing the position. Please try again.');
    }
  }
}
