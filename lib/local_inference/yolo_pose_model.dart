/// Loads the exported YOLOv8-pose TFLite model and runs on-device
/// inference, decoding its raw output into [Detection]s in original-image
/// pixel space. Mirrors what `ultralytics.YOLO.__call__` does internally
/// (letterbox -> forward pass -> decode -> NMS -> unletterbox) for the
/// specific export produced by `Fenit/`'s `best.pt`.
///
/// Model IO (verified via `tf.lite.Interpreter` on the exported
/// `best_float32.tflite`):
///   input:  [1, 640, 640, 3] float32, NHWC, values normalized 0-1
///   output: [1, 29, 8400] float32 — per anchor: 4 box (cx,cy,w,h in
///           640-space) + 13 class confidences + 4 keypoints * (x,y,vis)
library;

import 'dart:typed_data';

import 'package:tflite_flutter/tflite_flutter.dart';

import 'detection.dart';
import 'geometry.dart';
import 'image_preprocess.dart';

const int _numClasses = 13;
const int _numKeypoints = 4;
const int _numAnchors = 8400;
const int _modelSize = 640;

class YoloPoseModel {
  final Interpreter _interpreter;

  YoloPoseModel._(this._interpreter);

  static Future<YoloPoseModel> loadFromAsset(String assetPath) async {
    final interpreter = await Interpreter.fromAsset(assetPath);
    return YoloPoseModel._(interpreter);
  }

  void close() => _interpreter.close();

  /// Runs the full pipeline on a captured photo's raw file bytes: letterbox
  /// preprocess -> inference -> decode -> per-class NMS -> unletterbox back
  /// to original-image pixel coordinates.
  List<Detection> detect(
    Uint8List fileBytes, {
    double confThreshold = 0.25,
    double iouThreshold = 0.7,
  }) {
    final letterbox = preprocessForModel(fileBytes, modelSize: _modelSize);

    final input = _toNhwcNestedList(letterbox.inputTensor);
    final output = List.generate(
      1,
      (_) => List.generate(
        4 + _numClasses + _numKeypoints * 3,
        (_) => List.filled(_numAnchors, 0.0),
      ),
    );

    _interpreter.run(input, output);

    final raw = _decode(output[0], confThreshold);
    final kept = _nmsPerClass(raw, iouThreshold);

    return kept
        .map((d) => _unletterboxDetection(d, letterbox))
        .toList();
  }

  List<List<List<List<double>>>> _toNhwcNestedList(Float32List flat) {
    var idx = 0;
    return [
      List.generate(
        _modelSize,
        (_) => List.generate(_modelSize, (_) {
          final pixel = [flat[idx], flat[idx + 1], flat[idx + 2]];
          idx += 3;
          return pixel;
        }),
      ),
    ];
  }

  List<Detection> _decode(List<List<double>> channels, double confThreshold) {
    final detections = <Detection>[];

    for (int a = 0; a < _numAnchors; a++) {
      final cx = channels[0][a];
      final cy = channels[1][a];
      final w = channels[2][a];
      final h = channels[3][a];

      int bestClass = -1;
      double bestConf = 0.0;
      for (int c = 0; c < _numClasses; c++) {
        final conf = channels[4 + c][a];
        if (conf > bestConf) {
          bestConf = conf;
          bestClass = c;
        }
      }
      if (bestClass == -1 || bestConf < confThreshold) continue;

      final keypoints = <Point2D>[];
      final kptBase = 4 + _numClasses;
      for (int k = 0; k < _numKeypoints; k++) {
        final kx = channels[kptBase + k * 3][a];
        final ky = channels[kptBase + k * 3 + 1][a];
        keypoints.add(Point2D(kx, ky));
      }

      detections.add(
        Detection(
          classId: bestClass,
          confidence: bestConf,
          x1: cx - w / 2,
          y1: cy - h / 2,
          x2: cx + w / 2,
          y2: cy + h / 2,
          keypoints: keypoints,
        ),
      );
    }

    return detections;
  }

  List<Detection> _nmsPerClass(List<Detection> detections, double iouThreshold) {
    final byClass = <int, List<Detection>>{};
    for (final d in detections) {
      byClass.putIfAbsent(d.classId, () => []).add(d);
    }

    final kept = <Detection>[];
    for (final group in byClass.values) {
      group.sort((a, b) => b.confidence.compareTo(a.confidence));
      final active = List<Detection>.from(group);

      while (active.isNotEmpty) {
        final best = active.removeAt(0);
        kept.add(best);
        active.removeWhere((d) => _iou(best, d) > iouThreshold);
      }
    }
    return kept;
  }

  double _iou(Detection a, Detection b) {
    final x1 = a.x1 > b.x1 ? a.x1 : b.x1;
    final y1 = a.y1 > b.y1 ? a.y1 : b.y1;
    final x2 = a.x2 < b.x2 ? a.x2 : b.x2;
    final y2 = a.y2 < b.y2 ? a.y2 : b.y2;

    final interW = (x2 - x1).clamp(0, double.infinity);
    final interH = (y2 - y1).clamp(0, double.infinity);
    final interArea = interW * interH;

    final areaA = (a.x2 - a.x1) * (a.y2 - a.y1);
    final areaB = (b.x2 - b.x1) * (b.y2 - b.y1);
    final unionArea = areaA + areaB - interArea;

    if (unionArea <= 0) return 0.0;
    return interArea / unionArea;
  }

  Detection _unletterboxDetection(Detection d, LetterboxResult lb) {
    final (x1, y1) = lb.unletterboxPoint(d.x1, d.y1);
    final (x2, y2) = lb.unletterboxPoint(d.x2, d.y2);
    final kpts = d.keypoints.map((p) {
      final (x, y) = lb.unletterboxPoint(p.x, p.y);
      return Point2D(x, y);
    }).toList();

    return Detection(
      classId: d.classId,
      confidence: d.confidence,
      x1: x1,
      y1: y1,
      x2: x2,
      y2: y2,
      keypoints: kpts,
    );
  }
}
