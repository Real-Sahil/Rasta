import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;
import 'package:material_ui/material_ui.dart';

import '../core/hud.dart' show HapticCue;
import '../core/routing.dart' show RouteSource;
import '../l10n.dart';
import '../services/haptics.dart';
import '../services/reports_api.dart';
import '../state/app_state.dart';
import 'incidents_screen.dart' show reportErrorKey;

const _problemKey = {'wrong_turn': 'rpWrongTurn', 'road_closed': 'rpRoadClosed', 'no_road': 'rpNoRoad', 'voice': 'rpVoice', 'other': 'rpOther'};
const _problemIcon = {'wrong_turn': Icons.turn_right, 'road_closed': Icons.block, 'no_road': Icons.wrong_location_outlined, 'voice': Icons.record_voice_over_outlined, 'other': Icons.more_horiz};

/// "Report a problem with this route": five large choices; one tap sends the vehicle's spot on the route (rounded to
/// ~100 m), the step being driven and the choice. Nothing else.
Future<void> showRouteProblemSheet(BuildContext context, AppState app, ReportsApi api) async {
  final lang = app.lang;
  final messenger = ScaffoldMessenger.of(context);
  final problem = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Text(tr(lang, 'rpTitle'), style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          for (final p in routeProblems)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: OutlinedButton.icon(
                key: ValueKey('rp-$p'),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52), alignment: AlignmentDirectional.centerStart),
                icon: Icon(_problemIcon[p]),
                label: Text(tr(lang, _problemKey[p]!)),
                onPressed: () => Navigator.of(context).pop(p),
              ),
            ),
          const SizedBox(height: 4),
          Text(tr(lang, 'rpPrivacy'), style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 8),
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(tr(lang, 'rpCancel'))),
        ]),
      ),
    ),
  );
  if (problem == null) return;
  final pos = app.vehicle;
  final route = app.route;
  final s = app.session;
  if (pos == null || route == null) return;
  final step = route.steps.isEmpty ? null : route.steps[(s?.stepIndex ?? 0).clamp(0, route.steps.length - 1)];
  String key;
  try {
    await api.sendRouteFeedback(
      problem: problem,
      at: pos,
      step: step?.instruction,
      estimate: app.routeSource == RouteSource.estimate,
      platform: defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android',
    );
    buzz(HapticCue.confirm);
    key = 'repThanks';
  } catch (e) {
    key = reportErrorKey(e, fallback: 'rpFailed');
    if (key == 'roadDup') key = 'repDuplicate';
  }
  messenger.showSnackBar(SnackBar(content: Text(tr(lang, key))));
}
