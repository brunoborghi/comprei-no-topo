import 'models.dart';

const noticePublicText = 'Evento da carteira';

const noticeChannelDatas = 'carteira_datas';
const noticeChannelFatos = 'cvm_fatos';
const noticeChannelDocs = 'cvm_documentos';

const noticeChannelNameDatas = 'Datas da carteira';
const noticeChannelNameFatos = 'Fatos relevantes';
const noticeChannelNameDocs = 'Documentos da carteira';

const noticeExplainText =
    'O app avisa data com, pagamento e documento novo da CVM com o app fechado. Sem valor da carteira.';

const noticeDeniedText =
    'Permissão de notificação negada. Autorize nas configurações do sistema para ligar os avisos.';

const noticeRevokedText =
    'A permissão de notificação foi revogada. Os avisos foram desligados.';

const noticeAndroidOnlyText =
    'Os avisos da carteira são do app Android. O site não pede permissão de notificação.';

const noticeDemoPrefixText =
    'A carteira de demonstração avisa com o prefixo Demonstração.';

const noticeDelayText =
    'O Android pode atrasar o aviso, e um force-stop segura o aviso até o app ser aberto de novo.';

const noticeSettingsAction = 'Abrir configurações do app';

class NoticePrefs {
  final bool master;
  final bool dataCom;
  final bool pagamento;
  final bool fatos;
  final bool outros;
  final bool shaped;
  final bool primed;

  const NoticePrefs({
    this.master = false,
    this.dataCom = true,
    this.pagamento = true,
    this.fatos = true,
    this.outros = false,
    this.shaped = false,
    this.primed = false,
  });

  NoticePrefs copyWith({
    bool? master,
    bool? dataCom,
    bool? pagamento,
    bool? fatos,
    bool? outros,
    bool? shaped,
    bool? primed,
  }) => NoticePrefs(
    master: master ?? this.master,
    dataCom: dataCom ?? this.dataCom,
    pagamento: pagamento ?? this.pagamento,
    fatos: fatos ?? this.fatos,
    outros: outros ?? this.outros,
    shaped: shaped ?? this.shaped,
    primed: primed ?? this.primed,
  );

  /// Primeira vez que o mestre liga: data com, pagamento e fatos nascem ligados.
  NoticePrefs enableMaster() {
    if (shaped) return copyWith(master: true);
    return const NoticePrefs(
      master: true,
      dataCom: true,
      pagamento: true,
      fatos: true,
      outros: false,
      shaped: true,
    );
  }

  Map<String, dynamic> toJson() => {
    'master': master,
    'dataCom': dataCom,
    'pagamento': pagamento,
    'fatos': fatos,
    'outros': outros,
    'shaped': shaped,
    'primed': primed,
  };

  factory NoticePrefs.fromJson(Object? raw) {
    if (raw is! Map) return const NoticePrefs();
    final json = Map<String, dynamic>.from(raw);
    bool flag(String key, bool fallback) {
      final value = json[key];
      return value is bool ? value : fallback;
    }

    return NoticePrefs(
      master: flag('master', false),
      dataCom: flag('dataCom', true),
      pagamento: flag('pagamento', true),
      fatos: flag('fatos', true),
      outros: flag('outros', false),
      shaped: flag('shaped', false),
      primed: flag('primed', false),
    );
  }
}

class NoticeDraft {
  final int id;
  final String channelId;
  final String title;
  final String body;
  final String payload;
  final List<String> keys;
  const NoticeDraft({
    required this.id,
    required this.channelId,
    required this.title,
    required this.body,
    required this.payload,
    required this.keys,
  });

  String get text => '$title $body';
}

class NoticePlan {
  final List<NoticeDraft> post;
  final Set<String> markSeen;
  final bool primed;
  final DateTime? resumeAt;
  const NoticePlan({
    required this.post,
    required this.markSeen,
    required this.primed,
    this.resumeAt,
  });
}

bool noticeQuiet(DateTime wall) {
  final minutes = wall.hour * 60 + wall.minute;
  return minutes >= 21 * 60 || minutes < 7 * 60;
}

/// Converte um relógio de São Paulo (UTC−3, sem horário de verão) para UTC.
DateTime saoPauloClockToUtc(
  int year,
  int month,
  int day,
  int hour,
  int minute,
) {
  return DateTime.utc(
    year,
    month,
    day,
    hour,
    minute,
  ).add(const Duration(hours: 3));
}

DateTime? nextNoticeResume(DateTime now) {
  final wall = saoPauloWall(now);
  if (!noticeQuiet(wall) && wall.hour >= 8) return null;
  final hour = noticeQuiet(wall) ? 7 : 8;
  if (wall.hour < hour) {
    return saoPauloClockToUtc(wall.year, wall.month, wall.day, hour, 0);
  }
  final tomorrow = DateTime.utc(
    wall.year,
    wall.month,
    wall.day,
  ).add(const Duration(days: 1));
  return saoPauloClockToUtc(
    tomorrow.year,
    tomorrow.month,
    tomorrow.day,
    hour,
    0,
  );
}

String noticeDetail(String title) {
  var text = title;
  final dash = text.indexOf(' — ');
  if (dash >= 0) text = text.substring(dash + 3);
  final bullet = text.indexOf(' · ');
  if (bullet >= 0) text = text.substring(0, bullet);
  text = text.replaceAll(RegExp(r'R\$\s*[\d.\s]*,\d{2}'), '');
  text = text.replaceAll(RegExp(r'\d+(?:[.,]\d+)?\s*%'), '');
  return text.replaceAll(RegExp(r'\s+'), ' ').trim();
}

String _prefixed(String title, bool demo) =>
    demo ? 'Demonstração · $title' : title;

bool _documentEvent(CorporateEvent event) {
  if (event.eventType == 'data_com' || event.eventType == 'pagamento') {
    return false;
  }
  return event.source == 'cvm-ipe' ||
      event.source == 'cvm-fii' ||
      event.source == 'cvm-fii-informe' ||
      event.isDocument();
}

bool _inDocumentWindow(CorporateEvent event, DateTime today) {
  final day = calendarDate(event.occursOn);
  if (day == null || day.isAfter(today)) return false;
  return !day.isBefore(today.subtract(const Duration(days: 3)));
}

NoticePlan planNotices({
  required DateTime now,
  required bool demo,
  required NoticePrefs prefs,
  required Set<String> seen,
  required List<CorporateEvent> events,
}) {
  if (!prefs.master) {
    return NoticePlan(post: const [], markSeen: seen, primed: prefs.primed);
  }
  final wall = saoPauloWall(now);
  final today = saoPauloToday(now);
  final quiet = noticeQuiet(wall);
  final beforeEight = wall.hour < 8;
  final mark = <String>{...seen};
  final post = <NoticeDraft>[];

  if (!prefs.primed) {
    for (final event in events.where(_documentEvent)) {
      if (!_inDocumentWindow(event, today)) {
        mark.add(eventIdentity(event));
      }
    }
  }

  if (!quiet) {
    final fresh = events.where((event) {
      if (!_documentEvent(event) || !_inDocumentWindow(event, today)) {
        return false;
      }
      return !mark.contains(eventIdentity(event));
    }).toList();
    if (prefs.fatos) {
      for (final event in fresh.where(
        (event) => event.eventType == 'fato_relevante',
      )) {
        final key = eventIdentity(event);
        post.add(
          NoticeDraft(
            id: _id('fato', key),
            channelId: noticeChannelFatos,
            title: _prefixed('Fato relevante · ${event.ticker}', demo),
            body: noticeDetail(event.title),
            payload: 'documentos',
            keys: [key],
          ),
        );
        mark.add(key);
      }
    }
    if (prefs.outros) {
      final others = fresh
          .where((event) => event.eventType != 'fato_relevante')
          .toList();
      if (others.isNotEmpty) {
        final keys = others.map(eventIdentity).toList();
        post.add(
          NoticeDraft(
            id: 7103,
            channelId: noticeChannelDocs,
            title: _prefixed('Documentos da carteira', demo),
            body: '${others.length} documentos novos',
            payload: 'documentos',
            keys: keys,
          ),
        );
        mark.addAll(keys);
      }
    }
  }

  if (!quiet && !beforeEight) {
    if (prefs.dataCom) {
      post.addAll(
        _dateBatch(events, 'data_com', 'Data com', today, demo, mark),
      );
    }
    if (prefs.pagamento) {
      post.addAll(
        _dateBatch(events, 'pagamento', 'Pagamento', today, demo, mark),
      );
    }
  }

  return NoticePlan(
    post: post,
    markSeen: mark,
    primed: true,
    resumeAt: nextNoticeResume(now),
  );
}

List<NoticeDraft> _dateBatch(
  List<CorporateEvent> events,
  String type,
  String label,
  DateTime today,
  bool demo,
  Set<String> mark,
) {
  final todays = events.where((event) {
    if (event.eventType != type) return false;
    final day = calendarDate(event.occursOn);
    if (day == null || day != today) return false;
    return !mark.contains(eventIdentity(event));
  }).toList()..sort((a, b) => a.ticker.compareTo(b.ticker));
  if (todays.isEmpty) return const [];
  final individual = todays.take(3).toList();
  final rest = todays.length - individual.length;
  final drafts = <NoticeDraft>[];
  for (final event in individual) {
    final key = eventIdentity(event);
    drafts.add(
      NoticeDraft(
        id: _id(type, key),
        channelId: noticeChannelDatas,
        title: _prefixed('$label · ${event.ticker}', demo),
        body: noticeDetail(event.title),
        payload: 'agenda',
        keys: [key],
      ),
    );
    mark.add(key);
  }
  if (rest > 0) {
    final noun = type == 'pagamento' ? 'pagamentos' : 'datas com';
    final keys = todays.skip(3).map(eventIdentity).toList();
    drafts.add(
      NoticeDraft(
        id: type == 'pagamento' ? 7102 : 7101,
        channelId: noticeChannelDatas,
        title: _prefixed('mais $rest $noun hoje', demo),
        body: 'Toque para ver a agenda.',
        payload: 'agenda',
        keys: keys,
      ),
    );
    mark.addAll(keys);
  }
  return drafts;
}

int _id(String type, String key) {
  final hash = Object.hash(type, key) & 0x7fffffff;
  if (hash >= 7101 && hash <= 7103) return hash + 17;
  return hash;
}
