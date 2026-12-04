import 'package:buraq_mobile/core/offline_area.dart';
import 'package:buraq_mobile/services/offline_maps.dart';
import 'package:buraq_mobile/ui/offline_map_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class FakeBackend implements OfflineBackend {
  final regions = <({int id, String area, bool complete, int bytes})>[];
  void Function(double, int)? progress;
  void Function(int)? done;
  void Function()? error;
  int deleted = 0;
  @override
  Future<List<({int id, String area, bool complete, int bytes})>> list() async => List.of(regions);
  @override
  Future<int> download(OfflineArea a, String styleUrl, void Function(double, int) onProgress, void Function(int) onDone, void Function() onError) async {
    progress = onProgress;
    done = onDone;
    error = onError;
    return 7;
  }
  @override
  Future<void> delete(int id) async => deleted++;
}

void main() {
  test('Lahore needs a modest number of tiles at zooms 10–14', () {
    final n = tileCount(lahoreArea);
    expect(n, greaterThan(300));
    expect(n, lessThan(2000));
    expect(formatBytes(1536), '2 KB');
    expect(formatBytes(25 * 1024 * 1024), '25.0 MB');
  });

  test('download reports progress and size, remove forgets it, a half-saved area is offered again', () async {
    final b = FakeBackend();
    final m = OfflineMaps(backend: b, styleUrl: 'https://example.test/style');
    await m.refresh();
    expect(m.state, OfflineState.none);
    await m.download();
    expect(m.state, OfflineState.downloading);
    b.progress!(0.5, 1000);
    expect((m.progress, m.bytes), (0.5, 1000));
    b.done!(2000);
    expect((m.state, m.bytes), (OfflineState.ready, 2000));
    await m.remove();
    expect((m.state, b.deleted), (OfflineState.none, 1));

    b.regions.add((id: 3, area: 'lahore', complete: false, bytes: 10));
    await m.refresh();
    expect(m.state, OfflineState.failed);
    await m.download(); // replaces the unfinished one
    expect(b.deleted, 2);
    b.error!();
    expect(m.state, OfflineState.failed);
  });

  testWidgets('card says only the map works offline and shows the saved size', (t) async {
    final b = FakeBackend()..regions.add((id: 1, area: 'lahore', complete: true, bytes: 30 * 1024 * 1024));
    final m = OfflineMaps(backend: b, styleUrl: 'x');
    await t.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(child: OfflineMapCard(lang: 'en', maps: m)))));
    await t.pump();
    expect(find.textContaining('Directions, search, reports and weather still need internet'), findsOneWidget);
    expect(find.text('Saved on this phone (30.0 MB).'), findsOneWidget);
    expect(find.text('Remove'), findsOneWidget);
  });
}
