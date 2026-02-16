import 'dart:io';
import 'package:dio/dio.dart';

class ApiService {
  static final Dio _dio = Dio();
  // Replace with your actual backend URL
  static final String _baseUrl = 'https://your-backend-api.com/predict-fen';

  static Future<Map<String, dynamic>> uploadAndAnalyze(File image) async {
    try {
      // FormData formData = FormData.fromMap({
      //   'file': await MultipartFile.fromFile(image.path),
      // });

      // Simulating a network call for now since we don't have a real backend yet.
      // Uncomment the lines below when you have a server running.
      /*
      Response response = await _dio.post(_baseUrl, data: formData);
      return response.data; 
      */

      // Mock response for testing
      await Future.delayed(const Duration(seconds: 2));
      return {
        "fen": "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1",
        "best_move": "e2e4",
        "confidence": 0.95
      };
    } catch (e) {
      throw Exception('Failed to upload image: $e');
    }
  }
}
