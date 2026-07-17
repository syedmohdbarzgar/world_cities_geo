import 'dart:math' as math;

/// Coordinates of the Kaaba (Masjid al-Haram, Mecca).
const double kaabaLatitude = 21.4225;
const double kaabaLongitude = 39.8262;

/// Computes the Qibla direction (great-circle initial bearing to the Kaaba)
/// for a given point, in degrees clockwise from true North (0-360).
///
/// This is the standard convention used by prayer-time / qibla-compass
/// applications: 0° = North, 90° = East, 180° = South, 270° = West.
double calculateQiblaBearing(double latitude, double longitude) {
  final phi1 = _toRadians(latitude);
  final phi2 = _toRadians(kaabaLatitude);
  final deltaLambda = _toRadians(kaabaLongitude - longitude);

  final x = math.sin(deltaLambda) * math.cos(phi2);
  final y = math.cos(phi1) * math.sin(phi2) -
      math.sin(phi1) * math.cos(phi2) * math.cos(deltaLambda);

  final theta = math.atan2(x, y);
  final bearingDegrees = (_toDegrees(theta) + 360) % 360;
  return double.parse(bearingDegrees.toStringAsFixed(2));
}

/// Great-circle distance between two points in kilometres (haversine).
double haversineDistanceKm(
  double lat1,
  double lon1,
  double lat2,
  double lon2,
) {
  const earthRadiusKm = 6371.0;
  final phi1 = _toRadians(lat1);
  final phi2 = _toRadians(lat2);
  final dPhi = _toRadians(lat2 - lat1);
  final dLambda = _toRadians(lon2 - lon1);

  final a = math.sin(dPhi / 2) * math.sin(dPhi / 2) +
      math.cos(phi1) *
          math.cos(phi2) *
          math.sin(dLambda / 2) *
          math.sin(dLambda / 2);
  final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  return earthRadiusKm * c;
}

double _toRadians(double degrees) => degrees * math.pi / 180.0;

double _toDegrees(double radians) => radians * 180.0 / math.pi;
