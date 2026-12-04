import 'package:flutter/foundation.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as ml;

import '../core/offline_area.dart';

/// What the phone holds for an area.
enum OfflineState { unknown, none, downloading, ready, failed }

/// The few map-engine calls offline areas need; swapped for a fake in tests.
abstract class OfflineBackend {
  /// Saved regions as (id, area id, complete, bytes).
  Future<List<({int id, String area, bool complete, int bytes})>> list();
  Future<int> download(OfflineArea a, String styleUrl, void Function(double progress, int bytes) onProgress, void Function(int bytes) onDone, void Function() onError);
  Future<void> delete(int id);
}

class MapLibreOfflineBackend implements OfflineBackend {
  @override
  Future<List<({int id, String area, bool complete, int bytes})>> list() async {
    final out = <({int id, String area, bool complete, int bytes})>[];
    for (final r in await ml.getListOfRegions()) {
      final s = await ml.getOfflineRegionStatus(r.id);
      out.add((id: r.id, area: '${r.metadata['area'] ?? ''}', complete: s.isComplete, bytes: s.completedResourceSize));
    }
    return out;
  }

  @override
  Future<int> download(OfflineArea a, String styleUrl, void Function(double, int) onProgress, void Function(int) onDone, void Function() onError) async {
    // Be gentle with the free tile server: a few requests at a time, and a hard cap well above what Lahore needs.
    await ml.setOfflineMaxConcurrentRequests(maxRequests: 4, maxRequestsPerHost: 4);
    await ml.setOfflineTileCountLimit(tileCount(a) * 3);
    var bytes = 0;
    final region = await ml.downloadOfflineRegion(
      ml.OfflineRegionDefinition(
        bounds: ml.LatLngBounds(southwest: ml.LatLng(a.south, a.west), northeast: ml.LatLng(a.north, a.east)),
        mapStyleUrl: styleUrl,
        minZoom: a.minZoom.toDouble(),
        maxZoom: a.maxZoom.toDouble(),
      ),
      metadata: {'area': a.id},
      onEvent: (e) {
        if (e is ml.InProgress) {
          bytes = e.completedResourceSize;
          onProgress((e.progress / 100).clamp(0.0, 1.0), bytes);
        } else if (e is ml.Success) {
          onDone(bytes);
        } else if (e is ml.Error) {
          onError();
        }
      },
    );
    return region.id;
  }

  @override
  Future<void> delete(int id) async {
    await ml.deleteOfflineRegion(id);
    await ml.clearAmbientCache().catchError((_) {});
  }
}

/// Keeps one saved area (Lahore) in step with the map engine and tells the UI how it is going.
class OfflineMaps extends ChangeNotifier {
  OfflineMaps({OfflineBackend? backend, this.area = lahoreArea, required this.styleUrl}) : _b = backend ?? MapLibreOfflineBackend();
  final OfflineBackend _b;
  final OfflineArea area;
  final String styleUrl;

  OfflineState state = OfflineState.unknown;
  double progress = 0;
  int bytes = 0;
  int? _regionId;

  Future<void> refresh() async {
    try {
      final mine = (await _b.list()).where((r) => r.area == area.id).toList();
      if (mine.isEmpty) {
        state = OfflineState.none;
      } else {
        _regionId = mine.first.id;
        bytes = mine.first.bytes;
        // an unfinished region (app closed mid-download) is offered again rather than shown as saved
        state = mine.first.complete ? OfflineState.ready : OfflineState.failed;
      }
    } catch (_) {
      state = OfflineState.none;
    }
    notifyListeners();
  }

  Future<void> download() async {
    if (state == OfflineState.downloading) return;
    if (_regionId != null) await _remove();
    state = OfflineState.downloading;
    progress = 0;
    bytes = 0;
    notifyListeners();
    try {
      _regionId = await _b.download(area, styleUrl, (p, b) {
        progress = p;
        bytes = b;
        notifyListeners();
      }, (b) {
        bytes = b;
        progress = 1;
        state = OfflineState.ready;
        notifyListeners();
      }, () {
        state = OfflineState.failed;
        notifyListeners();
      });
    } catch (_) {
      state = OfflineState.failed;
      notifyListeners();
    }
  }

  Future<void> remove() async {
    await _remove();
    state = OfflineState.none;
    progress = 0;
    bytes = 0;
    notifyListeners();
  }

  Future<void> _remove() async {
    final id = _regionId;
    _regionId = null;
    if (id != null) {
      try {
        await _b.delete(id);
      } catch (_) {
        // already gone
      }
    }
  }
}
