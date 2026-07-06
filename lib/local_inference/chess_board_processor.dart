/// Port of `Fenit/chess_board.py`'s `ChessBoardProcessor` (geometric grid
/// method only — the default and only method used at inference time by the
/// server; the Canny/Hough fallback path is not ported since it's unused in
/// production).
library;

import 'dart:math' as math;

import 'geometry.dart';

class GridLine {
  final double rho; // offset along the axis perpendicular to the line
  const GridLine(this.rho);
}

class ChessBoardProcessor {
  static const double targetSize = 500.0;

  double expansionScale = 1.01;
  Homography? transformMatrix;

  /// Corrects/expands [corners] (in original-image pixel space) so all
  /// [piecePoints] fall inside, then returns the ideal 9x9 grid lines
  /// (v_grid, h_grid) in warped 500x500 space. Mirrors `process()`.
  ({List<double> vGrid, List<double> hGrid}) process(
    List<Point2D> corners,
    List<Point2D> piecePoints,
  ) {
    final correctedCorners = piecePoints.isNotEmpty
        ? _correctCornersWithPieces(corners, piecePoints)
        : _correctCorners(corners);

    transformMatrix = _computeWarpTransform(correctedCorners);

    return _generateIdealGrid();
  }

  /// Scales [corners] outward by 1% from their centroid.
  List<Point2D> _correctCorners(List<Point2D> corners) {
    final center = _centroid(corners);
    return corners
        .map(
          (p) => Point2D(
            center.x + (p.x - center.x) * 1.01,
            center.y + (p.y - center.y) * 1.01,
          ),
        )
        .toList();
  }

  /// Expands [corners] outward from their centroid, in 1% steps up to 8%,
  /// until all [piecePoints] fall inside (with -2px tolerance).
  List<Point2D> _correctCornersWithPieces(
    List<Point2D> corners,
    List<Point2D> piecePoints,
  ) {
    final center = _centroid(corners);
    const maxScale = 1.08;
    const step = 0.01;

    double scale = 1.0;
    while (scale <= maxScale) {
      final scaled = corners
          .map(
            (p) => Point2D(
              center.x + (p.x - center.x) * scale,
              center.y + (p.y - center.y) * scale,
            ),
          )
          .toList();

      final sorted = _sortByAngleAroundCentroid(scaled, center);

      final allInside = piecePoints.every(
        (p) => pointPolygonTest(sorted, p) >= -2.0,
      );

      if (allInside) {
        expansionScale = scale;
        return scaled;
      }
      scale += step;
    }

    expansionScale = maxScale;
    return corners
        .map(
          (p) => Point2D(
            center.x + (p.x - center.x) * maxScale,
            center.y + (p.y - center.y) * maxScale,
          ),
        )
        .toList();
  }

  /// Generates a perfect 8x8 grid for the 500x500 warp target, corrected
  /// for [expansionScale] so grid lines line up with the real board (which
  /// is smaller than 500x500 by 1/scale, since the warp target includes the
  /// expansion margin).
  ({List<double> vGrid, List<double> hGrid}) _generateIdealGrid() {
    final actualWidth = targetSize / expansionScale;
    final margin = (targetSize - actualWidth) / 2.0;
    final start = margin;
    final end = targetSize - margin;

    final grid = List.generate(
      9,
      (i) => start + (end - start) * i / 8,
    );

    return (vGrid: grid, hGrid: List<double>.from(grid));
  }

  /// Computes the homography from original-image [corners] (any order) to
  /// the 500x500 warp target, sorting corners by angle around their
  /// centroid first (TL, TR, BR, BL winding), matching `warp_image`.
  Homography _computeWarpTransform(List<Point2D> corners) {
    final center = _centroid(corners);
    final sorted = _sortByAngleAroundCentroid(corners, center);

    final dst = [
      const Point2D(0, 0),
      const Point2D(targetSize - 1, 0),
      const Point2D(targetSize - 1, targetSize - 1),
      const Point2D(0, targetSize - 1),
    ];

    return Homography.fromPointCorrespondences(sorted, dst);
  }

  Point2D _centroid(List<Point2D> pts) {
    final sx = pts.fold(0.0, (s, p) => s + p.x) / pts.length;
    final sy = pts.fold(0.0, (s, p) => s + p.y) / pts.length;
    return Point2D(sx, sy);
  }

  List<Point2D> _sortByAngleAroundCentroid(
    List<Point2D> pts,
    Point2D center,
  ) {
    final indexed = pts
        .map((p) => (point: p, angle: _atan2(p.y - center.y, p.x - center.x)))
        .toList()
      ..sort((a, b) => a.angle.compareTo(b.angle));
    return indexed.map((e) => e.point).toList();
  }

  double _atan2(double y, double x) => math.atan2(y, x);
}
