// Dil desteği: Türkçe (kaynak), İngilizce, Rusça, Almanca.
// Metinler Türkçe yazılır, L('...') çevirir. Bu dosya tool/i18n'den üretilir; çeviriyi orada değiştir.
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

const langs = ['tr', 'en', 'ru', 'de'];
const langNames = {'tr': 'Türkçe', 'en': 'English', 'ru': 'Русский', 'de': 'Deutsch'};

/// Geçerli dil. Değişince uygulama yeniden çizilir.
final lang = ValueNotifier<String>('tr');
String? _chosen;

/// Kullanıcı dili kendisi seçmediyse telefonun dili kullanılır
bool get langFollowsPhone => _chosen == null;

String phoneLang() {
  final c = PlatformDispatcher.instance.locale.languageCode;
  return langs.contains(c) ? c : 'en';
}

Future<void> loadLang() async {
  final p = await SharedPreferences.getInstance();
  final v = p.getString('lang');
  _chosen = langs.contains(v) ? v : null;
  lang.value = _chosen ?? phoneLang();
}

/// null: telefonla aynı
Future<void> setLang(String? code) async {
  _chosen = code;
  final p = await SharedPreferences.getInstance();
  if (code == null) {
    await p.remove('lang');
  } else {
    await p.setString('lang', code);
  }
  lang.value = code ?? phoneLang();
}

final _plural = RegExp(r'\{(d|dw|i|dt):(\d+)\}');

/// Türkçe metni geçerli dile çevirir. {0}, {1}: değişkenler.
String L(String tr, [List<Object?> a = const []]) {
  var s = tr;
  final i = langs.indexOf(lang.value) - 1;
  if (i >= 0) {
    final t = _tx[tr];
    if (t != null) s = t[i];
  }
  if (s.contains(':')) {
    s = s.replaceAllMapped(_plural, (m) {
      final idx = int.parse(m[2]!);
      final n = idx < a.length ? (num.tryParse('${a[idx]}') ?? 0).toInt() : 0;
      final w = _word(m[1]!, n);
      return m[1] == 'dw' ? w : '$n $w';
    });
  }
  for (var k = 0; k < a.length; k++) {
    s = s.replaceAll('{$k}', '${a[k]}');
  }
  return s;
}

String _word(String kind, int n) {
  final l = lang.value;
  final one = n.abs() == 1;
  final k = kind == 'dw' ? 'd' : kind;
  if (l == 'ru') {
    final f = _ruForms[k]!;
    final m10 = n.abs() % 10, m100 = n.abs() % 100;
    if (m10 == 1 && m100 != 11) return f[0];
    if (m10 >= 2 && m10 <= 4 && (m100 < 12 || m100 > 14)) return f[1];
    return f[2];
  }
  if (l == 'de') return (_deForms[k]!)[one ? 0 : 1];
  if (l == 'en') return (_enForms[k]!)[one ? 0 : 1];
  return const {'d': 'gün', 'i': 'kayıt', 'dt': 'tarih'}[k]!;
}

const _enForms = {'d': ['day', 'days'], 'i': ['item', 'items'], 'dt': ['date', 'dates']};
const _deForms = {'d': ['Tag', 'Tage'], 'i': ['Eintrag', 'Einträge'], 'dt': ['Termin', 'Termine']};
const _ruForms = {'d': ['день', 'дня', 'дней'], 'i': ['запись', 'записи', 'записей'], 'dt': ['дата', 'даты', 'дат']};

const _trMonths = ['Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', 'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'];
const _trWeekdays = ['Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'];
const _months = {
  'en': ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'],
  'ru': ['января', 'февраля', 'марта', 'апреля', 'мая', 'июня', 'июля', 'августа', 'сентября', 'октября', 'ноября', 'декабря'],
  'de': ['Januar', 'Februar', 'März', 'April', 'Mai', 'Juni', 'Juli', 'August', 'September', 'Oktober', 'November', 'Dezember'],
};
const _weekdays = {
  'en': ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'],
  'ru': ['понедельник', 'вторник', 'среда', 'четверг', 'пятница', 'суббота', 'воскресенье'],
  'de': ['Montag', 'Dienstag', 'Mittwoch', 'Donnerstag', 'Freitag', 'Samstag', 'Sonntag'],
};

String monthName(int m) => lang.value == 'tr' ? _trMonths[m - 1] : _months[lang.value]![m - 1];
String weekdayName(int w) => lang.value == 'tr' ? _trWeekdays[w - 1] : _weekdays[lang.value]![w - 1];

/// 14 Aralık 2026 / 14 December 2026 / 14 декабря 2026 / 14. Dezember 2026
String fmtDateL(DateTime d) => lang.value == 'de' ? '${d.day}. ${monthName(d.month)} ${d.year}' : '${d.day} ${monthName(d.month)} ${d.year}';

/// Ana sayfadaki bugünün tarihi
String todayTextL(DateTime d) => switch (lang.value) {
      'en' => '${weekdayName(d.weekday)}, ${d.day} ${monthName(d.month)}',
      'ru' => '${weekdayName(d.weekday)}, ${d.day} ${monthName(d.month)}',
      'de' => '${weekdayName(d.weekday)}, ${d.day}. ${monthName(d.month)}',
      _ => '${d.day} ${monthName(d.month)} ${weekdayName(d.weekday)}',
    };

Map<String, String>? _rev;

/// Başka dilde kaydedilmiş hazır başlığı Türkçe karşılığına çevirir (simge ve bağlantı eşleştirmesi için)
String canonTr(String s) {
  _rev ??= {
    for (final e in _tx.entries)
      for (final t in e.value) t.toLowerCase(): e.key,
  };
  return _rev![s.trim().toLowerCase()] ?? s;
}

const Map<String, List<String>> _tx = {
  'Ekle': ['Add', 'Добавить', 'Hinzufügen'],
  'Ana sayfa': ['Home', 'Главная', 'Start'],
  'Ödemeler': ['Payments', 'Платежи', 'Zahlungen'],
  'SMS Kontrol': ['SMS Check', 'Проверка SMS', 'SMS-Check'],
  'Ayarlar': ['Settings', 'Настройки', 'Einstellungen'],
  'Tema': ['Theme', 'Тема', 'Design'],
  'Görünüm': ['Appearance', 'Оформление', 'Darstellung'],
  'Telefonla aynı': ['Same as phone', 'Как в телефоне', 'Wie am Handy'],
  'Açık tema': ['Light theme', 'Светлая тема', 'Helles Design'],
  'Koyu tema': ['Dark theme', 'Тёмная тема', 'Dunkles Design'],
  'Ekran hatası:\n{0}': ['Screen error:\n{0}', 'Ошибка экрана:\n{0}', 'Anzeigefehler:\n{0}'],
  '31 gün içinde ödenecek': ['Due within 31 days', 'К оплате за 31 день', 'Fällig in 31 Tagen'],
  'Kayıtlı belge ve ödeme': ['Saved documents & payments', 'Документы и платежи', 'Dokumente & Zahlungen'],
  'Başlayalım': ['Let\'s start', 'Начнём', 'Los geht\'s'],
  'Yaklaşanlar': ['Coming up', 'Скоро', 'Demnächst'],
  '{0} kayıt': ['{i:0}', '{i:0}', '{i:0}'],
  'Ara: plaka, banka, ürün…': ['Search: plate, bank, product…', 'Поиск: номер авто, банк, товар…', 'Suche: Kennzeichen, Bank, Produkt…'],
  'Hepsi': ['All', 'Все', 'Alle'],
  'Bu kategoride kayıt yok.': ['Nothing in this category.', 'В этой категории пусто.', 'In dieser Kategorie ist nichts.'],
  '"{0}" ile eşleşen kayıt yok.': ['Nothing matches "{0}".', 'По запросу «{0}» ничего нет.', 'Keine Treffer für „{0}“.'],
  'Her şey': ['Everything', 'Всё', 'Alles'],
  'Önümüzdeki 30 günde süresi dolan bir şey yok. İçin rahat olsun.': ['Nothing expires in the next 30 days. Relax.', 'В ближайшие 30 дней ничего не истекает. Можно не волноваться.', 'In den nächsten 30 Tagen läuft nichts ab. Alles entspannt.'],
  'kaydın süresi 30 gün içinde doluyor': ['items expire within 30 days', 'истекают в течение 30 дней', 'laufen in 30 Tagen ab'],
  '{0} tanesi bu hafta': ['{0} this week', 'на этой неделе: {0}', '{0} diese Woche'],
  'Aracının belgelerini ekle': ['Add your car documents', 'Добавьте документы на авто', 'Fahrzeugdokumente hinzufügen'],
  'Trafik sigortası, kasko, muayene': ['Traffic insurance, comprehensive cover, inspection', 'ОСАГО, КАСКО, техосмотр', 'Haftpflicht, Kasko, Hauptuntersuchung'],
  'Kart son ödeme günlerini ekle': ['Add card due dates', 'Добавьте даты платежей по картам', 'Fälligkeitstage der Karten hinzufügen'],
  'Sadece banka ve gün; kart numarası istenmez': ['Just bank and day; no card number needed', 'Только банк и день, номер карты не нужен', 'Nur Bank und Tag, keine Kartennummer'],
  'Garanti belgelerini sakla': ['Keep your warranties', 'Храните гарантийные талоны', 'Garantiescheine aufbewahren'],
  'Telefon, beyaz eşya, elektronik': ['Phone, home appliances, electronics', 'Телефон, бытовая техника, электроника', 'Handy, Haushaltsgeräte, Elektronik'],
  'Aboneliklerini gir': ['Enter your subscriptions', 'Добавьте подписки', 'Abos eintragen'],
  'Aylık toplamını gör': ['See your monthly total', 'Смотрите сумму за месяц', 'Monatssumme sehen'],
  'Belgeler': ['Documents', 'Документы', 'Dokumente'],
  'Garantiler': ['Warranties', 'Гарантии', 'Garantien'],
  'Kartlar': ['Cards', 'Карты', 'Karten'],
  'Abonelikler': ['Subscriptions', 'Подписки', 'Abos'],
  'Çek / senet': ['Cheque / note', 'Чек / вексель', 'Scheck / Wechsel'],
  'Diğer': ['Other', 'Другое', 'Sonstiges'],
  'Deneme bitti, hatırlatmalar durdu. Devam etmek için abone ol.': ['Trial ended, reminders stopped. Subscribe to continue.', 'Пробный период закончился, напоминания остановлены. Оформите подписку.', 'Testzeit vorbei, Erinnerungen pausiert. Abonniere, um weiterzumachen.'],
  '{0} gün ücretsiz denemeyi başlat': ['Start your {d:0} free trial', 'Начать бесплатный период: {d:0}', '{d:0} kostenlos testen'],
  'Ücretsiz deneme: {0} gün kaldı': ['Free trial: {d:0} left', 'Пробный период: осталось {d:0}', 'Testzeit: noch {d:0}'],
  'gün geçti': ['{dw:0} overdue', '{dw:0} назад', '{dw:0} überfällig'],
  'bugün': ['today', 'сегодня', 'heute'],
  'gün kaldı': ['{dw:0} left', '{dw:0} осталось', '{dw:0} übrig'],
  'Kartlar, abonelikler, çekler': ['Cards, subscriptions, cheques', 'Карты, подписки, чеки', 'Karten, Abos, Schecks'],
  'Aylık abonelik': ['Subscriptions per month', 'Подписки в месяц', 'Abos pro Monat'],
  'Yıllık abonelik': ['Subscriptions per year', 'Подписки в год', 'Abos pro Jahr'],
  'Kart ekstreleri toplamı': ['Total card statements', 'Сумма по выпискам карт', 'Summe der Kartenabrechnungen'],
  'Kart ekle': ['Add card', 'Добавить карту', 'Karte hinzufügen'],
  'Kart numarası, CVV veya şifre asla istenmez. Sadece banka adı ve son ödeme günü tutulur.': ['We never ask for card numbers, CVV or PINs. Only the bank name and due day are saved.', 'Номер карты, CVV и пароль никогда не запрашиваются. Хранятся только название банка и день платежа.', 'Kartennummer, CVV oder PIN werden nie abgefragt. Gespeichert werden nur Bankname und Fälligkeitstag.'],
  'Henüz kart eklenmedi.': ['No cards yet.', 'Карт пока нет.', 'Noch keine Karten.'],
  'Abonelik ekle': ['Add subscription', 'Добавить подписку', 'Abo hinzufügen'],
  'Henüz abonelik eklenmedi.': ['No subscriptions yet.', 'Подписок пока нет.', 'Noch keine Abos.'],
  'Çek, senet ya da taksit ödemesi yok.': ['No cheques, notes or instalments.', 'Нет чеков, векселей или взносов.', 'Keine Schecks, Wechsel oder Raten.'],
  '31 gün içinde: {0}': ['Within 31 days: {0}', 'В течение 31 дня: {0}', 'In 31 Tagen: {0}'],
  'Bu SMS sahte mi?': ['Is this SMS fake?', 'Это SMS — мошенничество?', 'Ist diese SMS gefälscht?'],
  'Dolandırıcılık kontrolü': ['Scam check', 'Проверка на мошенничество', 'Betrugs-Check'],
  'Şüphelendiğin mesajı yapıştır. İçindeki linke tıklamadan kontrol edelim.': ['Paste the suspicious message. We check it without opening the link. Works best for Turkish SMS.', 'Вставьте подозрительное сообщение. Проверим, не открывая ссылку. Лучше всего работает с SMS на турецком.', 'Füge die verdächtige Nachricht ein. Wir prüfen sie, ohne den Link zu öffnen. Funktioniert am besten mit türkischen SMS.'],
  'Mesajı buraya yapıştır': ['Paste the message here', 'Вставьте сообщение сюда', 'Nachricht hier einfügen'],
  'Yapıştır': ['Paste', 'Вставить', 'Einfügen'],
  'Örnek: sahte icra': ['Example: debt scam', 'Пример: «долг»', 'Beispiel: Pfändung'],
  'Örnek: kargo': ['Example: parcel', 'Пример: посылка', 'Beispiel: Paket'],
  'Kontrol et': ['Check', 'Проверить', 'Prüfen'],
  'Büyük ihtimalle dolandırıcılık': ['Very likely a scam', 'Скорее всего, мошенничество', 'Sehr wahrscheinlich Betrug'],
  'Şüpheli bir işaret bulunmadı': ['No suspicious signs found', 'Подозрительных признаков нет', 'Keine verdächtigen Anzeichen'],
  'Dikkatli ol': ['Be careful', 'Будьте осторожны', 'Sei vorsichtig'],
  'Linke tıklama, ödeme yapma, kod paylaşma. Borcun olup olmadığını e-Devlet\'ten kendin kontrol et.': ['Don\'t click the link, don\'t pay, don\'t share codes. Check any debts yourself on e-Devlet.', 'Не переходите по ссылке, не платите и не сообщайте коды. Проверьте долги сами на e-Devlet.', 'Klicke nicht auf den Link, zahle nichts, teile keine Codes. Prüfe Schulden selbst auf e-Devlet.'],
  'Yine de emin değilsen linke tıklamak yerine kurumun kendi uygulamasından kontrol et.': ['If you\'re still unsure, check in the company\'s own app instead of clicking the link.', 'Если сомневаетесь, проверьте в официальном приложении организации, а не по ссылке.', 'Wenn du unsicher bist, prüfe es in der offiziellen App statt über den Link.'],
  'Link resmi ya da bilinen bir adrese gitmiyor: {0}. Devlet kurumlarının adresi .gov.tr ile biter.': ['The link doesn\'t go to an official or known site: {0}. Turkish government sites end in .gov.tr.', 'Ссылка ведёт не на официальный или известный сайт: {0}. Сайты госорганов Турции заканчиваются на .gov.tr.', 'Der Link führt nicht zu einer offiziellen oder bekannten Seite: {0}. Türkische Behördenseiten enden auf .gov.tr.'],
  'Adres, resmi bir kurumun adını taklit ediyor gibi görünüyor.': ['The address seems to imitate an official institution.', 'Адрес, похоже, подделывает название госоргана.', 'Die Adresse scheint eine Behörde nachzuahmen.'],
  'İcra, dava, HGS veya vergi borcu gibi korkutucu bir konu kullanılıyor. Resmi kurumlar SMS ile ödeme linki göndermez.': ['It uses a scary topic like enforcement, a lawsuit, toll (HGS) or tax debt. Official institutions never send payment links by SMS.', 'Используется пугающая тема: взыскание, суд, долг за платную дорогу (HGS) или налоги. Госорганы не присылают ссылки на оплату по SMS.', 'Es nutzt ein Angstthema wie Pfändung, Klage, Maut (HGS) oder Steuerschulden. Behörden schicken keine Zahlungslinks per SMS.'],
  'Acele ettirmeye çalışıyor.': ['It\'s trying to rush you.', 'Вас торопят.', 'Es setzt dich unter Zeitdruck.'],
  'Ödeme, kart bilgisi, şifre ya da kod istiyor.': ['It asks for a payment, card details, a password or a code.', 'Просят оплату, данные карты, пароль или код.', 'Es verlangt Zahlung, Kartendaten, Passwort oder Code.'],
  'Ödül veya hediye vaadi var.': ['It promises a prize or gift.', 'Обещают приз или подарок.', 'Es verspricht einen Gewinn oder ein Geschenk.'],
  'Okundu: {0}. Kontrol edip kaydet.': ['Read: {0}. Check and save.', 'Распознано: {0}. Проверьте и сохраните.', 'Erkannt: {0}. Prüfen und speichern.'],
  'belge': ['document', 'документ', 'Dokument'],
  'Tarih okunamadı. Tarihi elle seçebilirsin.': ['Couldn\'t read a date. You can pick it yourself.', 'Дату распознать не удалось. Выберите её вручную.', 'Kein Datum erkannt. Du kannst es selbst wählen.'],
  'Fotoğraf okunamadı. Bilgileri elle girebilirsin.': ['Couldn\'t read the photo. You can enter the details yourself.', 'Фото не распознано. Введите данные вручную.', 'Foto nicht lesbar. Du kannst die Angaben selbst eintragen.'],
  'Son günü seç': ['Pick the due date', 'Выберите крайний срок', 'Fälligkeitsdatum wählen'],
  'Bir başlık yaz (örneğin "Trafik sigortası").': ['Enter a title (e.g. "Car insurance").', 'Введите название (например, «ОСАГО»).', 'Gib einen Titel ein (z. B. „Kfz-Versicherung“).'],
  'Ayın hangi günü olduğunu seç.': ['Pick the day of the month.', 'Выберите день месяца.', 'Wähle den Tag im Monat.'],
  'Son günü seç.': ['Pick the due date.', 'Выберите крайний срок.', 'Wähle das Fälligkeitsdatum.'],
  'Önce bir başlık yaz.': ['Enter a title first.', 'Сначала введите название.', 'Gib zuerst einen Titel ein.'],
  'Takvim açılamadı.': ['Couldn\'t open the calendar.', 'Не удалось открыть календарь.', 'Kalender konnte nicht geöffnet werden.'],
  'Kaydı düzenle': ['Edit item', 'Изменить запись', 'Eintrag bearbeiten'],
  'Yeni kayıt': ['New item', 'Новая запись', 'Neuer Eintrag'],
  'Emin misin? Sil': ['Sure? Delete', 'Точно? Удалить', 'Sicher? Löschen'],
  'Sil': ['Delete', 'Удалить', 'Löschen'],
  'Ne ekliyorsun?': ['What are you adding?', 'Что добавляете?', 'Was fügst du hinzu?'],
  'Kart ödemesi': ['Card payment', 'Платёж по карте', 'Kartenzahlung'],
  'Başlık': ['Title', 'Название', 'Titel'],
  'Örn. Trafik sigortası': ['E.g. Car insurance', 'Напр. ОСАГО', 'z. B. Kfz-Versicherung'],
  'Her ay hangi gün?': ['Which day each month?', 'Какого числа каждый месяц?', 'Welcher Tag im Monat?'],
  'Son gün': ['Due date', 'Крайний срок', 'Fällig am'],
  'Gün seç': ['Pick a day', 'Выберите день', 'Tag wählen'],
  'Ayın {0}. günü': ['Day {0} of the month', '{0}-е число', 'Am {0}. des Monats'],
  'Tarih seç': ['Pick a date', 'Выберите дату', 'Datum wählen'],
  'Not': ['Note', 'Заметка', 'Notiz'],
  'Banka ve son 4 hane, örn. Akbank 4821': ['Bank and last 4 digits, e.g. Akbank 4821', 'Банк и последние 4 цифры, напр. Akbank 4821', 'Bank und letzte 4 Ziffern, z. B. Akbank 4821'],
  'Kime / kimden, çek ya da senet no': ['To / from, cheque or note no.', 'Кому / от кого, номер чека или векселя', 'An / von, Scheck- oder Wechselnr.'],
  'Örn. plaka, ürün, kişi': ['E.g. plate, product, person', 'Напр. номер авто, товар, человек', 'z. B. Kennzeichen, Produkt, Person'],
  'Ekstre tutarı': ['Statement amount', 'Сумма выписки', 'Abrechnungsbetrag'],
  'Tutar': ['Amount', 'Сумма', 'Betrag'],
  'İsteğe bağlı': ['Optional', 'Необязательно', 'Optional'],
  'Hatırlatma: {0} ({1}).': ['Reminder: {0} ({1}).', 'Напоминание: {0} ({1}).', 'Erinnerung: {0} ({1}).'],
  'Telefonun takvimine de ekle': ['Also add to the phone\'s calendar', 'Добавить и в календарь телефона', 'Auch in den Handykalender eintragen'],
  'Kaydet': ['Save', 'Сохранить', 'Speichern'],
  'Web deneme sürümü. Fotoğraftan otomatik okuma ve bildirimler telefon uygulamasında çalışır.': ['Web demo. Reading from photos and notifications work in the phone app.', 'Веб-версия для пробы. Распознавание фото и уведомления работают в приложении на телефоне.', 'Web-Demo. Fotoerkennung und Benachrichtigungen gibt es in der Handy-App.'],
  'Fotoğrafını çek, tarihi biz okuyalım': ['Take a photo, we\'ll read the date', 'Сфотографируйте — дату распознаем мы', 'Foto machen, wir lesen das Datum'],
  'Belge okunuyor…': ['Reading document…', 'Распознаём документ…', 'Dokument wird gelesen…'],
  'Fotoğraf çek': ['Take photo', 'Сфотографировать', 'Foto machen'],
  'Galeri': ['Gallery', 'Галерея', 'Galerie'],
  'Belge': ['Document', 'Документ', 'Dokument'],
  'Garanti': ['Warranty', 'Гарантия', 'Garantie'],
  'Kart son ödeme': ['Card due date', 'Платёж по карте', 'Kartenfälligkeit'],
  'Abonelik': ['Subscription', 'Подписка', 'Abo'],
  '3 gün ve 1 gün kala, son gün sabahı': ['3 days and 1 day before, and on the morning of the due date', 'за 3 дня, за 1 день и утром в последний день', '3 Tage und 1 Tag vorher sowie am Morgen des Fälligkeitstags'],
  '7, 3 ve 1 gün kala, son gün sabahı': ['7, 3 and 1 day before, and on the morning of the due date', 'за 7, 3 и 1 день и утром в последний день', '7, 3 und 1 Tag vorher sowie am Morgen des Fälligkeitstags'],
  '30, 7 ve 1 gün kala, son gün sabahı': ['30, 7 and 1 day before, and on the morning of the due date', 'за 30, 7 и 1 день и утром в последний день', '30, 7 und 1 Tag vorher sowie am Morgen des Fälligkeitstags'],
  'Trafik sigortası': ['Car insurance (mandatory)', 'ОСАГО (обязательная автостраховка)', 'Kfz-Haftpflicht (Pflicht)'],
  'Plaka': ['Plate', 'Номер авто', 'Kennzeichen'],
  'Kasko': ['Comprehensive car insurance (Kasko)', 'КАСКО', 'Kasko'],
  'Araç muayenesi': ['Vehicle inspection (TÜVTÜRK)', 'Техосмотр (TÜVTÜRK)', 'Hauptuntersuchung (TÜVTÜRK)'],
  'MTV taksidi': ['Vehicle tax (MTV) instalment', 'Транспортный налог (MTV)', 'Kfz-Steuer (MTV), Rate'],
  'Ocak ve Temmuz sonu': ['End of January and July', 'Конец января и июля', 'Ende Januar und Juli'],
  'DASK (zorunlu deprem sigortası)': ['DASK (mandatory earthquake insurance)', 'DASK (обязательное страхование от землетрясений)', 'DASK (Pflicht-Erdbebenversicherung)'],
  'Adres': ['Address', 'Адрес', 'Adresse'],
  'Konut sigortası': ['Home insurance', 'Страхование жилья', 'Hausratversicherung'],
  'Sağlık sigortası': ['Health insurance', 'Медицинская страховка', 'Krankenversicherung'],
  'Ehliyet': ['Driving licence', 'Водительские права', 'Führerschein'],
  'Sağlık raporu yenileme': ['Medical report renewal', 'Продление медсправки', 'Ärztliches Attest erneuern'],
  'Pasaport': ['Passport', 'Паспорт', 'Reisepass'],
  'Kimin pasaportu': ['Whose passport', 'Чей паспорт', 'Wessen Pass'],
  'Kimlik kartı': ['ID card', 'Удостоверение личности', 'Personalausweis'],
  'Kira sözleşmesi': ['Rental contract', 'Договор аренды', 'Mietvertrag'],
  'Telefon garantisi': ['Phone warranty', 'Гарантия на телефон', 'Handy-Garantie'],
  'Marka, IMEI': ['Brand, IMEI', 'Марка, IMEI', 'Marke, IMEI'],
  'Beyaz eşya garantisi': ['Appliance warranty', 'Гарантия на бытовую технику', 'Haushaltsgeräte-Garantie'],
  'Ürün': ['Product', 'Товар', 'Produkt'],
  'Bilgisayar garantisi': ['Computer warranty', 'Гарантия на компьютер', 'Computer-Garantie'],
  'Kredi kartı': ['Credit card', 'Кредитная карта', 'Kreditkarte'],
  'Banka, son 4 hane': ['Bank, last 4 digits', 'Банк, последние 4 цифры', 'Bank, letzte 4 Ziffern'],
  'Telefon faturası': ['Phone bill', 'Счёт за телефон', 'Handyrechnung'],
  'Ev interneti': ['Home internet', 'Домашний интернет', 'Internet zu Hause'],
  'Spor salonu': ['Gym', 'Спортзал', 'Fitnessstudio'],
  'Kira': ['Rent', 'Аренда', 'Miete'],
  'Aidat': ['Building fee (aidat)', 'Плата за дом (aidat)', 'Hausgeld (Aidat)'],
  'Verilen çek': ['Cheque issued', 'Выданный чек', 'Ausgestellter Scheck'],
  'Kime, çek no': ['To whom, cheque no.', 'Кому, номер чека', 'An wen, Schecknr.'],
  'Alınan çek': ['Cheque received', 'Полученный чек', 'Erhaltener Scheck'],
  'Kimden, çek no': ['From whom, cheque no.', 'От кого, номер чека', 'Von wem, Schecknr.'],
  'Senet ödemesi': ['Promissory note payment', 'Платёж по векселю', 'Wechselzahlung'],
  'Kime / kimden': ['To / from', 'Кому / от кого', 'An / von'],
  'Kredi taksiti': ['Loan instalment', 'Платёж по кредиту', 'Kreditrate'],
  'Banka': ['Bank', 'Банк', 'Bank'],
  'Garanti belgesi': ['Warranty certificate', 'Гарантийный талон', 'Garantieschein'],
  'Sigorta poliçesi': ['Insurance policy', 'Страховой полис', 'Versicherungspolice'],
  'Hatırlatmalar': ['Reminders', 'Напоминания', 'Erinnerungen'],
  'Son tarih hatırlatmaları': ['Due date reminders', 'Напоминания о сроках', 'Fristerinnerungen'],
  'Bugün son gün: {0}': ['Due today: {0}', 'Сегодня последний день: {0}', 'Heute fällig: {0}'],
  '{0} gün kaldı · Son gün {1}': ['{d:0} left · Due {1}', 'Осталось {d:0} · Срок {1}', 'Noch {d:0} · Fällig am {1}'],
  '{0}: son gün': ['{0}: due date', '{0}: крайний срок', '{0}: fällig'],
  'Tutar: {0}': ['Amount: {0}', 'Сумма: {0}', 'Betrag: {0}'],
  'Vakitbil uygulamasından eklendi.': ['Added from the Vakitbil app.', 'Добавлено из приложения Vakitbil.', 'Aus der Vakitbil-App hinzugefügt.'],
  'Kilit web sürümünde yok.': ['The lock is not available on the web.', 'Блокировка недоступна в веб-версии.', 'Die Sperre gibt es nicht in der Web-Version.'],
  'Bu telefonda ekran kilidi, parmak izi ya da Face ID ayarlı değil.': ['No screen lock, fingerprint or Face ID is set up on this phone.', 'На телефоне не настроены блокировка экрана, отпечаток или Face ID.', 'Auf diesem Handy ist keine Bildschirmsperre, kein Fingerabdruck und keine Face ID eingerichtet.'],
  'Doğrulama yapılmadı.': ['Not verified.', 'Подтверждение не выполнено.', 'Nicht bestätigt.'],
  'Vakitbil\'i açmak için kimliğini doğrula': ['Verify it’s you to open Vakitbil', 'Подтвердите личность, чтобы открыть Vakitbil', 'Bestätige deine Identität, um Vakitbil zu öffnen'],
  'Vakitbil kilitli': ['Vakitbil is locked', 'Vakitbil заблокирован', 'Vakitbil ist gesperrt'],
  'Devam etmek için kimliğini doğrula.': ['Verify it’s you to continue.', 'Подтвердите личность, чтобы продолжить.', 'Bestätige deine Identität, um fortzufahren.'],
  'Kilidi aç': ['Unlock', 'Разблокировать', 'Entsperren'],
  'Son günü sen unut,\nVakitbil hatırlatır.': ['You forget the deadline,\nVakitbil reminds you.', 'Вы забудете срок,\nVakitbil напомнит.', 'Du vergisst die Frist,\nVakitbil erinnert dich.'],
  'Sigorta, muayene, pasaport, garanti, kart ödemesi… Hepsinin son günü tek yerde.': ['Insurance, inspection, passport, warranty, card payments… All deadlines in one place.', 'Страховка, техосмотр, паспорт, гарантия, платежи по картам… Все сроки в одном месте.', 'Versicherung, HU, Reisepass, Garantie, Kartenzahlung… Alle Fristen an einem Ort.'],
  'Fotoğrafını çek,\ntarihi biz okuyalım.': ['Take a photo,\nwe\'ll read the date.', 'Сфотографируйте,\nдату распознаем мы.', 'Foto machen,\nwir lesen das Datum.'],
  'Poliçe, ekstre ya da garanti belgesi. Okuma telefonunun içinde yapılır, belgelerin hiçbir yere gönderilmez.': ['Policy, statement or warranty. Reading happens on your phone; your documents are never uploaded.', 'Полис, выписка или гарантийный талон. Распознавание идёт на телефоне, документы никуда не отправляются.', 'Police, Abrechnung oder Garantieschein. Die Erkennung läuft auf deinem Handy, nichts wird hochgeladen.'],
  'Zamanı gelince\nhatırlatalım.': ['We\'ll remind you\nwhen it\'s time.', 'Напомним,\nкогда придёт время.', 'Wir erinnern dich\nrechtzeitig.'],
  '30, 7 ve 1 gün kala, son gün sabahı bildirim gelir. Bunun için bildirim izni vermen yeterli.': ['You get a notification 30, 7 and 1 day before, and on the morning of the due date. Just allow notifications.', 'Уведомления приходят за 30, 7 и 1 день и утром в последний день. Нужно только разрешить уведомления.', 'Du bekommst 30, 7 und 1 Tag vorher sowie am Morgen des Fälligkeitstags eine Mitteilung. Erlaube dafür nur Mitteilungen.'],
  'Atla': ['Skip', 'Пропустить', 'Überspringen'],
  'Başla': ['Start', 'Начать', 'Los'],
  'Bildirimlere izin ver ve başla': ['Allow notifications and start', 'Разрешить уведомления и начать', 'Mitteilungen erlauben und starten'],
  'Devam': ['Continue', 'Далее', 'Weiter'],
  'BİTİŞ: 14.12.2026': ['EXPIRES: 14.12.2026', 'ДО: 14.12.2026', 'ABLAUF: 14.12.2026'],
  'Okundu: 14 Aralık 2026': ['Read: 14 December 2026', 'Распознано: 14 декабря 2026', 'Erkannt: 14. Dezember 2026'],
  '7 gün kaldı · Son gün 12 Kasım': ['7 days left · Due 12 November', 'Осталось 7 дней · Срок 12 ноября', 'Noch 7 Tage · Fällig am 12. November'],
  'Deneme başladı: {0} gün boyunca her şey açık.': ['Trial started: everything is unlocked for {d:0}.', 'Пробный период начался: всё доступно {d:0}.', 'Testzeit gestartet: {d:0} lang ist alles freigeschaltet.'],
  'Abonelik, uygulama mağazada yayınlanınca açılacak.': ['Subscriptions open once the app is live in the store.', 'Подписка станет доступна после выхода приложения в магазине.', 'Abos sind verfügbar, sobald die App im Store ist.'],
  'Teşekkürler! Aboneliğin aktif.': ['Thank you! Your subscription is active.', 'Спасибо! Подписка активна.', 'Danke! Dein Abo ist aktiv.'],
  'Satın alımlar, uygulama mağazada yayınlanınca geri yüklenebilecek.': ['Purchases can be restored once the app is live in the store.', 'Покупки можно будет восстановить после выхода приложения в магазине.', 'Käufe lassen sich wiederherstellen, sobald die App im Store ist.'],
  'Aboneliğin geri yüklendi.': ['Your subscription was restored.', 'Подписка восстановлена.', 'Dein Abo wurde wiederhergestellt.'],
  'Bu hesapta aktif abonelik bulunamadı.': ['No active subscription found on this account.', 'На этом аккаунте нет активной подписки.', 'Kein aktives Abo in diesem Konto gefunden.'],
  'Kapat': ['Close', 'Закрыть', 'Schließen'],
  'Deneme süren bitti': ['Your trial has ended', 'Пробный период закончился', 'Deine Testzeit ist vorbei'],
  'Deneme: {0} gün kaldı': ['Trial: {d:0} left', 'Пробный период: осталось {d:0}', 'Testzeit: noch {d:0}'],
  'İlk ay bizden': ['First month on us', 'Первый месяц бесплатно', 'Erster Monat gratis'],
  'Hatırlatmalar durdu. Devam etmek için abone ol.': ['Reminders stopped. Subscribe to continue.', 'Напоминания остановлены. Оформите подписку.', 'Erinnerungen pausiert. Abonniere, um weiterzumachen.'],
  'Şimdi abone ol,\nhiçbir hatırlatmayı kaçırma.': ['Subscribe now,\nnever miss a reminder.', 'Оформите подписку\nи не пропускайте сроки.', 'Jetzt abonnieren,\nkeine Erinnerung verpassen.'],
  '{0} gün ücretsiz,\nkart bilgisi gerekmez.': ['{d:0} free,\nno card needed.', '{d:0} бесплатно,\nбез данных карты.', '{d:0} gratis,\nohne Kartendaten.'],
  'Sınırsız belge, garanti ve ödeme': ['Unlimited documents, warranties and payments', 'Без ограничений: документы, гарантии, платежи', 'Unbegrenzt Dokumente, Garantien und Zahlungen'],
  'Fotoğraftan otomatik tarih okuma': ['Automatic date reading from photos', 'Автоматическое распознавание дат с фото', 'Automatische Datumserkennung per Foto'],
  '30, 7, 1 gün kala hatırlatmalar': ['Reminders 30, 7 and 1 day before', 'Напоминания за 30, 7 и 1 день', 'Erinnerungen 30, 7 und 1 Tag vorher'],
  'Türkiye takvimi: muayene, MTV, emlak vergisi': ['Türkiye calendar: inspection, vehicle tax, property tax', 'Календарь Турции: техосмотр, MTV, налог на недвижимость', 'Türkei-Kalender: HU, Kfz-Steuer, Grundsteuer'],
  'Uygulama kilidi ve yedekleme': ['App lock and backup', 'Блокировка и резервная копия', 'App-Sperre und Backup'],
  'Yıllık': ['Yearly', 'Годовая', 'Jährlich'],
  'Aylığa göre %33 daha ucuz': ['33% cheaper than monthly', 'На 33% дешевле помесячной', '33 % günstiger als monatlich'],
  'En avantajlı': ['Best value', 'Выгоднее всего', 'Bester Preis'],
  'Aylık': ['Monthly', 'Ежемесячная', 'Monatlich'],
  'İstediğin zaman iptal et': ['Cancel anytime', 'Отмена в любое время', 'Jederzeit kündbar'],
  'Abone ol · {0}': ['Subscribe · {0}', 'Подписаться · {0}', 'Abonnieren · {0}'],
  '{0} / yıl': ['{0} / year', '{0} / год', '{0} / Jahr'],
  '{0} / ay': ['{0} / month', '{0} / мес.', '{0} / Monat'],
  '{0} gün ücretsiz başla': ['Start {d:0} free', 'Начать бесплатно на {d:0}', '{d:0} gratis starten'],
  'yıllık {0}': ['{0} per year', '{0} в год', '{0} pro Jahr'],
  'aylık {0}': ['{0} per month', '{0} в месяц', '{0} pro Monat'],
  'Abonelik, iptal edilmedikçe {0} olarak otomatik yenilenir. Yenilemeden en az 24 saat önce App Store / Google Play hesap ayarlarından iptal edebilirsin. Abone olmasan da kayıtların silinmez.': ['The subscription renews automatically at {0} unless cancelled. You can cancel in your App Store / Google Play account settings at least 24 hours before renewal. Your items are kept even without a subscription.', 'Подписка продлевается автоматически: {0}, пока вы её не отмените. Отменить можно в настройках App Store / Google Play минимум за 24 часа до продления. Без подписки ваши записи не удаляются.', 'Das Abo verlängert sich automatisch für {0}, solange du nicht kündigst. Kündigen kannst du spätestens 24 Stunden vor der Verlängerung in den App-Store- bzw. Google-Play-Einstellungen. Deine Einträge bleiben auch ohne Abo erhalten.'],
  'Deneme için kart ya da ödeme bilgisi istenmez. {0} gün sonra devam etmek istersen {1} ile abone olabilirsin. Abone olmasan da kayıtların silinmez.': ['No card or payment details needed for the trial. After {d:0}, you can subscribe for {1} if you want to continue. Your items are kept even without a subscription.', 'Для пробного периода не нужны карта и платёжные данные. Через {d:0} можно оформить подписку за {1}. Без подписки ваши записи не удаляются.', 'Für die Testzeit brauchst du keine Karten- oder Zahlungsdaten. Danach kannst du für {1} abonnieren. Deine Einträge bleiben auch ohne Abo erhalten.'],
  'Test sürümü: şu an ödeme alınmaz.': ['Test version: no payments are taken yet.', 'Тестовая версия: оплата пока не взимается.', 'Testversion: Es wird noch nichts berechnet.'],
  'Satın alımları geri yükle': ['Restore purchases', 'Восстановить покупки', 'Käufe wiederherstellen'],
  'Kullanım şartları': ['Terms of use', 'Условия использования', 'Nutzungsbedingungen'],
  'Gizlilik': ['Privacy', 'Конфиденциальность', 'Datenschutz'],
  'Aboneliğin aktif': ['Your subscription is active', 'Подписка активна', 'Dein Abo ist aktiv'],
  'Bütün özellikler açık. Aboneliğini App Store ya da Google Play hesap ayarlarından yönetebilirsin.': ['All features are unlocked. Manage your subscription in your App Store or Google Play account settings.', 'Все функции доступны. Управлять подпиской можно в настройках App Store или Google Play.', 'Alle Funktionen sind freigeschaltet. Verwalte dein Abo in den App-Store- oder Google-Play-Einstellungen.'],
  'Aboneliği yönet': ['Manage subscription', 'Управление подпиской', 'Abo verwalten'],
  'Ödeme sistemi henüz hazır değil.': ['The payment system is not ready yet.', 'Платёжная система ещё не готова.', 'Das Zahlungssystem ist noch nicht bereit.'],
  'Paketler yüklenemedi. İnternet bağlantını kontrol et.': ['Couldn\'t load plans. Check your internet connection.', 'Не удалось загрузить тарифы. Проверьте интернет.', 'Pakete konnten nicht geladen werden. Prüfe deine Internetverbindung.'],
  'Satın alma tamamlanamadı.': ['The purchase couldn\'t be completed.', 'Покупка не завершена.', 'Der Kauf konnte nicht abgeschlossen werden.'],
  'Hatırlatmalar saat kaçta gelsin?': ['What time should reminders arrive?', 'Во сколько присылать напоминания?', 'Um wie viel Uhr sollen Erinnerungen kommen?'],
  'Hatırlatmalar artık {0}\'da gelecek.': ['Reminders will now arrive at {0}.', 'Теперь напоминания будут приходить в {0}.', 'Erinnerungen kommen jetzt um {0} Uhr.'],
  'Yedeğe şifre koy': ['Set a backup password', 'Задайте пароль для копии', 'Backup-Passwort festlegen'],
  'Yedeğin şifresi': ['Backup password', 'Пароль резервной копии', 'Backup-Passwort'],
  'Yedek dosyan bu şifreyle kilitlenir. Şifreyi biz de bilmeyiz; unutursan yedek açılamaz. Telefonun şifreyi kaydetmeyi önerirse kabul et.': ['Your backup file is locked with this password. We don\'t know it either; if you forget it, the backup can\'t be opened. If your phone offers to save the password, accept.', 'Файл копии будет защищён этим паролем. Мы его не знаем: если забудете, копию не открыть. Если телефон предложит сохранить пароль, согласитесь.', 'Deine Backup-Datei wird mit diesem Passwort gesperrt. Wir kennen es auch nicht: Wenn du es vergisst, lässt sich das Backup nicht öffnen. Wenn dein Handy anbietet, das Passwort zu speichern, nimm an.'],
  'Yedeği alırken koyduğun şifreyi yaz.': ['Enter the password you set for the backup.', 'Введите пароль, заданный при создании копии.', 'Gib das Passwort ein, das du beim Backup festgelegt hast.'],
  'İpucu: {0}': ['Hint: {0}', 'Подсказка: {0}', 'Hinweis: {0}'],
  'Şifre': ['Password', 'Пароль', 'Passwort'],
  'Şifre (tekrar)': ['Password (again)', 'Пароль (ещё раз)', 'Passwort (wiederholen)'],
  'İpucu (isteğe bağlı), ör. annemin doğum yılı': ['Hint (optional), e.g. my mother\'s birth year', 'Подсказка (необязательно), напр. год рождения мамы', 'Hinweis (optional), z. B. Geburtsjahr meiner Mutter'],
  'İpucu dosyada şifresiz durur, şifrenin kendisini yazma.': ['The hint is stored unencrypted; don\'t write the password itself.', 'Подсказка хранится в файле открыто, не пишите сам пароль.', 'Der Hinweis wird unverschlüsselt gespeichert, schreib nicht das Passwort selbst.'],
  'Vazgeç': ['Cancel', 'Отмена', 'Abbrechen'],
  'En az 6 karakter olsun.': ['Use at least 6 characters.', 'Минимум 6 символов.', 'Mindestens 6 Zeichen.'],
  'İki şifre aynı değil.': ['The passwords don\'t match.', 'Пароли не совпадают.', 'Die Passwörter stimmen nicht überein.'],
  'İpucu şifrenin kendisini içermesin.': ['The hint must not contain the password.', 'Подсказка не должна содержать пароль.', 'Der Hinweis darf das Passwort nicht enthalten.'],
  'Yedeği oluştur': ['Create backup', 'Создать копию', 'Backup erstellen'],
  'Aç': ['Open', 'Открыть', 'Öffnen'],
  'Henüz yedeklenecek kayıt yok.': ['Nothing to back up yet.', 'Пока нечего сохранять.', 'Noch nichts zum Sichern.'],
  'Yedek hazırlanıyor…': ['Preparing backup…', 'Готовим копию…', 'Backup wird erstellt…'],
  'Yedek dosyası oluşturulamadı.': ['Couldn\'t create the backup file.', 'Не удалось создать файл копии.', 'Backup-Datei konnte nicht erstellt werden.'],
  'Yedek açılıyor…': ['Opening backup…', 'Открываем копию…', 'Backup wird geöffnet…'],
  'Yeni kayıt bulunamadı (hepsi zaten var).': ['No new items found (all already exist).', 'Новых записей нет (все уже есть).', 'Keine neuen Einträge (alle schon vorhanden).'],
  '{0} kayıt geri yüklendi.': ['{i:0} restored.', 'Восстановлено: {i:0}.', '{i:0} wiederhergestellt.'],
  'Şifre yanlış. Tekrar dene.': ['Wrong password. Try again.', 'Неверный пароль. Попробуйте ещё раз.', 'Falsches Passwort. Versuch es nochmal.'],
  'Bu dosya bir Vakitbil yedeği değil ya da bozuk.': ['This file is not a Vakitbil backup or it is damaged.', 'Это не копия Vakitbil, или файл повреждён.', 'Diese Datei ist kein Vakitbil-Backup oder beschädigt.'],
  'E-posta uygulaması açılamadı. Adres kopyalandı: {0}': ['Couldn\'t open your email app. Address copied: {0}', 'Не удалось открыть почту. Адрес скопирован: {0}', 'E-Mail-App ließ sich nicht öffnen. Adresse kopiert: {0}'],
  'Deneme bitti, hatırlatmalar durdu': ['Trial ended, reminders stopped', 'Пробный период закончился, напоминания остановлены', 'Testzeit vorbei, Erinnerungen pausiert'],
  '{0} gün ücretsiz dene': ['Try free for {d:0}', 'Бесплатно {d:0}', '{d:0} gratis testen'],
  'Türkiye takvimi': ['Türkiye calendar', 'Календарь Турции', 'Türkei-Kalender'],
  'Tarihleri otomatik ekle': ['Add dates automatically', 'Добавить даты автоматически', 'Termine automatisch eintragen'],
  'Araç muayenesi, MTV ve emlak vergisi taksitleri': ['Vehicle inspection, vehicle tax and property tax instalments', 'Техосмотр, транспортный налог и налог на недвижимость', 'HU, Kfz-Steuer und Grundsteuer-Raten'],
  'Bildirim saati': ['Notification time', 'Время уведомлений', 'Uhrzeit der Mitteilungen'],
  'Hatırlatmalar her gün {0}\'da gelir': ['Reminders arrive at {0}', 'Напоминания приходят в {0}', 'Erinnerungen kommen um {0} Uhr'],
  'Güvenlik': ['Security', 'Безопасность', 'Sicherheit'],
  'Uygulama kilidi': ['App lock', 'Блокировка приложения', 'App-Sperre'],
  'Telefon uygulamasında kullanılabilir': ['Available in the phone app', 'Доступно в приложении на телефоне', 'In der Handy-App verfügbar'],
  'Açarken Face ID, parmak izi ya da telefon şifresi': ['Face ID, fingerprint or phone passcode when opening', 'Face ID, отпечаток или код телефона при входе', 'Face ID, Fingerabdruck oder Handy-PIN beim Öffnen'],
  'Yedekleme': ['Backup', 'Резервная копия', 'Backup'],
  'Yedek dosyası kaydet': ['Save backup file', 'Сохранить копию', 'Backup-Datei speichern'],
  'Kayıtlar ve belge fotoğrafları, şifreyle kilitli tek dosya. iCloud Drive, Google Drive ya da WhatsApp\'a kaydet.': ['Items and document photos in one password-locked file. Save it to iCloud Drive, Google Drive or WhatsApp.', 'Записи и фото документов в одном файле под паролем. Сохраните в iCloud Drive, Google Drive или WhatsApp.', 'Einträge und Dokumentfotos in einer passwortgeschützten Datei. Speichere sie in iCloud Drive, Google Drive oder WhatsApp.'],
  'Yedekten geri yükle': ['Restore from backup', 'Восстановить из копии', 'Aus Backup wiederherstellen'],
  'Yeni telefonda .vakitbil yedek dosyanı seç': ['On your new phone, pick your .vakitbil backup file', 'На новом телефоне выберите файл .vakitbil', 'Wähle auf dem neuen Handy deine .vakitbil-Datei'],
  'Destek': ['Support', 'Поддержка', 'Support'],
  'Sorun bildir': ['Report a problem', 'Сообщить о проблеме', 'Problem melden'],
  'Bir hata mı gördün? Bize yaz, düzeltelim.': ['Found a bug? Write to us and we\'ll fix it.', 'Нашли ошибку? Напишите нам, исправим.', 'Fehler gefunden? Schreib uns, wir beheben ihn.'],
  'Vakitbil - Sorun bildirimi': ['Vakitbil - Problem report', 'Vakitbil - Сообщение о проблеме', 'Vakitbil - Problemmeldung'],
  'Öneri gönder': ['Send a suggestion', 'Предложить идею', 'Vorschlag senden'],
  'Eklenmesini istediğin bir şey var mı?': ['Is there something you want us to add?', 'Чего вам не хватает?', 'Fehlt dir etwas?'],
  'Vakitbil - Öneri': ['Vakitbil - Suggestion', 'Vakitbil - Предложение', 'Vakitbil - Vorschlag'],
  'Hakkında': ['About', 'О приложении', 'Über'],
  'Gizlilik politikası': ['Privacy policy', 'Политика конфиденциальности', 'Datenschutzerklärung'],
  'Kayıtların sadece bu cihazda tutulur. Kart numarası, şifre istenmez.': ['Your items stay on this device only. No card numbers or passwords are asked.', 'Записи хранятся только на этом устройстве. Номер карты и пароли не запрашиваются.', 'Deine Einträge bleiben nur auf diesem Gerät. Keine Kartennummern oder Passwörter.'],
  'KVKK aydınlatma metni': ['KVKK data notice (Turkish)', 'Уведомление KVKK (на турецком)', 'KVKK-Datenhinweis (Türkisch)'],
  'Kullanım ve abonelik şartları': ['Terms of use and subscription', 'Условия использования и подписки', 'Nutzungs- und Abo-Bedingungen'],
  '{0} · sürüm {1}': ['{0} · version {1}', '{0} · версия {1}', '{0} · Version {1}'],
  'Dil': ['Language', 'Язык', 'Sprache'],
  'İlk tescil tarihi (ruhsatta yazar)': ['First registration date (on the vehicle licence)', 'Дата первой регистрации (в техпаспорте)', 'Erstzulassung (steht im Fahrzeugschein)'],
  'Muayene için ilk tescil tarihini seç.': ['Pick the first registration date for the inspection.', 'Выберите дату первой регистрации для техосмотра.', 'Wähle die Erstzulassung für die HU.'],
  'En az bir seçenek işaretle.': ['Tick at least one option.', 'Отметьте хотя бы один вариант.', 'Wähle mindestens eine Option.'],
  'Bu tarihler zaten ekli.': ['These dates are already added.', 'Эти даты уже добавлены.', 'Diese Termine sind schon eingetragen.'],
  '{0} tarih eklendi, hatırlatmalar kuruldu.': ['{dt:0} added, reminders set.', 'Добавлено: {dt:0}, напоминания настроены.', '{dt:0} eingetragen, Erinnerungen gesetzt.'],
  'Bilmen gereken resmi tarihleri senin yerine hesaplayıp ekleyelim.': ['We\'ll work out the official Turkish dates you need to know and add them for you.', 'Мы рассчитаем и добавим официальные сроки в Турции, которые нужно знать.', 'Wir berechnen die wichtigen offiziellen Termine in der Türkei und tragen sie für dich ein.'],
  'ARACIN': ['YOUR VEHICLE', 'ВАШ АВТОМОБИЛЬ', 'DEIN FAHRZEUG'],
  'Plaka (örn. 34 ABC 123)': ['Plate (e.g. 34 ABC 123)', 'Номер (напр. 34 ABC 123)', 'Kennzeichen (z. B. 34 ABC 123)'],
  'İlk tescil: {0}': ['First registration: {0}', 'Первая регистрация: {0}', 'Erstzulassung: {0}'],
  'Ticari araç (taksi, kamyonet vb.)': ['Commercial vehicle (taxi, van etc.)', 'Коммерческий транспорт (такси, фургон и т. п.)', 'Nutzfahrzeug (Taxi, Transporter usw.)'],
  'Hususi otomobil: ilk 3 yıl, sonra 2 yılda bir': ['Private car: first after 3 years, then every 2 years', 'Легковой авто: первый через 3 года, потом каждые 2 года', 'Privat-Pkw: erst nach 3 Jahren, dann alle 2 Jahre'],
  'Sıradaki muayene: {0}': ['Next inspection: {0}', 'Следующий техосмотр: {0}', 'Nächste HU: {0}'],
  'MTV taksitleri': ['Vehicle tax (MTV) instalments', 'Транспортный налог (MTV)', 'Kfz-Steuer (MTV), Raten'],
  'Ocak sonu ve Temmuz sonu': ['End of January and end of July', 'Конец января и конец июля', 'Ende Januar und Ende Juli'],
  'EVİN': ['YOUR HOME', 'ВАШЕ ЖИЛЬЁ', 'DEINE WOHNUNG'],
  'Emlak vergisi taksitleri': ['Property tax instalments', 'Налог на недвижимость', 'Grundsteuer-Raten'],
  'Mayıs sonu ve Kasım sonu (ev sahibiysen)': ['End of May and end of November (if you own it)', 'Конец мая и конец ноября (если вы собственник)', 'Ende Mai und Ende November (wenn sie dir gehört)'],
  'Not (örn. Kadıköy daire)': ['Note (e.g. Kadıköy flat)', 'Заметка (напр. квартира в Кадыкёй)', 'Notiz (z. B. Wohnung Kadıköy)'],
  'Tarihler genel kurallara göre hesaplanır. Aracının muayene tarihini TÜVTÜRK\'ten, vergi tarihlerini GİB\'den teyit et.': ['Dates follow the general rules. Confirm your inspection date with TÜVTÜRK and tax dates with GİB.', 'Даты рассчитаны по общим правилам. Уточните дату техосмотра в TÜVTÜRK, а налоговые сроки — в GİB.', 'Die Termine folgen den allgemeinen Regeln. Prüfe die HU bei TÜVTÜRK und die Steuertermine bei GİB.'],
  'Takvimime ekle': ['Add to my calendar', 'Добавить в мой календарь', 'In meinen Kalender'],
  'MTV 1. taksit': ['Vehicle tax (MTV) 1st instalment', 'Транспортный налог (MTV), 1-й платёж', 'Kfz-Steuer (MTV), 1. Rate'],
  'MTV 2. taksit': ['Vehicle tax (MTV) 2nd instalment', 'Транспортный налог (MTV), 2-й платёж', 'Kfz-Steuer (MTV), 2. Rate'],
  'Emlak vergisi 1. taksit': ['Property tax 1st instalment', 'Налог на недвижимость, 1-й платёж', 'Grundsteuer, 1. Rate'],
  'Emlak vergisi 2. taksit': ['Property tax 2nd instalment', 'Налог на недвижимость, 2-й платёж', 'Grundsteuer, 2. Rate'],
  'TÜVTÜRK randevusu al': ['Book a TÜVTÜRK appointment', 'Записаться в TÜVTÜRK', 'TÜVTÜRK-Termin buchen'],
  'Vergiyi öde (GİB)': ['Pay the tax (GİB)', 'Оплатить налог (GİB)', 'Steuer zahlen (GİB)'],
  'Nüfus randevusu al': ['Book a registry office appointment', 'Записаться в ЗАГС (Nüfus)', 'Termin beim Einwohneramt (Nüfus)'],
  'DASK poliçeni sorgula': ['Check your DASK policy', 'Проверить полис DASK', 'DASK-Police prüfen'],
  'Aboneliği yönet / iptal et': ['Manage / cancel subscription', 'Управлять / отменить подписку', 'Abo verwalten / kündigen'],
  'Vakitbil yedeği': ['Vakitbil backup', 'Копия Vakitbil', 'Vakitbil-Backup'],
  'İkamet izni': ['Residence permit (ikamet)', 'ВНЖ (ikamet)', 'Aufenthaltserlaubnis (İkamet)'],
  'Kartın geçerlilik tarihi': ['Card expiry date', 'Срок действия карты', 'Gültig bis (Karte)'],
  'İkamet iznini uzat (Göç İdaresi)': ['Extend residence permit (Migration office)', 'Продлить ВНЖ (Göç İdaresi)', 'Aufenthalt verlängern (Migrationsamt)'],
  'Ücretsiz denemen yarın bitiyor': ['Your free trial ends tomorrow', 'Пробный период заканчивается завтра', 'Deine Testzeit endet morgen'],
  'Hatırlatmalar durmasın diye uygulamadan abone olabilirsin.': ['Subscribe in the app so your reminders keep coming.', 'Оформите подписку в приложении, чтобы напоминания не прекратились.', 'Abonniere in der App, damit deine Erinnerungen weiterlaufen.'],
};
