import 'geometry.dart';

/// One decoded YOLO-pose detection, in original-image pixel coordinates
/// (after undoing letterbox resize). Mirrors what `results.boxes`/
/// `results.keypoints` gives per-detection in `inference_eval.py`.
class Detection {
  final int classId; // 0 = Board, 1..12 = pieces (see pieceMapping)
  final double confidence;
  final double x1, y1, x2, y2; // box, original-image pixel space
  final List<Point2D> keypoints; // original-image pixel space

  const Detection({
    required this.classId,
    required this.confidence,
    required this.x1,
    required this.y1,
    required this.x2,
    required this.y2,
    required this.keypoints,
  });

  bool get isBoard => classId == 0;
}

/// Matches `get_piece_mapping()` in `Fenit/inference_eval.py`.
const Map<int, String> pieceMapping = {
  1: 'K',
  2: 'P',
  3: 'p',
  4: 'k',
  5: 'Q',
  6: 'B',
  7: 'N',
  8: 'R',
  9: 'b',
  10: 'r',
  11: 'n',
  12: 'q',
};
