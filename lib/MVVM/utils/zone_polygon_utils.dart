import 'package:flutter/foundation.dart';

class LatLngPoint {
  final double latitude;
  final double longitude;

  LatLngPoint(this.latitude, this.longitude);
}

class ZonePolygonUtils {
  /// Ray-casting algorithm to determine if a point is inside a polygon.
  /// Copied EXACTLY from NaattuLink mobile's ZoneDetector.
  static bool isPointInsidePolygon(
      double latitude, double longitude, List<LatLngPoint> polygon) {
    int intersectCount = 0;
    for (int j = 0; j < polygon.length - 1; j++) {
      if (_rayCastIntersect(latitude, longitude, polygon[j], polygon[j + 1])) {
        intersectCount++;
      }
    }
    // Also check the edge between the last and the first point to close the polygon
    if (polygon.isNotEmpty) {
      if (_rayCastIntersect(latitude, longitude, polygon.last, polygon.first)) {
        intersectCount++;
      }
    }
    return (intersectCount % 2 == 1); // odd means inside
  }

  static bool _rayCastIntersect(
      double lat, double lng, LatLngPoint vertA, LatLngPoint vertB) {
    final double aY = vertA.latitude;
    final double bY = vertB.latitude;
    final double aX = vertA.longitude;
    final double bX = vertB.longitude;

    if (aY > lat && bY > lat) return false;
    if (aY < lat && bY < lat) return false;
    if (aX < lng && bX < lng) return false;

    if (aY == lat && bY == lat) {
      // Point is on the horizontal edge
      return (aX <= lng && lng <= bX) || (bX <= lng && lng <= aX);
    }

    if (aY == bY) return false;

    final double xIntersection = aX + ((lat - aY) / (bY - aY)) * (bX - aX);
    return xIntersection > lng;
  }
  static bool hasSelfIntersection(List<LatLngPoint> polygon) {
    int n = polygon.length;
    if (n < 4) return false;

    for (int i = 0; i < n; i++) {
      LatLngPoint p1 = polygon[i];
      LatLngPoint p2 = polygon[(i + 1) % n];

      for (int j = i + 2; j < n; j++) {
        // Skip checking the first edge with the last edge
        if (i == 0 && j == n - 1) continue;

        LatLngPoint p3 = polygon[j];
        LatLngPoint p4 = polygon[(j + 1) % n];

        if (doLineSegmentsIntersect(p1, p2, p3, p4)) {
          return true;
        }
      }
    }
    return false;
  }

  static bool doLineSegmentsIntersect(
      LatLngPoint p1, LatLngPoint p2, LatLngPoint p3, LatLngPoint p4) {
    double d1 = _direction(p3, p4, p1);
    double d2 = _direction(p3, p4, p2);
    double d3 = _direction(p1, p2, p3);
    double d4 = _direction(p1, p2, p4);

    if (((d1 > 0 && d2 < 0) || (d1 < 0 && d2 > 0)) &&
        ((d3 > 0 && d4 < 0) || (d3 < 0 && d4 > 0))) {
      return true;
    }

    if (d1 == 0 && _onSegment(p3, p4, p1)) return true;
    if (d2 == 0 && _onSegment(p3, p4, p2)) return true;
    if (d3 == 0 && _onSegment(p1, p2, p3)) return true;
    if (d4 == 0 && _onSegment(p1, p2, p4)) return true;

    return false;
  }

  static double _direction(LatLngPoint pI, LatLngPoint pJ, LatLngPoint pK) {
    return (pK.longitude - pI.longitude) * (pJ.latitude - pI.latitude) -
        (pJ.longitude - pI.longitude) * (pK.latitude - pI.latitude);
  }

  static bool _onSegment(LatLngPoint pI, LatLngPoint pJ, LatLngPoint pK) {
    return _min(pI.latitude, pJ.latitude) <= pK.latitude &&
        pK.latitude <= _max(pI.latitude, pJ.latitude) &&
        _min(pI.longitude, pJ.longitude) <= pK.longitude &&
        pK.longitude <= _max(pI.longitude, pJ.longitude);
  }

  static double _min(double a, double b) => a < b ? a : b;
  static double _max(double a, double b) => a > b ? a : b;

  /// Distance squared in lat/lng coordinate space.
  /// Used as a fallback if screen coordinate calculation is unavailable.
  static double distanceToLineSegmentSquared(
      LatLngPoint p, LatLngPoint v, LatLngPoint w) {
    double l2 = (v.latitude - w.latitude) * (v.latitude - w.latitude) +
        (v.longitude - w.longitude) * (v.longitude - w.longitude);
    if (l2 == 0) {
      return (p.latitude - v.latitude) * (p.latitude - v.latitude) +
          (p.longitude - v.longitude) * (p.longitude - v.longitude);
    }

    double t = ((p.latitude - v.latitude) * (w.latitude - v.latitude) +
            (p.longitude - v.longitude) * (w.longitude - v.longitude)) /
        l2;
    t = _max(0.0, _min(1.0, t));

    double projectionX = v.latitude + t * (w.latitude - v.latitude);
    double projectionY = v.longitude + t * (w.longitude - v.longitude);

    return (p.latitude - projectionX) * (p.latitude - projectionX) +
        (p.longitude - projectionY) * (p.longitude - projectionY);
  }
}
