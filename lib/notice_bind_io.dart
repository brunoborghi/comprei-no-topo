import 'dart:convert';
import 'dart:ui';

import 'package:cnt_notices/cnt_notices.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:workmanager/workmanager.dart';

import 'feed.dart';
import 'models.dart';
import 'notice_job.dart';
import 'notice_router.dart';
import 'notices.dart';
import 'pages/config_live.dart';
import 'privacy.dart';
import 'storage.dart';

final _notifications = FlutterLocalNotificationsPlugin();

@pragma('vm:entry-point')
void noticeCallbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      await runScheduledNoticeCheck();
      return true;
    } catch (_) {
      return false;
    }
  });
}

Future<void> installNoticeHooks() async {
  NoticeHooks.android = true;
  NoticeHooks.request = _requestPermission;
  NoticeHooks.schedule = _schedule;
  NoticeHooks.cancel = _cancel;
  NoticeHooks.enabled = _enabled;
  NoticeHooks.openSettings = _openSettings;
  CntNotices.listen(NoticeRouter.request);
  DartPluginRegistrant.ensureInitialized();
  await _notifications.initialize(
    const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    ),
  );
  await Workmanager().initialize(noticeCallbackDispatcher);
}

Future<bool> _requestPermission() async {
  final android = _notifications
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();
  final granted = await android?.requestNotificationsPermission();
  return granted != false;
}

Future<bool> _enabled() async {
  final android = _notifications
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();
  final enabled = await android?.areNotificationsEnabled();
  return enabled != false;
}

Future<void> _openSettings() => CntNotices.openSettings();

Future<void> _schedule() async {
  await CntNotices.ensureChannels();
  await Workmanager().registerPeriodicTask(
    'cnt-event-check',
    'cnt-event-check',
    frequency: const Duration(hours: 24),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
  );
}

Future<void> _cancel() async {
  await Workmanager().cancelByUniqueName('cnt-event-check');
  await Workmanager().cancelByUniqueName('cnt-event-hold');
}

Future<void> runScheduledNoticeCheck() async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  final raw = await readState();
  if (raw == null) return;
  final decoded = jsonDecode(raw);
  if (decoded is! Map) return;
  final json = Map<String, dynamic>.from(decoded);
  final settings = json['settings'] is Map
      ? Map<String, dynamic>.from(json['settings'] as Map)
      : <String, dynamic>{};
  final prefs = NoticePrefs.fromJson(settings['notices']);
  if (!prefs.master) return;
  if (!await _enabled()) return;
  final snapshotMap = json['snapshot'];
  if (snapshotMap is! Map) return;
  final snapshot = Snapshot.fromJson(Map<String, dynamic>.from(snapshotMap));
  final fx = toD(settings['fx']) ?? 5.4;
  final token = (settings['workerToken'] ?? '').toString();
  bool active(Position position) =>
      (position.quantity == null || position.quantity! > 1e-9) &&
      position.valueBrl(fx) > 0.009;
  final feed = FeedController(persist: true, runtime: FeedRuntime.android);
  await feed.attach(snapshot);
  if (prefs.fatos || prefs.outros) {
    await feed.refresh(
      snapshot: snapshot,
      isActive: active,
      valueBrl: (position) => position.valueBrl(fx),
      manual: false,
      scheduled: true,
      workerToken: token,
    );
  }
  final seen = noticeKeysFromJson(await readNotices());
  final result = buildNoticeJob(
    snapshot: snapshot,
    prefs: prefs,
    seen: seen,
    cached: feed.cachedEvents,
    now: DateTime.now(),
    isActive: active,
  );
  await CntNotices.ensureChannels();
  for (final draft in result.plan.post) {
    if ((await PrivacyGuard.read()).masked) return;
    await CntNotices.show(
      id: draft.id,
      channel: draft.channelId,
      title: draft.title,
      body: draft.body,
      payload: draft.payload,
      publicText: noticePublicText,
    );
  }
  if (await readState() != raw) return;
  settings['notices'] = result.prefs.toJson();
  json['settings'] = settings;
  await writeState(jsonEncode(json));
  await writeNotices(noticeKeysToJson(result.plan.markSeen));
  final resume = result.plan.resumeAt;
  if (resume != null) {
    final delay = resume.difference(DateTime.now());
    if (delay > Duration.zero) {
      await Workmanager().registerOneOffTask(
        'cnt-event-hold',
        'cnt-event-check',
        initialDelay: delay,
        existingWorkPolicy: ExistingWorkPolicy.replace,
      );
    }
  }
}
