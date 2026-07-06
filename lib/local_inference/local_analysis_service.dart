/// On-device replacement for `ApiService.uploadAndAnalyze` — runs the
/// YOLO-pose TFLite model and chess-board geometry pipeline entirely on
/// the phone, no network call. Keeps the same {"fen": ...} return contract
/// and human-readable Exception messages so `analysis_page.dart` doesn't
/// need to change its error handling.
library;

import 'dart:io';

import 'board_builder.dart';
import 'yolo_pose_model.dart';

class LocalAnalysisService {
  static const String modelAsset = 'assets/models/best_float16.tflite';

  static Future<YoloPoseModel>? _modelLoading;

  static Future<YoloPoseModel> _getModel() {
    return _modelLoading ??= YoloPoseModel.loadFromAsset(modelAsset);
  }

  static Future<Map<String, dynamic>> uploadAndAnalyze(File image) async {
    try {
      final model = await _getModel();
      final bytes = await image.readAsBytes();
      final detections = model.detect(bytes);
      final result = buildFenFromDetections(detections);

      if (result.fen != null) {
        return {'fen': result.fen};
      }
      throw Exception(
        'The image couldn\'t be analyzed. Please ensure the chess board is clearly visible and try again.',
      );
    } catch (e) {
      if (e.toString().startsWith('Exception: ')) rethrow;
      throw Exception(
        'Something went wrong while analyzing the position. Please try again.',
      );
    }
  }
}
