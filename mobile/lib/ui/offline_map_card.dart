import 'package:material_ui/material_ui.dart';

import '../core/offline_area.dart';
import '../l10n.dart';
import '../services/offline_maps.dart';

/// Info tab: save the Lahore map on the phone. Says plainly that only the map works offline.
class OfflineMapCard extends StatefulWidget {
  const OfflineMapCard({super.key, required this.lang, this.maps});
  final String lang;
  final OfflineMaps? maps;
  @override
  State<OfflineMapCard> createState() => _OfflineMapCardState();
}

class _OfflineMapCardState extends State<OfflineMapCard> {
  late final OfflineMaps _maps = widget.maps ?? OfflineMaps(styleUrl: 'https://tiles.openfreemap.org/styles/liberty');

  @override
  void initState() {
    super.initState();
    _maps.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.lang;
    return ListenableBuilder(
      listenable: _maps,
      builder: (context, _) {
        final m = _maps;
        final size = formatBytes(m.bytes);
        final status = switch (m.state) {
          OfflineState.downloading => tr(lang, 'offDownloading').replaceAll('{p}', '${(m.progress * 100).floor()}').replaceAll('{size}', size),
          OfflineState.ready => tr(lang, 'offReady').replaceAll('{size}', size),
          OfflineState.failed => tr(lang, 'offFailed'),
          _ => null,
        };
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                const Icon(Icons.download_for_offline_outlined),
                const SizedBox(width: 8),
                Expanded(child: Text(tr(lang, 'offTitle'), style: Theme.of(context).textTheme.titleMedium)),
              ]),
              const SizedBox(height: 8),
              Text(tr(lang, 'offAbout').replaceAll('{n}', '${tileCount(m.area)}'), style: Theme.of(context).textTheme.bodySmall),
              if (m.state == OfflineState.downloading) ...[
                const SizedBox(height: 12),
                LinearProgressIndicator(value: m.progress > 0 ? m.progress : null),
              ],
              if (status != null) ...[
                const SizedBox(height: 8),
                Text(status, key: const ValueKey('offline-status')),
              ],
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                if (m.state == OfflineState.none || m.state == OfflineState.unknown)
                  FilledButton(onPressed: m.state == OfflineState.unknown ? null : m.download, child: Text(tr(lang, 'offDownload'))),
                if (m.state == OfflineState.failed) FilledButton(onPressed: m.download, child: Text(tr(lang, 'offRetry'))),
                if (m.state == OfflineState.ready || m.state == OfflineState.failed)
                  OutlinedButton(onPressed: m.remove, child: Text(tr(lang, 'offRemove'))),
              ]),
            ]),
          ),
        );
      },
    );
  }
}
