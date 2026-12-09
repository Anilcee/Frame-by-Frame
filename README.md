# Frame by Frame

Sinema kültürü temalı, gerçek zamanlı çevrim içi 1'e 1 ve tek kişilik Flutter bilgi yarışması uygulaması.

## Android APK İndir

Hazır kurulum dosyası (`v1.0.0`, 53.3 MB):
- **[Frame-by-Frame-v1.0.0.apk İndir](https://github.com/Anilcee/Frame-by-Frame/raw/main/releases/Frame-by-Frame-v1.0.0.apk)** *(veya repo içinden `releases/Frame-by-Frame-v1.0.0.apk`)*

## Özellikler

- **Firebase Anonymous Authentication + Kullanıcı Adı:** İlk açılışta e-posta/şifre istemeden anonim oturum açılır ve kullanıcı kendi adını belirler.
- **Rastgele Rakip Bul:** Kategori seçimi sonrası Firebase Realtime Database kuyruğu üzerinden aynı kategorideki gerçek bir oyuncuyla eşleşme (kendisiyle eşleşmeyi engeller, aramadan vazgeçilebilir).
- **Arkadaşınla Oyna:** 6 haneli benzersiz oda koduyla oda oluşturma veya kategori seçmeden doğrudan oda koduyla odaya katılma.
- **Canlı 1'e 1 Yarışma:**
  - Her maç 10 farklı sorudan oluşur, her soru için 15 saniye süre vardır.
  - Soru başlangıç zamanı Firebase `ServerValue.timestamp` ile tutulur ve `.info/serverTimeOffset` ile cihazlar arası saat farkı telafi edilir.
  - Her doğru cevap 100 puan kazandırır; iki oyuncu cevapladığında veya süre dolduğunda kısa bir açıklama/sonuç gösteriminden sonra sonraki soruya geçilir.
  - Bağlantı kesilmesi durumunda 10 saniyelik yeniden bağlanma süresi tanınır, ardından maç güvenli şekilde sonlandırılır.
- **Tek Kişilik Mod:** İnternet olmadan da oynanabilen 10 soruluk açıklamalı alıştırma modu (haftalık sıralamaya puan yazmaz).
- **2 Seviyeli Kategori Yapısı:**
  - Ana kategoriler: `Genel Sinema`, `Yönetmenler`, `Oscar Ödülleri`, `Ülke Sinemaları`, `Karışık`.
  - `Ülke Sinemaları` altında: `Tüm Ülkeler (Karışık)` ve 12 ülke sineması (`Türk`, `İran`, `Japon`, `Güney Kore`, `Hint`, `Fransız`, `İtalyan`, `Alman`, `Meksika`, `Brezilya`, `Mısır`, `Çin`).
- **Haftalık Sıralama ve Profil:** Galibiyet 3, beraberlik 1, mağlubiyet 0 puan; pazartesi UTC itibarıyla yeni hafta dönemi; toplam maç, galibiyet/mağlubiyet/beraberlik, kazanma oranı ve kullanıcı adı güncelleme.

## Yeni Özellikler

- **Özel Oda Ayarları + Rövanş:** Arkadaş odası kurarken soru sayısı (5/10/15), süre (10/15/20 sn) ve hız bonusu seçilir. Maç sonunda "Rövanş iste" ile iki oyuncu da onaylarsa aynı ayarlarla yeni oda otomatik açılır.
- **Hız Puanı + Seri Çarpanı + 50/50 Jokeri:** Kalan saniye başına bonus, 2/3/5 doğru seride +25/+50/+75 seri bonusu; her maçta (canlı ve tek kişilik) 1 kez 50/50 jokeri.
- **Maç Geçmişi & Soru İnceleme:** Son maçlar `users/$uid/matchHistory` altında saklanır; Profil > "Son maçlarım" üzerinden sorular, senin ve rakibin cevapları incelenir.
- **Tıklanabilir Oyuncu Profilleri:** Sıralama ve ana sayfadaki oyunculara dokununca istatistikler ve aranızdaki galibiyet/beraberlik/mağlubiyet görünür.
- **Paylaşılabilir Sonuç Kartı:** Maç sonunda bilet/afiş formatında PNG skor kartı paylaşılır.
- **Kareden Film Tahmini (Framed) + TMDB REST API:** Ana sayfadan açılır. TMDB API anahtarı (ücretsiz, themoviedb.org) uygulama içinden girilirse gerçek film sahneleri TMDB'den gelir; girilmezse 15 filmlik yerleşik Wikimedia Commons seti kullanılır.
- **Replikten Film Bil + 1v1 Replikler Kategorisi:** Ana sayfadan açılan ayrı Replik modunda 30 ikonik Türk ve Dünya sineması repliği (Karışık / Türk / Dünya filtresi), puan karşılığı aşamalı Karakter ve Yönetmen & Yıl ipuçları, 50/50 jokeri ve paylaşılabilir sonuç kartı bulunur. Aynı 30 replik 1v1 (Rastgele & Arkadaş Odası) ve Tek Kişilik modda da `Replikler` kategorisi olarak oynanabilir.
- **Akıllı Sinefil Botu (1v1 AI Düello):** Rakip arama veya özel oda bekleme ekranında tek dokunuşla (6 sn sonra vurgulu öneriyle) yapay rakiple 1v1 başlatılabilir. Bot, sorunun zorluk derecesine (`kolay/orta/zor`) göre gerçekçi gecikme (3–9 sn) ve doğruluk oranıyla oynar; maç sonunda soru inceleme ve rövanş desteklenir.
- **Yanlışlarını Telafi Et (Hata Defteri):** Solo, 1v1, Bot ve Replik modlarında yanlış/süresi dolan sorular yerel olarak (`shared_preferences`) kaydedilir; Ana sayfa ve Profil üzerinden süre baskısı olmadan telafi edildikçe listeden düşer.
- **Sinefil Rütbesi, Rozetler, Kategori Başarı Barları & İzleme Listesi:** Tüm modlar ortak XP & 5 kademeli rütbe sistemine (`İzleyici → Sinefil → Eleştirmen → Yönetmen → Altın Palmiye`) bağlıdır. Profilde 9 rozet, mod rekorları, kategori doğruluk barları, Framed'den kaydedilen **İzleme Listem (Watchlist)** ve dokunsal/sesli geri bildirim ayarları yer alır.
- **Zorluk Filtresi, 50/50 Framed Jokeri & Haptic Feedback:** Solo modda `Karışık / Kolay / Orta / Zor` zorluk seçimi; Framed'de `50/50 Joker` ve film detay kartı; tüm oyun ekranlarında doğru/yanlış, joker ve son 3 saniyede dokunsal titreşim (`HapticFeedback`) + isteğe bağlı kısa ses efektleri bulunur.
- **Yayın notu:** `database/database.rules.json` dosyasını Firebase Console > Realtime Database > Rules bölümünde yeniden yayımlamalısın (rematch, settings, userSettings alanları için).

## Proje Yapısı

```text
lib/
├── main.dart
├── app.dart
├── firebase_options.dart
├── data/
│   └── questions.json
├── models/
│   ├── category.dart
│   └── quiz_question.dart
├── screens/
│   ├── onboarding_screen.dart
│   ├── home_screen.dart
│   ├── friend_mode_screen.dart
│   ├── category_screen.dart
│   ├── waiting_screen.dart
│   ├── game_screen.dart
│   ├── solo_game_screen.dart
│   ├── leaderboard_screen.dart
│   └── profile_screen.dart
├── services/
│   ├── firebase_service.dart
│   ├── firebase_options_loader.dart
│   ├── firebase_options_loader_stub.dart
│   ├── game_service.dart
│   ├── leaderboard_service.dart
│   ├── profile_service.dart
│   └── question_service.dart
└── utils/
    └── game_rules.dart
database/
└── database.rules.json
```

## Firebase Kurulumu ve Security Rules Yayımlama

1. Firebase Console'da Android uygulamasını `com.framebyframe.frame_by_frame` paket adıyla kaydedin (`android/app/google-services.json` ve `lib/firebase_options.dart` dosyalarının kendi projenizle eşleştiğinden emin olun).
2. **Authentication > Sign-in method** ekranından **Anonymous** sağlayıcısını etkinleştirin.
3. **Realtime Database** oluşturun.
4. Security Rules dosyasını (`database/database.rules.json`) yayımlamak için:
   - **Firebase CLI ile:**
     ```bash
     firebase login
     firebase use <proje-id>
     firebase deploy --only database
     ```
   - **Veya Firebase Console üzerinden:** *Realtime Database > Rules* sekmesini açıp `database/database.rules.json` içeriğini yapıştırarak **Publish** butonuna tıklayın.

## Güvenlik ve Mimari Notları

- Uygulama ücretsiz **Firebase Spark** planıyla uyumlu olacak şekilde Cloud Functions olmadan tasarlanmıştır.
- `database/database.rules.json` kuralları; kullanıcıların yalnızca kendi profillerini ve kendi cevaplarını yazabilmesini, bir soruya yalnızca bir kez cevap verilebilmesini, maç skorunun aynı maç için iki kez işlenmemesini ve yalnızca oda sahibinin soru ilerlemesi/skor güncellemesi yapabilmesini denetler.
- Spark planında sunucu tarafı doğrulama bulunmadığı için istemci koordinasyonlu oda akışı tam sunucu anti-hile sistemi yerine geçmez; canlı çok oyunculu testlerin iki farklı Android cihaz/emülatörde doğrulanması gerekir.

## Test ve Analiz

```bash
flutter pub get
flutter analyze
flutter test
```
