# Çeviri dosyasını (tx.py) değiştirdikten sonra: python3 tool/i18n/gen.py
import sys; import os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tx import TX, MONTHS, WEEKDAYS
def d(s): return "'"+s.replace('\\','\\\\').replace("'","\\'").replace('$','\\$').replace('\n','\\n')+"'"
rows='\n'.join(f'  {d(k)}: [{", ".join(d(x) for x in v)}],' for k,v in TX.items())
mon='\n'.join(f"  '{k}': [{', '.join(d(x) for x in v)}]," for k,v in MONTHS.items())
wk='\n'.join(f"  '{k}': [{', '.join(d(x) for x in v)}]," for k,v in WEEKDAYS.items())
out=f'''// Dil desteği: Türkçe (kaynak), İngilizce, Rusça, Almanca.
// Metinler Türkçe yazılır, L('...') çevirir. Bu dosya tool/i18n'den üretilir; çeviriyi orada değiştir.
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

const langs = ['tr', 'en', 'ru', 'de'];
const langNames = {{'tr': 'Türkçe', 'en': 'English', 'ru': 'Русский', 'de': 'Deutsch'}};

/// Geçerli dil. Değişince uygulama yeniden çizilir.
final lang = ValueNotifier<String>('tr');
String? _chosen;

/// Kullanıcı dili kendisi seçmediyse telefonun dili kullanılır
bool get langFollowsPhone => _chosen == null;

String phoneLang() {{
  final c = PlatformDispatcher.instance.locale.languageCode;
  return langs.contains(c) ? c : 'en';
}}

Future<void> loadLang() async {{
  final p = await SharedPreferences.getInstance();
  final v = p.getString('lang');
  _chosen = langs.contains(v) ? v : null;
  lang.value = _chosen ?? phoneLang();
}}

/// null: telefonla aynı
Future<void> setLang(String? code) async {{
  _chosen = code;
  final p = await SharedPreferences.getInstance();
  if (code == null) {{
    await p.remove('lang');
  }} else {{
    await p.setString('lang', code);
  }}
  lang.value = code ?? phoneLang();
}}

final _plural = RegExp(r'\\{{(d|dw|i|dt):(\\d+)\\}}');

/// Türkçe metni geçerli dile çevirir. {{0}}, {{1}}: değişkenler.
String L(String tr, [List<Object?> a = const []]) {{
  var s = tr;
  final i = langs.indexOf(lang.value) - 1;
  if (i >= 0) {{
    final t = _tx[tr];
    if (t != null) s = t[i];
  }}
  if (s.contains(':')) {{
    s = s.replaceAllMapped(_plural, (m) {{
      final idx = int.parse(m[2]!);
      final n = idx < a.length ? (num.tryParse('${{a[idx]}}') ?? 0).toInt() : 0;
      final w = _word(m[1]!, n);
      return m[1] == 'dw' ? w : '$n $w';
    }});
  }}
  for (var k = 0; k < a.length; k++) {{
    s = s.replaceAll('{{$k}}', '${{a[k]}}');
  }}
  return s;
}}

String _word(String kind, int n) {{
  final l = lang.value;
  final one = n.abs() == 1;
  final k = kind == 'dw' ? 'd' : kind;
  if (l == 'ru') {{
    final f = _ruForms[k]!;
    final m10 = n.abs() % 10, m100 = n.abs() % 100;
    if (m10 == 1 && m100 != 11) return f[0];
    if (m10 >= 2 && m10 <= 4 && (m100 < 12 || m100 > 14)) return f[1];
    return f[2];
  }}
  if (l == 'de') return (_deForms[k]!)[one ? 0 : 1];
  if (l == 'en') return (_enForms[k]!)[one ? 0 : 1];
  return const {{'d': 'gün', 'i': 'kayıt', 'dt': 'tarih'}}[k]!;
}}

const _enForms = {{'d': ['day', 'days'], 'i': ['item', 'items'], 'dt': ['date', 'dates']}};
const _deForms = {{'d': ['Tag', 'Tage'], 'i': ['Eintrag', 'Einträge'], 'dt': ['Termin', 'Termine']}};
const _ruForms = {{'d': ['день', 'дня', 'дней'], 'i': ['запись', 'записи', 'записей'], 'dt': ['дата', 'даты', 'дат']}};

const _trMonths = ['Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', 'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'];
const _trWeekdays = ['Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'];
const _months = {{
{mon}
}};
const _weekdays = {{
{wk}
}};

String monthName(int m) => lang.value == 'tr' ? _trMonths[m - 1] : _months[lang.value]![m - 1];
String weekdayName(int w) => lang.value == 'tr' ? _trWeekdays[w - 1] : _weekdays[lang.value]![w - 1];

/// 14 Aralık 2026 / 14 December 2026 / 14 декабря 2026 / 14. Dezember 2026
String fmtDateL(DateTime d) => lang.value == 'de' ? '${{d.day}}. ${{monthName(d.month)}} ${{d.year}}' : '${{d.day}} ${{monthName(d.month)}} ${{d.year}}';

/// Ana sayfadaki bugünün tarihi
String todayTextL(DateTime d) => switch (lang.value) {{
      'en' => '${{weekdayName(d.weekday)}}, ${{d.day}} ${{monthName(d.month)}}',
      'ru' => '${{weekdayName(d.weekday)}}, ${{d.day}} ${{monthName(d.month)}}',
      'de' => '${{weekdayName(d.weekday)}}, ${{d.day}}. ${{monthName(d.month)}}',
      _ => '${{d.day}} ${{monthName(d.month)}} ${{weekdayName(d.weekday)}}',
    }};

Map<String, String>? _rev;

/// Başka dilde kaydedilmiş hazır başlığı Türkçe karşılığına çevirir (simge ve bağlantı eşleştirmesi için)
String canonTr(String s) {{
  _rev ??= {{
    for (final e in _tx.entries)
      for (final t in e.value) t.toLowerCase(): e.key,
  }};
  return _rev![s.trim().toLowerCase()] ?? s;
}}

const Map<String, List<String>> _tx = {{
{rows}
}};
'''
open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'lib', 'i18n.dart'), 'w').write(out)
print(len(TX))
