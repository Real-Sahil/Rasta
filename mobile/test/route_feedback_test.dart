import 'package:buraq_mobile/core/geo.dart';
import 'package:buraq_mobile/services/reports_api.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('route feedback body rounds the point to ~100 m and matches the web app', () {
    expect(
      routeFeedbackBody(problem: 'road_closed', at: const LatLng(31.52049, 74.35871), step: '  Turn right onto Canal Road ', estimate: false, platform: 'android'),
      {'problem': 'road_closed', 'lat': 31.52, 'lng': 74.359, 'road': 'Turn right onto Canal Road', 'source': 'osrm', 'platform': 'android'},
    );
    final long = routeFeedbackBody(problem: 'other', at: const LatLng(31.5, 74.3), step: 'x' * 200, estimate: true, platform: 'ios');
    expect((long['road'] as String).length, 80);
    expect(long['source'], 'estimate');
    expect(routeFeedbackBody(problem: 'voice', at: const LatLng(31.5, 74.3), step: '  ', estimate: false, platform: 'ios')['road'], isNull);
    expect(routeProblems, ['wrong_turn', 'road_closed', 'no_road', 'voice', 'other']);
  });
}
