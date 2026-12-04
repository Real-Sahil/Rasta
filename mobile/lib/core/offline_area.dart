import 'dart:math' as math;

/// An area of the map that can be saved on the phone. Pure data and tile maths, no platform calls.
class OfflineArea {
  const OfflineArea({required this.id, required this.south, required this.west, required this.north, required this.east, this.minZoom = 10, this.maxZoom = 14});
  final String id;
  final double south, west, north, east;
  final int minZoom, maxZoom;
}

/// Lahore and its edges (Ravi to Raiwind Road, Thokar to the DHA/Wagah side). OpenFreeMap serves vector tiles up to
/// zoom 14; closer zooms are drawn from those, so saving 10–14 shows streets at every zoom.
const lahoreArea = OfflineArea(id: 'lahore', south: 31.30, west: 74.15, north: 31.70, east: 74.55);

int _tileX(double lng, int z) => ((lng + 180) / 360 * (1 << z)).floor();
int _tileY(double lat, int z) {
  final r = lat * math.pi / 180;
  return ((1 - math.log(math.tan(r) + 1 / math.cos(r)) / math.pi) / 2 * (1 << z)).floor();
}

/// Number of map tiles the area needs (style, fonts and icons come on top and are small).
int tileCount(OfflineArea a) {
  var n = 0;
  for (var z = a.minZoom; z <= a.maxZoom; z++) {
    final xs = _tileX(a.east, z) - _tileX(a.west, z) + 1;
    final ys = _tileY(a.south, z) - _tileY(a.north, z) + 1;
    n += xs * ys;
  }
  return n;
}

/// "12.3 MB" from a byte count reported by the map engine (never estimated in advance).
String formatBytes(int b) => b >= 1024 * 1024 ? '${(b / (1024 * 1024)).toStringAsFixed(1)} MB' : '${(b / 1024).ceil()} KB';
