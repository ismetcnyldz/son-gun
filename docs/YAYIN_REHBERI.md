# Vakitbil: Mağazalara yayın rehberi

Hesaplar açılınca bu sırayla gidilir. Metinler ve form cevapları `docs/MAGAZA_METINLERI.md` içinde, görseller her derlemede `vakitbil.com/store/` altına üretilir.

## Hazır olanlar
- Uygulama: Android (AAB), iPhone, web derleniyor; 4 dil (tr, en, ru, de); 19 test.
- Android yayın imza anahtarı (`vakitbil-upload.jks`), yedeği İsmet'te.
- Otomatik yükleme işi: GitHub → Actions → **Mağazaya yükle** (sırlar eklenince çalışır, sürümü taslak olarak yükler).
- Mağaza metinleri 4 dilde, form cevapları, simge, öne çıkan görsel, ekran görüntüleri (Play 1080×1920, iPhone 6.9" ve 6.3").
- Gizlilik, KVKK, kullanım şartları sayfaları (ad/adres boşlukları yayından önce doldurulacak).
- Destek e-postası: destek@vakitbil.com

## GitHub sırları
GitHub → son-gun → Settings → Secrets and variables → Actions → New repository secret

| Sır adı | Nereden | Ne zaman |
|---|---|---|
| `ANDROID_KEYSTORE_BASE64` | `ANDROID_KEYSTORE_BASE64.txt` dosyasının tamamı | Şimdi |
| `ANDROID_KEY_PASSWORD` | `ANDROID_KEY_PASSWORD.txt` | Şimdi |
| `PLAY_SERVICE_ACCOUNT_JSON` | Google Cloud hizmet hesabı JSON dosyasının tamamı (aşağıda) | Google Play açılınca |
| `APPLE_TEAM_ID` | developer.apple.com → Membership → Team ID | Apple açılınca |
| `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8` | App Store Connect API anahtarı (aşağıda); P8 dosyasının tamamı | Apple açılınca |
| `RC_ANDROID_KEY`, `RC_IOS_KEY` | RevenueCat → Project → API keys (public, `goog_` / `appl_`) | Abonelikler kurulunca |

İlk iki sır eklenince **Derleme** işi bir kez çalıştırılır; bundan sonra AAB gerçek anahtarla imzalanır.

## Google Play
1. **Hesap:** play.google.com/console → kişisel hesap, 25 $. Kimlik, telefon ve Android cihaz doğrulaması.
2. **Uygulama oluştur:** Ad "Vakitbil", varsayılan dil Türkçe (tr-TR), Uygulama, Ücretsiz (abonelik uygulama içinden).
3. **İlk AAB'yi elle yükle:** Google, ilk sürümün panelden elle yüklenmesini ister. Test → Kapalı test → Yeni kanal "Kapalı test" → `Vakitbil.aab` (GitHub Releases → deneme). Play Uygulama İmzalama: "Google yönetsin" (önerilen).
4. **Mağaza girişi:** Metinler `MAGAZA_METINLERI.md`; görseller `vakitbil.com/store/play/`. Çevirileri yönet → en-US, ru-RU, de-DE ekle.
5. **Uygulama içeriği formları:** Gizlilik politikası URL'si, reklam yok, giriş gerekmez, içerik derecelendirmesi anketi, hedef kitle 18+, veri güvenliği (hazır cevaplar), devlet uygulaması değil, finansal özellik: ödeme/kredi hizmeti sunmuyor (sadece hatırlatma).
6. **Kapalı test:** Test kullanıcıları için e-posta listesi oluştur, ülke: Türkiye (istersen tüm ülkeler). Davet linkini test edenlere gönder. 12+ kişi, 14 gün kesintisiz.
7. **Abonelikler:** Para kazanma → Abonelikler:
   - `vakitbil_aylik`, temel plan `aylik`, 1 ay, ₺49,99
   - `vakitbil_yillik`, temel plan `yillik`, 1 yıl, ₺399,99 (KDV dahil; Play ,99 ile bitirir)
8. **Ödeme profili:** Banka hesabı (20/B ise o hesap), vergi bilgileri.
9. **Otomatik yükleme için hizmet hesabı:** Google Cloud Console → yeni proje → "Google Play Android Developer API"yi etkinleştir → Hizmet hesabı oluştur → Anahtar (JSON) indir. Play Console → Kullanıcılar ve izinler → hizmet hesabının e-postasını davet et, Vakitbil için "Sürüm yönetimi" yetkisi. JSON'u `PLAY_SERVICE_ACCOUNT_JSON` sırrına koy.
10. **14 gün dolunca:** Üretim erişimi başvurusu (test sorularına cevaplar: kaç kişi test etti, hangi geri bildirimler geldi, neler düzeltildi). Onaydan sonra **Mağazaya yükle** işi `production` ile çalıştırılır, panelden yayına gönderilir.

## App Store
1. **Hesap:** developer.apple.com/programs → bireysel, yıllık 99 $. Doğrulama iPhone'daki Apple Developer uygulamasıyla.
2. **Anlaşmalar:** App Store Connect → İşletme → Ücretli Uygulamalar anlaşması, banka ve vergi formu (Türkiye için W-8BEN). Abonelik satmak için şart.
3. **Uygulama kaydı:** App Store Connect → Uygulamalar → + → iOS, ad "Vakitbil: Belge, Ödeme Takibi", birincil dil Türkçe, Paket kimliği `com.yildiz.vakitbil` (listede yoksa Certificates, Identifiers & Profiles → Identifiers → + ile ekle), SKU `vakitbil`.
4. **API anahtarı:** Kullanıcılar ve Erişim → Entegrasyonlar → App Store Connect API → Takım anahtarı oluştur, rol **Admin** (bulut imzalama için). Issuer ID, Key ID ve indirilen `.p8` dosyası sırlara.
5. **Yükle:** GitHub → Actions → Mağazaya yükle → `app-store`. 10-30 dakikada TestFlight'ta görünür. Şifreleme sorusu: uygulama standart AES ile sadece yedek dosyasını şifreliyor; "standart şifreleme, muafiyet" seçeneği.
6. **TestFlight:** Dış test grubu → davet linki. iPhone kullanan tanıdıklar buradan dener.
7. **Abonelikler:** Abonelik grubu "Vakitbil Premium" → `vakitbil_aylik` (1 ay, ₺49,99), `vakitbil_yillik` (1 yıl, ₺399,99). Her birine Türkçe ad ve açıklama, inceleme ekran görüntüsü (abonelik ekranı).
8. **Ürün sayfası:** Metinler `MAGAZA_METINLERI.md`; görseller `vakitbil.com/store/ios/` (6.9") ve `store/ios-6.3/`. Diller: Türkçe, İngilizce, Rusça, Almanca. Uygulama gizliliği formu (hazır cevaplar), yaş derecelendirmesi 4+, destek URL'si `https://vakitbil.com`, gizlilik URL'si.
9. **İnceleme notu:** "Giriş gerekmez. 30 günlük deneme uygulama içinde kart bilgisi olmadan başlar; deneme sonrası abonelik App Store üzerinden alınır. Fotoğraftan tarih okuma cihazda yapılır."
   Olası soru: Apple, abonelikli uygulamalarda denemenin App Store'un "ücretsiz deneme" teklifiyle yapılmasını isteyebilir. Ret gelirse iPhone'da yerel deneme kapatılır, aboneliklere "1 ay ücretsiz" tanıtım teklifi eklenir (kod değişikliği küçük).
10. **İncelemeye gönder.** Süre genelde 1-2 gün.

## RevenueCat (ödeme sistemi)
1. app.revenuecat.com → proje "Vakitbil".
2. Uygulamalar: Google Play (`com.yildiz.vakitbil`, hizmet hesabı JSON'u) ve App Store (`com.yildiz.vakitbil`, App Store Connect uygulama içi satın alma anahtarı).
3. Yetki (entitlement): `premium`.
4. Ürünler: `vakitbil_aylik`, `vakitbil_yillik` (Play'de `vakitbil_aylik:aylik`, `vakitbil_yillik:yillik`), ikisini de `premium`'a bağla.
5. Teklif (offering) `default`: paketler **Monthly** → aylık, **Annual** → yıllık.
6. Public API anahtarları → `RC_ANDROID_KEY`, `RC_IOS_KEY` sırları → Derleme işini çalıştır.

## Yayından hemen önce
- Yasal sayfalardaki ad/adres boşlukları dolduruldu mu?
- Sitedeki "Çok yakında" butonları mağaza linkleriyle değiştirildi mi?
- Test sürümü yazısı ("Test sürümü: şu an ödeme alınmaz") RevenueCat anahtarı eklenince kendiliğinden kalkar.
