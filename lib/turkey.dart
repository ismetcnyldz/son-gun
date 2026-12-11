// Türkiye'ye özel otomatik tarihler ve yenileme bağlantıları
import 'models.dart';
import 'i18n.dart';

/// Araç muayenesi: hususi otomobilde ilk muayene tescilden 3 yıl sonra, sonra 2 yılda bir.
/// Ticari araçta her yıl. (Genel kural; araç türüne göre farklılık olabilir.)
DateTime nextInspection(DateTime firstRegistration, {bool commercial = false, DateTime? now}) {
  final today = dateOnly(now ?? DateTime.now());
  final first = commercial ? 1 : 3;
  final step = commercial ? 1 : 2;
  var d = DateTime(firstRegistration.year + first, firstRegistration.month, firstRegistration.day);
  while (d.isBefore(today)) {
    d = DateTime(d.year + step, d.month, d.day);
  }
  return d;
}

/// Bir sonraki ayın-gününe denk gelen tarih (bugün dahil)
DateTime nextYearly(int month, int day, {DateTime? now}) {
  final today = dateOnly(now ?? DateTime.now());
  final d = monthDay(today.year, month, day);
  return d.isBefore(today) ? monthDay(today.year + 1, month, day) : d;
}

/// Motorlu Taşıtlar Vergisi: 1. taksit Ocak sonu, 2. taksit Temmuz sonu
List<Item> mtvItems(String plate, String Function() newId) => [
      Item(id: newId(), kind: Kind.belge, title: L('MTV 1. taksit'), note: plate, date: nextYearly(1, 31)),
      Item(id: newId(), kind: Kind.belge, title: L('MTV 2. taksit'), note: plate, date: nextYearly(7, 31)),
    ];

/// Emlak vergisi: 1. taksit Mayıs sonu, 2. taksit Kasım sonu
List<Item> propertyTaxItems(String note, String Function() newId) => [
      Item(id: newId(), kind: Kind.belge, title: L('Emlak vergisi 1. taksit'), note: note, date: nextYearly(5, 31)),
      Item(id: newId(), kind: Kind.belge, title: L('Emlak vergisi 2. taksit'), note: note, date: nextYearly(11, 30)),
    ];

class RenewLink {
  const RenewLink(this.label, this.url);
  final String label;
  final String url;
}

/// Kaydın başlığına göre resmi yenileme / ödeme bağlantısı
RenewLink? renewLinkFor(Item it) {
  final t = trLower('${canonTr(it.title)} ${it.title} ${it.note}');
  if (t.contains('muayene')) return RenewLink(L('TÜVTÜRK randevusu al'), 'https://www.tuvturk.com.tr');
  if (t.contains('mtv') || t.contains('emlak vergisi')) return RenewLink(L('Vergiyi öde (GİB)'), 'https://dijital.gib.gov.tr');
  if (t.contains('pasaport') || t.contains('kimlik') || t.contains('ehliyet')) {
    return RenewLink(L('Nüfus randevusu al'), 'https://randevu.nvi.gov.tr');
  }
  if (t.contains('ikamet')) return RenewLink(L('İkamet iznini uzat (Göç İdaresi)'), 'https://e-ikamet.goc.gov.tr');
  if (t.contains('dask') || t.contains('zorunlu deprem')) return RenewLink(L('DASK poliçeni sorgula'), 'https://www.dask.gov.tr');
  if (it.kind == Kind.abonelik) {
    for (final (k, url) in _manage) {
      if (RegExp('(^|[^a-zçğıöşü0-9])${RegExp.escape(k)}(?![a-zçğıöşü])').hasMatch(t)) return RenewLink(L('Aboneliği yönet / iptal et'), url);
    }
  }
  return null;
}

/// Abonelik yönetim / iptal sayfaları
const _manage = [
  ('netflix', 'https://www.netflix.com/cancelplan'),
  ('spotify', 'https://www.spotify.com/tr/account/overview/'),
  ('youtube', 'https://www.youtube.com/paid_memberships'),
  ('disney', 'https://www.disneyplus.com/account'),
  ('amazon', 'https://www.amazon.com.tr/gp/primecentral'),
  ('prime', 'https://www.amazon.com.tr/gp/primecentral'),
  ('exxen', 'https://www.exxen.com'),
  ('max', 'https://www.max.com'),
  ('tod', 'https://www.tod.tv'),
  ('gain', 'https://www.gain.tv'),
  ('icloud', 'https://apps.apple.com/account/subscriptions'),
  ('apple', 'https://apps.apple.com/account/subscriptions'),
  ('google one', 'https://one.google.com/settings'),
  ('turkcell', 'https://www.turkcell.com.tr'),
  ('vodafone', 'https://www.vodafone.com.tr'),
  ('türk telekom', 'https://www.turktelekom.com.tr'),
  ('turk telekom', 'https://www.turktelekom.com.tr'),
  ('superonline', 'https://www.superonline.net'),
];
