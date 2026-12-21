// Abonelik ekranı: 1 ay ücretsiz deneme
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import 'billing.dart';

import 'entitlement.dart';
import 'main.dart';
import 'models.dart';
import 'i18n.dart';

/// Mağaza adını cihaza göre sadeleştirir: iPhone'da yalnızca App Store, Android'de yalnızca Google Play yazar.
String storeText(String s) {
  final ios = defaultTargetPlatform == TargetPlatform.iOS;
  final pairs = ios
      ? const {
          'App Store / Google Play': 'App Store',
          'App Store ya da Google Play': 'App Store',
          'App Store or Google Play': 'App Store',
          'App Store или Google Play': 'App Store',
          'App-Store- oder Google-Play-': 'App-Store-',
        }
      : const {
          'App Store / Google Play': 'Google Play',
          'App Store ya da Google Play': 'Google Play',
          'App Store or Google Play': 'Google Play',
          'App Store или Google Play': 'Google Play',
          'App-Store- oder Google-Play-': 'Google-Play-',
        };
  pairs.forEach((a, b) => s = s.replaceAll(a, b));
  return s;
}

class PaywallPage extends StatefulWidget {
  const PaywallPage({super.key, this.firstRun = false});
  final bool firstRun;
  @override
  State<PaywallPage> createState() => _PaywallPageState();
}

class _PaywallPageState extends State<PaywallPage> {
  bool yearly = true;
  bool busy = false;

  String get _yearly => Billing.price(true) ?? Entitlement.yearlyPrice;
  String get _monthly => Billing.price(false) ?? Entitlement.monthlyPrice;

  /// Deneme başlamadıysa: kartsız 30 gün deneme. Başladıysa: abone ol.
  Future<void> _start() async {
    setState(() => busy = true);
    try {
      if (!entitlement.trialStarted) {
        await entitlement.startTrial();
        await store.refreshReminders();
        if (!mounted) return;
        Navigator.of(context).pop(true);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(L('Deneme başladı: {0} gün boyunca her şey açık.', [Entitlement.trialDays])),
        ));
        return;
      }
      if (!Entitlement.billingReady) {
        _toast(L('Abonelik, uygulama mağazada yayınlanınca açılacak.'));
        return;
      }
      final ok = await Billing.buy(yearly);
      await store.refreshReminders();
      if (!mounted) return;
      if (ok) {
        Navigator.of(context).pop(true);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(behavior: SnackBarBehavior.floating, content: Text(L('Teşekkürler! Aboneliğin aktif.'))));
      }
    } catch (e) {
      _toast('$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _restore() async {
    if (!Entitlement.billingReady) return _toast(L('Satın alımlar, uygulama mağazada yayınlanınca geri yüklenebilecek.'));
    try {
      final ok = await Billing.restore();
      await store.refreshReminders();
      _toast(ok ? L('Aboneliğin geri yüklendi.') : L('Bu hesapta aktif abonelik bulunamadı.'));
      if (ok && mounted) setState(() {});
    } catch (e) {
      _toast('$e');
    }
  }

  void _open(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

  void _toast(String t) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t), behavior: SnackBarBehavior.floating));

  Widget _feature(IconData i, String t) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(children: [
          IconBox(icon: i, color: C.accent, size: 36),
          const SizedBox(width: 12),
          Expanded(child: Text(t, style: TextStyle(fontWeight: FontWeight.w700, color: C.ink, fontSize: 15))),
        ]),
      );

  Widget _plan({required bool isYearly, required String title, required String price, required String sub, String? badge}) {
    final sel = yearly == isYearly;
    return GestureDetector(
      onTap: () => setState(() => yearly = isYearly),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: C.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: sel ? C.accent : C.line, width: sel ? 2 : 1),
        ),
        child: Row(children: [
          Icon(sel ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded, color: sel ? C.accent : C.muted),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(title, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: C.ink)),
                if (badge != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: C.accent, borderRadius: BorderRadius.circular(99)),
                    child: Text(badge, style: GoogleFonts.manrope(color: C.onAccent, fontSize: 10.5, fontWeight: FontWeight.w800)),
                  ),
                ],
              ]),
              const SizedBox(height: 2),
              Text(sub, style: TextStyle(color: C.muted, fontSize: 12.5)),
            ]),
          ),
          Text(price, style: display(20)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final expired = entitlement.trialStarted && !entitlement.active;
    final started = entitlement.trialStarted;
    if (entitlement.subscribed) return _thanks();
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    tooltip: L('Kapat'),
                    onPressed: () => Navigator.of(context).pop(false),
                    icon: Icon(Icons.close_rounded, color: C.muted),
                  ),
                ),
                ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: AspectRatio(aspectRatio: 1032 / 600, child: Image.asset('assets/img/paywall.jpg', fit: BoxFit.cover)),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: const LinearGradient(colors: [C.heroA, C.heroB], begin: Alignment.topLeft, end: Alignment.bottomRight),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(expired ? L('Deneme süren bitti') : started ? L('Deneme: {0} gün kaldı', [entitlement.trialDaysLeft]) : L('İlk ay bizden'), style: GoogleFonts.manrope(color: Colors.white70, fontWeight: FontWeight.w800, fontSize: 12, letterSpacing: 1)),
                    const SizedBox(height: 8),
                    Text(expired ? L('Hatırlatmalar durdu. Devam etmek için abone ol.') : started ? L('Şimdi abone ol,\nhiçbir hatırlatmayı kaçırma.') : L('{0} gün ücretsiz,\nkart bilgisi gerekmez.', [Entitlement.trialDays]),
                        style: display(28, color: Colors.white)),
                  ]),
                ),
                const SizedBox(height: 20),
                _feature(Icons.all_inclusive_rounded, L('Sınırsız belge, garanti ve ödeme')),
                _feature(Icons.document_scanner_rounded, L('Fotoğraftan otomatik tarih okuma')),
                _feature(Icons.notifications_active_rounded, L('30, 7, 1 gün kala hatırlatmalar')),
                _feature(Icons.auto_awesome_rounded, L('Türkiye takvimi: muayene, MTV, emlak vergisi')),
                _feature(Icons.lock_rounded, L('Uygulama kilidi ve yedekleme')),
                const SizedBox(height: 8),
                _plan(isYearly: true, title: L('Yıllık'), price: _yearly, sub: L('Aylığa göre %33 daha ucuz'), badge: L('En avantajlı')),
                _plan(isYearly: false, title: L('Aylık'), price: _monthly, sub: L('İstediğin zaman iptal et')),
                const SizedBox(height: 6),
                FilledButton(
                  onPressed: busy ? null : _start,
                  child: busy
                      ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: C.onAccent))
                      : Text(started ? L('Abone ol · {0}', [yearly ? L('{0} / yıl', [_yearly]) : L('{0} / ay', [_monthly])]) : L('{0} gün ücretsiz başla', [Entitlement.trialDays])),
                ),
                const SizedBox(height: 10),
                Text(
                  started
                      ? storeText(L('Abonelik, iptal edilmedikçe {0} olarak otomatik yenilenir. Yenilemeden en az 24 saat önce App Store / Google Play hesap ayarlarından iptal edebilirsin. Abone olmasan da kayıtların silinmez.',
                          [yearly ? L('yıllık {0}', [_yearly]) : L('aylık {0}', [_monthly])]))
                      : L('Deneme için kart ya da ödeme bilgisi istenmez. {0} gün sonra devam etmek istersen {1} ile abone olabilirsin. Abone olmasan da kayıtların silinmez.',
                          [Entitlement.trialDays, yearly ? L('yıllık {0}', [_yearly]) : L('aylık {0}', [_monthly])]),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: C.muted, fontSize: 12, height: 1.4),
                ),
                if (!Entitlement.billingReady && !storeShots) ...[
                  const SizedBox(height: 8),
                  Text(L('Test sürümü: şu an ödeme alınmaz.'), textAlign: TextAlign.center, style: TextStyle(color: C.amber, fontSize: 12, fontWeight: FontWeight.w700)),
                ],
                const SizedBox(height: 6),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  TextButton(onPressed: _restore, child: Text(L('Satın alımları geri yükle'))),
                ]),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  TextButton(onPressed: () => _open(termsUrl), child: Text(L('Kullanım şartları'), style: TextStyle(color: C.muted, fontSize: 12))),
                  Text('·', style: TextStyle(color: C.muted)),
                  TextButton(onPressed: () => _open(privacyUrl), child: Text(L('Gizlilik'), style: TextStyle(color: C.muted, fontSize: 12))),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _thanks() => Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              ClipRRect(borderRadius: BorderRadius.circular(22), child: Image.asset('assets/img/paywall.jpg', width: 300)),
              const SizedBox(height: 18),
              Text(L('Aboneliğin aktif'), style: display(30)),
              const SizedBox(height: 10),
              Text(storeText(L('Bütün özellikler açık. Aboneliğini App Store ya da Google Play hesap ayarlarından yönetebilirsin.')),
                  textAlign: TextAlign.center, style: TextStyle(color: C.muted, height: 1.4)),
              const SizedBox(height: 18),
              OutlinedButton(
                onPressed: () => _open(defaultTargetPlatform == TargetPlatform.iOS
                    ? 'https://apps.apple.com/account/subscriptions'
                    : 'https://play.google.com/store/account/subscriptions'),
                child: Text(L('Aboneliği yönet')),
              ),
            ]),
          ),
        ),
      );
}
