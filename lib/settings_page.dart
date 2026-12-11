// Ayarlar: görünüm, kilit, Türkiye takvimi, yedekleme
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:url_launcher/url_launcher.dart';

import 'backup_file.dart';
import 'entitlement.dart';
import 'lock.dart';
import 'main.dart';
import 'models.dart';
import 'notify.dart';
import 'paywall.dart';
import 'turkey.dart';
import 'i18n.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  void _toast(String t) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t), behavior: SnackBarBehavior.floating));

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 22, 4, 8),
        child: Text(t.toUpperCase(), style: GoogleFonts.manrope(fontSize: 11, letterSpacing: 1.1, fontWeight: FontWeight.w800, color: C.muted)),
      );

  Widget _tile({required IconData icon, required String title, String? sub, Widget? trailing, VoidCallback? onTap, Color? color}) => Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          leading: IconBox(icon: icon, color: color ?? C.accent, size: 40),
          title: Text(title, style: TextStyle(fontWeight: FontWeight.w800, color: C.ink)),
          subtitle: sub == null ? null : Text(sub, style: TextStyle(color: C.muted, fontSize: 12.5)),
          trailing: trailing ?? (onTap == null ? null : Icon(Icons.chevron_right_rounded, color: C.muted)),
          onTap: onTap,
        ),
      );

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: Notifier.hour, minute: Notifier.minute),
      helpText: L('Hatırlatmalar saat kaçta gelsin?'),
      builder: (ctx, child) => MediaQuery(data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true), child: child!),
    );
    if (t == null) return;
    await Notifier.setTime(t.hour, t.minute, store.items);
    if (mounted) setState(() {});
    _toast(L('Hatırlatmalar artık {0}\'da gelecek.', [Notifier.timeText]));
  }

  /// Şifre sorar. confirm: yeni yedek (iki kez + ipucu). Dönüş: (şifre, ipucu)
  Future<(String, String)?> _askPassword({required bool confirm, String? hint}) async {
    final a = TextEditingController();
    final b = TextEditingController();
    final h = TextEditingController();
    String? err;
    final res = await showDialog<(String, String)>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          backgroundColor: C.card,
          title: Text(confirm ? L('Yedeğe şifre koy') : L('Yedeğin şifresi'), style: display(22)),
          content: SingleChildScrollView(
            child: AutofillGroup(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(
                  confirm
                      ? L('Yedek dosyan bu şifreyle kilitlenir. Şifreyi biz de bilmeyiz; unutursan yedek açılamaz. Telefonun şifreyi kaydetmeyi önerirse kabul et.')
                      : L('Yedeği alırken koyduğun şifreyi yaz.'),
                  style: TextStyle(color: C.muted, fontSize: 13, height: 1.4),
                ),
                if (!confirm && hint != null)
                  Container(
                    margin: const EdgeInsets.only(top: 10),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: C.card2, borderRadius: BorderRadius.circular(12)),
                    child: Row(children: [
                      Icon(Icons.lightbulb_rounded, size: 18, color: C.amber),
                      const SizedBox(width: 8),
                      Expanded(child: Text(L('İpucu: {0}', [hint]), style: TextStyle(fontWeight: FontWeight.w700, color: C.ink))),
                    ]),
                  ),
                const SizedBox(height: 12),
                TextField(
                  controller: a,
                  obscureText: true,
                  autofocus: true,
                  autofillHints: [confirm ? AutofillHints.newPassword : AutofillHints.password],
                  decoration: InputDecoration(hintText: L('Şifre')),
                ),
                if (confirm) ...[
                  const SizedBox(height: 8),
                  TextField(controller: b, obscureText: true, autofillHints: const [AutofillHints.newPassword], decoration: InputDecoration(hintText: L('Şifre (tekrar)'))),
                  const SizedBox(height: 8),
                  TextField(controller: h, maxLength: 60, decoration: InputDecoration(hintText: L('İpucu (isteğe bağlı), ör. annemin doğum yılı'), counterText: '')),
                  Text(L('İpucu dosyada şifresiz durur, şifrenin kendisini yazma.'), style: TextStyle(color: C.muted, fontSize: 11.5)),
                ],
                if (err != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(err!, style: TextStyle(color: C.red, fontSize: 12.5))),
              ]),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(L('Vazgeç'))),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(100, 44)),
              onPressed: () {
                if (confirm && a.text.length < 6) return setD(() => err = L('En az 6 karakter olsun.'));
                if (confirm && a.text != b.text) return setD(() => err = L('İki şifre aynı değil.'));
                if (confirm && h.text.trim().isNotEmpty && h.text.contains(a.text)) return setD(() => err = L('İpucu şifrenin kendisini içermesin.'));
                if (a.text.isEmpty) return;
                TextInput.finishAutofillContext();
                Navigator.pop(ctx, (a.text, h.text));
              },
              child: Text(confirm ? L('Yedeği oluştur') : L('Aç')),
            ),
          ],
        ),
      ),
    );
    return res;
  }

  Future<void> _shareFile() async {
    if (store.items.isEmpty) return _toast(L('Henüz yedeklenecek kayıt yok.'));
    final r = await _askPassword(confirm: true);
    if (r == null) return;
    _toast(L('Yedek hazırlanıyor…'));
    try {
      await shareBackupFile(r.$1, hint: r.$2);
    } catch (_) {
      _toast(L('Yedek dosyası oluşturulamadı.'));
    }
  }

  Future<void> _importFile() async {
    try {
      final text = await pickBackupFile();
      if (text == null) return;
      String? pw;
      if (text.trimLeft().startsWith(backupPrefixText)) {
        final r = await _askPassword(confirm: false, hint: backupHint(text));
        if (r == null) return;
        pw = r.$1;
        _toast(L('Yedek açılıyor…'));
      }
      final n = await restoreBackup(text, password: pw);
      _toast(n == 0 ? L('Yeni kayıt bulunamadı (hepsi zaten var).') : L('{0} kayıt geri yüklendi.', [n]));
    } on WrongPassword {
      _toast(L('Şifre yanlış. Tekrar dene.'));
    } catch (_) {
      _toast(L('Bu dosya bir Vakitbil yedeği değil ya da bozuk.'));
    }
  }

  void _open(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

  Future<void> _mail(String subject) async {
    final platform = kIsWeb ? 'Web' : Theme.of(context).platform.name;
    final body = '\n\n---\nUygulama: $appName $appVersion\nPlatform: $platform\nKayıt sayısı: ${store.items.length}';
    final uri = Uri.parse('mailto:$supportEmail?subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(body)}');
    final ok = await launchUrl(uri);
    if (!ok) {
      await Clipboard.setData(ClipboardData(text: supportEmail));
      _toast(L('E-posta uygulaması açılamadı. Adres kopyalandı: {0}', [supportEmail]));
    }
  }

  @override
  Widget build(BuildContext context) {
    final sub = entitlement.subscribed
        ? L('Aboneliğin aktif')
        : entitlement.inTrial
            ? L('Ücretsiz deneme: {0} gün kaldı', [entitlement.trialDaysLeft])
            : entitlement.trialStarted
                ? L('Deneme bitti, hatırlatmalar durdu')
                : L('{0} gün ücretsiz dene', [Entitlement.trialDays]);
    return Scaffold(
      appBar: AppBar(title: Text(L('Ayarlar'), style: display(24))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          children: [
            _label(L('Abonelik')),
            _tile(
              icon: Icons.workspace_premium_rounded,
              title: 'Vakitbil Premium',
              sub: sub,
              onTap: () async {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => const PaywallPage()));
                if (mounted) setState(() {});
              },
            ),
            _label(L('Türkiye takvimi')),
            _tile(
              icon: Icons.auto_awesome_rounded,
              title: L('Tarihleri otomatik ekle'),
              sub: L('Araç muayenesi, MTV ve emlak vergisi taksitleri'),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TurkeyCalendarPage())),
            ),
            _label(L('Hatırlatmalar')),
            _tile(
              icon: Icons.schedule_rounded,
              title: L('Bildirim saati'),
              sub: L('Hatırlatmalar her gün {0}\'da gelir', [Notifier.timeText]),
              trailing: Text(Notifier.timeText, style: display(20)),
              onTap: _pickTime,
            ),
            _label(L('Görünüm')),
            for (final (m, t, i) in [
              (ThemeMode.system, L('Telefonla aynı'), Icons.brightness_auto_rounded),
              (ThemeMode.light, L('Açık tema'), Icons.light_mode_rounded),
              (ThemeMode.dark, L('Koyu tema'), Icons.dark_mode_rounded),
            ])
              _tile(
                icon: i,
                title: t,
                trailing: themeMode.value == m ? Icon(Icons.check_circle_rounded, color: C.accent) : null,
                onTap: () async {
                  await setThemeMode(m);
                  if (mounted) setState(() {});
                },
              ),
            _label(L('Dil')),
            _tile(
              icon: Icons.translate_rounded,
              title: 'Dil · Language · Язык · Sprache',
              sub: langFollowsPhone ? '${L('Telefonla aynı')} · ${langNames[lang.value]}' : langNames[lang.value],
              onTap: () async {
                await pickLanguage(context);
                if (mounted) setState(() {});
              },
            ),
            _label(L('Güvenlik')),
            if (kIsWeb)
              _tile(icon: Icons.lock_rounded, title: L('Uygulama kilidi'), sub: L('Telefon uygulamasında kullanılabilir'))
            else
              ValueListenableBuilder<bool>(
                valueListenable: lockEnabled,
                builder: (_, on, __) => _tile(
                  icon: Icons.lock_rounded,
                  title: L('Uygulama kilidi'),
                  sub: L('Açarken Face ID, parmak izi ya da telefon şifresi'),
                  trailing: Switch(
                    value: on,
                    onChanged: (v) async {
                      final err = await setLockEnabled(v);
                      if (err != null) _toast(err);
                    },
                  ),
                ),
              ),
            _label(L('Yedekleme')),
            _tile(
              icon: Icons.ios_share_rounded,
              title: L('Yedek dosyası kaydet'),
              sub: L('Kayıtlar ve belge fotoğrafları, şifreyle kilitli tek dosya. iCloud Drive, Google Drive ya da WhatsApp\'a kaydet.'),
              onTap: _shareFile,
            ),
            _tile(icon: Icons.file_open_rounded, title: L('Yedekten geri yükle'), sub: L('Yeni telefonda .vakitbil yedek dosyanı seç'), onTap: _importFile),
            _label(L('Destek')),
            _tile(icon: Icons.bug_report_rounded, title: L('Sorun bildir'), sub: L('Bir hata mı gördün? Bize yaz, düzeltelim.'), onTap: () => _mail(L('Vakitbil - Sorun bildirimi'))),
            _tile(icon: Icons.lightbulb_rounded, title: L('Öneri gönder'), sub: L('Eklenmesini istediğin bir şey var mı?'), onTap: () => _mail(L('Vakitbil - Öneri'))),
            _label(L('Hakkında')),
            _tile(icon: Icons.shield_moon_rounded, title: L('Gizlilik politikası'), sub: L('Kayıtların sadece bu cihazda tutulur. Kart numarası, şifre istenmez.'), onTap: () => _open(privacyUrl)),
            _tile(icon: Icons.gavel_rounded, title: L('KVKK aydınlatma metni'), onTap: () => _open(kvkkUrl)),
            _tile(icon: Icons.description_rounded, title: L('Kullanım ve abonelik şartları'), onTap: () => _open(termsUrl)),
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Center(child: Text(L('{0} · sürüm {1}', [appName, appVersion]), style: TextStyle(color: C.muted, fontSize: 12))),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- Türkiye takvimi
class TurkeyCalendarPage extends StatefulWidget {
  const TurkeyCalendarPage({super.key});
  @override
  State<TurkeyCalendarPage> createState() => _TurkeyCalendarPageState();
}

class _TurkeyCalendarPageState extends State<TurkeyCalendarPage> {
  final plate = TextEditingController();
  final home = TextEditingController();
  DateTime? registration;
  bool commercial = false;
  bool wantInspection = true;
  bool wantMtv = true;
  bool wantProperty = false;
  int _seq = 0;

  String _id() => '${DateTime.now().microsecondsSinceEpoch}${_seq++}';

  @override
  void dispose() {
    plate.dispose();
    home.dispose();
    super.dispose();
  }

  Future<void> _pickReg() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: registration ?? DateTime(now.year - 3, now.month, now.day),
      firstDate: DateTime(1980),
      lastDate: now,
      helpText: L('İlk tescil tarihi (ruhsatta yazar)'),
    );
    if (d != null) setState(() => registration = d);
  }

  Future<void> _add() async {
    final p = plate.text.trim().toUpperCase();
    final list = <Item>[];
    if (wantInspection) {
      if (registration == null) {
        _toast(L('Muayene için ilk tescil tarihini seç.'));
        return;
      }
      list.add(Item(id: _id(), kind: Kind.belge, title: L('Araç muayenesi'), note: p, date: nextInspection(registration!, commercial: commercial)));
    }
    if (wantMtv) list.addAll(mtvItems(p, _id));
    if (wantProperty) list.addAll(propertyTaxItems(home.text.trim(), _id));
    if (list.isEmpty) {
      _toast(L('En az bir seçenek işaretle.'));
      return;
    }
    final n = await store.addMany(list);
    if (!mounted) return;
    _toast(n == 0 ? L('Bu tarihler zaten ekli.') : L('{0} tarih eklendi, hatırlatmalar kuruldu.', [n]));
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  void _toast(String t) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t), behavior: SnackBarBehavior.floating));

  Widget _check(String title, String sub, bool v, ValueChanged<bool> on) => Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: CheckboxListTile(
          value: v,
          onChanged: (x) => on(x ?? false),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Text(title, style: TextStyle(fontWeight: FontWeight.w800, color: C.ink)),
          subtitle: Text(sub, style: TextStyle(color: C.muted, fontSize: 12.5)),
          activeColor: C.accent,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final preview = wantInspection && registration != null ? nextInspection(registration!, commercial: commercial) : null;
    return Scaffold(
      appBar: AppBar(title: Text(L('Türkiye takvimi'), style: display(24))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          children: [
            Text(L('Bilmen gereken resmi tarihleri senin yerine hesaplayıp ekleyelim.'), style: TextStyle(color: C.muted)),
            const SizedBox(height: 16),
            Text(L('ARACIN'), style: GoogleFonts.manrope(fontSize: 11, letterSpacing: 1.1, fontWeight: FontWeight.w800, color: C.muted)),
            const SizedBox(height: 8),
            TextField(controller: plate, textCapitalization: TextCapitalization.characters, decoration: InputDecoration(hintText: L('Plaka (örn. 34 ABC 123)'))),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _pickReg,
              icon: const Icon(Icons.event_rounded),
              style: OutlinedButton.styleFrom(alignment: Alignment.centerLeft, backgroundColor: C.card),
              label: Text(registration == null ? L('İlk tescil tarihi (ruhsatta yazar)') : L('İlk tescil: {0}', [fmtDate(registration!)])),
            ),
            SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              value: commercial,
              onChanged: (v) => setState(() => commercial = v),
              title: Text(L('Ticari araç (taksi, kamyonet vb.)'), style: TextStyle(color: C.ink, fontWeight: FontWeight.w700)),
              activeThumbColor: C.accent,
            ),
            const SizedBox(height: 4),
            _check(L('Araç muayenesi'),
                preview == null ? L('Hususi otomobil: ilk 3 yıl, sonra 2 yılda bir') : L('Sıradaki muayene: {0}', [fmtDate(preview)]), wantInspection, (v) => setState(() => wantInspection = v)),
            _check(L('MTV taksitleri'), L('Ocak sonu ve Temmuz sonu'), wantMtv, (v) => setState(() => wantMtv = v)),
            const SizedBox(height: 10),
            Text(L('EVİN'), style: GoogleFonts.manrope(fontSize: 11, letterSpacing: 1.1, fontWeight: FontWeight.w800, color: C.muted)),
            const SizedBox(height: 8),
            _check(L('Emlak vergisi taksitleri'), L('Mayıs sonu ve Kasım sonu (ev sahibiysen)'), wantProperty, (v) => setState(() => wantProperty = v)),
            if (wantProperty)
              TextField(controller: home, decoration: InputDecoration(hintText: L('Not (örn. Kadıköy daire)'))),
            const SizedBox(height: 12),
            Text(L('Tarihler genel kurallara göre hesaplanır. Aracının muayene tarihini TÜVTÜRK\'ten, vergi tarihlerini GİB\'den teyit et.'),
                style: TextStyle(color: C.muted, fontSize: 12)),
            const SizedBox(height: 18),
            FilledButton(onPressed: _add, child: Text(L('Takvimime ekle'))),
          ],
        ),
      ),
    );
  }
}
