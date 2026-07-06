/// Pure-Dart 2D geometry helpers: homography (perspective transform) fit +
/// apply, and minimum-area rotated rectangle. Ports the OpenCV calls used by
/// `Fenit/chess_board.py` (`getPerspectiveTransform`, `perspectiveTransform`,
/// `minAreaRect`) so the chess-board pipeline can run without OpenCV.
library;

import 'dart:math' as math;

class Point2D {
  final double x;
  final double y;
  const Point2D(this.x, this.y);

  @override
  String toString() => 'Point2D($x, $y)';
}

/// 3x3 homography matrix (row-major), stored as 8 free parameters with
/// h33 fixed to 1, matching OpenCV's `getPerspectiveTransform` convention.
class Homography {
  final List<double> h; // length 8: h11,h12,h13,h21,h22,h23,h31,h32

  const Homography(this.h);

  /// Solve for the homography mapping [src] -> [dst], given exactly 4
  /// point correspondences (as OpenCV's getPerspectiveTransform does).
  factory Homography.fromPointCorrespondences(
    List<Point2D> src,
    List<Point2D> dst,
  ) {
    assert(src.length == 4 && dst.length == 4);

    // Build the 8x9 augmented matrix for the linear system A*h = b.
    final a = List.generate(8, (_) => List.filled(8, 0.0));
    final b = List.filled(8, 0.0);

    for (int i = 0; i < 4; i++) {
      final x = src[i].x, y = src[i].y;
      final xp = dst[i].x, yp = dst[i].y;

      // Row for X equation
      a[2 * i][0] = x;
      a[2 * i][1] = y;
      a[2 * i][2] = 1;
      a[2 * i][3] = 0;
      a[2 * i][4] = 0;
      a[2 * i][5] = 0;
      a[2 * i][6] = -x * xp;
      a[2 * i][7] = -y * xp;
      b[2 * i] = xp;

      // Row for Y equation
      a[2 * i + 1][0] = 0;
      a[2 * i + 1][1] = 0;
      a[2 * i + 1][2] = 0;
      a[2 * i + 1][3] = x;
      a[2 * i + 1][4] = y;
      a[2 * i + 1][5] = 1;
      a[2 * i + 1][6] = -x * yp;
      a[2 * i + 1][7] = -y * yp;
      b[2 * i + 1] = yp;
    }

    final solved = _solveLinearSystem(a, b);
    return Homography(solved);
  }

  Point2D apply(Point2D p) {
    final denom = h[6] * p.x + h[7] * p.y + 1.0;
    final x = (h[0] * p.x + h[1] * p.y + h[2]) / denom;
    final y = (h[3] * p.x + h[4] * p.y + h[5]) / denom;
    return Point2D(x, y);
  }

  List<Point2D> applyAll(List<Point2D> pts) => pts.map(apply).toList();

  /// Inverse homography (used to map warped-grid coordinates back to the
  /// original image, e.g. for debug overlays).
  Homography inverse() {
    // Full 3x3 matrix with h33=1
    final m = [
      [h[0], h[1], h[2]],
      [h[3], h[4], h[5]],
      [h[6], h[7], 1.0],
    ];
    final inv = _invert3x3(m);
    return Homography([
      inv[0][0] / inv[2][2],
      inv[0][1] / inv[2][2],
      inv[0][2] / inv[2][2],
      inv[1][0] / inv[2][2],
      inv[1][1] / inv[2][2],
      inv[1][2] / inv[2][2],
      inv[2][0] / inv[2][2],
      inv[2][1] / inv[2][2],
    ]);
  }
}

/// Gaussian elimination with partial pivoting for an 8x8 system.
List<double> _solveLinearSystem(List<List<double>> a, List<double> b) {
  const n = 8;
  final m = List.generate(n, (i) => List<double>.from(a[i]));
  final rhs = List<double>.from(b);

  for (int col = 0; col < n; col++) {
    int pivot = col;
    double best = m[col][col].abs();
    for (int row = col + 1; row < n; row++) {
      if (m[row][col].abs() > best) {
        best = m[row][col].abs();
        pivot = row;
      }
    }
    if (pivot != col) {
      final tmp = m[col];
      m[col] = m[pivot];
      m[pivot] = tmp;
      final tmpB = rhs[col];
      rhs[col] = rhs[pivot];
      rhs[pivot] = tmpB;
    }

    final pivotVal = m[col][col];
    for (int row = col + 1; row < n; row++) {
      final factor = m[row][col] / pivotVal;
      if (factor == 0) continue;
      for (int k = col; k < n; k++) {
        m[row][k] -= factor * m[col][k];
      }
      rhs[row] -= factor * rhs[col];
    }
  }

  final x = List.filled(n, 0.0);
  for (int row = n - 1; row >= 0; row--) {
    double sum = rhs[row];
    for (int k = row + 1; k < n; k++) {
      sum -= m[row][k] * x[k];
    }
    x[row] = sum / m[row][row];
  }
  return x;
}

List<List<double>> _invert3x3(List<List<double>> m) {
  final a = m[0][0], b = m[0][1], c = m[0][2];
  final d = m[1][0], e = m[1][1], f = m[1][2];
  final g = m[2][0], h = m[2][1], i = m[2][2];

  final det = a * (e * i - f * h) - b * (d * i - f * g) + c * (d * h - e * g);

  final cofactors = [
    [(e * i - f * h), -(b * i - c * h), (b * f - c * e)],
    [-(d * i - f * g), (a * i - c * g), -(a * f - c * d)],
    [(d * h - e * g), -(a * h - b * g), (a * e - b * d)],
  ];

  return List.generate(
    3,
    (r) => List.generate(3, (col) => cofactors[col][r] / det),
  );
}

/// Rotated rectangle result, mirroring cv2.minAreaRect's (center, size, angle).
class RotatedRect {
  final Point2D center;
  final double width;
  final double height;
  final double angleRad;

  const RotatedRect(this.center, this.width, this.height, this.angleRad);

  /// Returns the 4 corners in the same order OpenCV's boxPoints produces.
  List<Point2D> boxPoints() {
    final cosA = math.cos(angleRad);
    final sinA = math.sin(angleRad);
    final hw = width / 2.0;
    final hh = height / 2.0;

    // Local rectangle corners (before rotation), matching cv2 convention.
    final local = [
      Point2D(-hw, hh),
      Point2D(-hw, -hh),
      Point2D(hw, -hh),
      Point2D(hw, hh),
    ];

    return local
        .map(
          (p) => Point2D(
            center.x + p.x * cosA - p.y * sinA,
            center.y + p.x * sinA + p.y * cosA,
          ),
        )
        .toList();
  }
}

/// Andrew's monotone-chain convex hull.
List<Point2D> convexHull(List<Point2D> points) {
  final pts = List<Point2D>.from(points)
    ..sort((a, b) => a.x != b.x ? a.x.compareTo(b.x) : a.y.compareTo(b.y));
  if (pts.length <= 2) return pts;

  double cross(Point2D o, Point2D a, Point2D b) =>
      (a.x - o.x) * (b.y - o.y) - (a.y - o.y) * (b.x - o.x);

  final lower = <Point2D>[];
  for (final p in pts) {
    while (lower.length >= 2 &&
        cross(lower[lower.length - 2], lower[lower.length - 1], p) <= 0) {
      lower.removeLast();
    }
    lower.add(p);
  }

  final upper = <Point2D>[];
  for (final p in pts.reversed) {
    while (upper.length >= 2 &&
        cross(upper[upper.length - 2], upper[upper.length - 1], p) <= 0) {
      upper.removeLast();
    }
    upper.add(p);
  }

  lower.removeLast();
  upper.removeLast();
  return [...lower, ...upper];
}

/// Minimum-area bounding rectangle via rotating calipers over the convex
/// hull. Equivalent to cv2.minAreaRect for a point set.
RotatedRect minAreaRect(List<Point2D> points) {
  final hull = convexHull(points);

  if (hull.length < 2) {
    final p = hull.isEmpty ? const Point2D(0, 0) : hull.first;
    return RotatedRect(p, 0, 0, 0);
  }
  if (hull.length == 2) {
    final a = hull[0], b = hull[1];
    final dx = b.x - a.x, dy = b.y - a.y;
    final len = math.sqrt(dx * dx + dy * dy);
    final center = Point2D((a.x + b.x) / 2, (a.y + b.y) / 2);
    return RotatedRect(center, len, 0, math.atan2(dy, dx));
  }

  double bestArea = double.infinity;
  RotatedRect best = RotatedRect(hull.first, 0, 0, 0);

  final n = hull.length;
  for (int i = 0; i < n; i++) {
    final p1 = hull[i];
    final p2 = hull[(i + 1) % n];
    final edgeAngle = math.atan2(p2.y - p1.y, p2.x - p1.x);
    final cosA = math.cos(-edgeAngle);
    final sinA = math.sin(-edgeAngle);

    double minX = double.infinity, maxX = -double.infinity;
    double minY = double.infinity, maxY = -double.infinity;

    for (final p in hull) {
      final rx = p.x * cosA - p.y * sinA;
      final ry = p.x * sinA + p.y * cosA;
      if (rx < minX) minX = rx;
      if (rx > maxX) maxX = rx;
      if (ry < minY) minY = ry;
      if (ry > maxY) maxY = ry;
    }

    final w = maxX - minX;
    final h = maxY - minY;
    final area = w * h;

    if (area < bestArea) {
      bestArea = area;
      final cx = (minX + maxX) / 2;
      final cy = (minY + maxY) / 2;
      // Rotate center back to original space.
      final cosB = math.cos(edgeAngle);
      final sinB = math.sin(edgeAngle);
      final centerX = cx * cosB - cy * sinB;
      final centerY = cx * sinB + cy * cosB;
      best = RotatedRect(Point2D(centerX, centerY), w, h, edgeAngle);
    }
  }

  return best;
}

/// Signed point-in-polygon distance test, matching
/// `cv2.pointPolygonTest(poly, pt, measureDist=True)`: positive if inside,
/// negative if outside, zero on the edge. `poly` must be ordered (convex or
/// simple polygon boundary).
double pointPolygonTest(List<Point2D> poly, Point2D pt) {
  final n = poly.length;
  bool inside = false;
  double minDist = double.infinity;

  for (int i = 0, j = n - 1; i < n; j = i++) {
    final a = poly[j];
    final b = poly[i];

    // Distance from pt to segment a-b
    final dx = b.x - a.x, dy = b.y - a.y;
    final lenSq = dx * dx + dy * dy;
    double t = lenSq == 0
        ? 0
        : ((pt.x - a.x) * dx + (pt.y - a.y) * dy) / lenSq;
    t = t.clamp(0.0, 1.0);
    final projX = a.x + t * dx;
    final projY = a.y + t * dy;
    final dist = math.sqrt(
      (pt.x - projX) * (pt.x - projX) + (pt.y - projY) * (pt.y - projY),
    );
    if (dist < minDist) minDist = dist;

    // Ray casting for inside/outside
    final intersects = ((b.y > pt.y) != (a.y > pt.y)) &&
        (pt.x < (a.x - b.x) * (pt.y - b.y) / (a.y - b.y) + b.x);
    if (intersects) inside = !inside;
  }

  return inside ? minDist : -minDist;
}
