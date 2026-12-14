import 'dart:convert';

import 'events_projection.dart';
import 'models.dart';
import 'notices.dart';

class NoticeJobResult {
  final NoticePlan plan;
  final NoticePrefs prefs;
  const NoticeJobResult(this.plan, this.prefs);
}

/// Monta os avisos a partir do snapshot e do cache já lidos. Não busca RSS.
NoticeJobResult buildNoticeJob({
  required Snapshot snapshot,
  required NoticePrefs prefs,
  required Set<String> seen,
  required List<CorporateEvent> cached,
  required DateTime now,
  required bool Function(Position position) isActive,
}) {
  if (!prefs.master) {
    return NoticeJobResult(
      NoticePlan(post: const [], markSeen: seen, primed: prefs.primed),
      prefs,
    );
  }
  final active = {
    for (final position in snapshot.positions)
      if (isActive(position)) position.ticker,
  };
  final events = dedupEvents([
    ...projectDividends(snapshot.dividends),
    ...cached.where((event) => event.source != 'snapshot'),
  ]).where((event) => active.contains(event.ticker)).toList();
  final plan = planNotices(
    now: now,
    demo: snapshot.source['kind'] == 'demo',
    prefs: prefs,
    seen: seen,
    events: events,
  );
  return NoticeJobResult(plan, prefs.copyWith(primed: plan.primed));
}

Set<String> noticeKeysFromJson(String? raw) {
  if (raw == null || raw.trim().isEmpty) return {};
  final decoded = jsonDecode(raw);
  if (decoded is! Map || decoded['keys'] is! List) return {};
  return {for (final key in decoded['keys'] as List) '$key'};
}

String noticeKeysToJson(Set<String> keys) =>
    jsonEncode({'keys': keys.toList()});
