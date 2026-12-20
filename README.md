# Home Remote

Telefonun dahili kızılötesi (IR) vericisini kullanan, çevrimdışı ve açık kaynaklı ev kumandası. Flutter ile geliştiriliyor.

**Durum:** Geliştirme aşamasında. Aşağıdaki özellikler çalışır durumda; seçilen kumanda henüz kaydedilmiyor, uygulama her açıldığında marka yeniden seçiliyor.

## Özellikler

- Marka arama: yazım hatalarını tolere eder
- Deneme sihirbazı: markanın kodlarını tek tek deneyip çalışan kumandayı açar
- Klima, televizyon ve diğer cihazlar için ayrı kumanda ekranları
- 20 dil: ilk açılışta telefonun dilini kullanır, ana ekrandan değiştirilebilir; Arapça ve Farsça sağdan sola gösterilir
- Açık ve koyu tema, büyük yazı ve ekran okuyucu desteği

## Kapsam

TV, klima, ses sistemi, projektör, vantilatör ve benzeri ev elektroniği.

Araç, garaj kapısı, güvenlik alarmı ve kilit sistemleri kapsam dışıdır; bu yönde katkı kabul edilmez.

## İlkeler

- İnternet bağlantısı gerekmez, IR verileri uygulamayla birlikte gelir.
- Reklam, üyelik, analitik ve takip yoktur.
- Yalnızca IR göndermek için gereken izinler istenir.

## Gereksinimler

- Android 7.0 (API 24) veya üzeri, IR vericisi olan bir telefon
- Geliştirme için Flutter 3.50 ve Android SDK 36

## Geliştirme

```sh
flutter pub get
flutter analyze
flutter test
flutter run
```

Metinler `lib/l10n/` klasöründeki ARB dosyalarındadır; şablon `app_en.arb` dosyasıdır. Yeni bir metin 20 dilin hepsine eklenmelidir, testler eksikleri bildirir. Dart kodu `flutter pub get` ile üretilir ve repoya dahil değildir. Çeviri düzeltmeleri memnuniyetle karşılanır.

`references/` klasörü repoya dahil değildir. IR verileriyle çalışmak için:

```sh
git clone --depth 1 https://github.com/crankyoldgit/IRremoteESP8266.git references/IRremoteESP8266
git clone --depth 1 https://github.com/Lucaslhm/Flipper-IRDB.git references/Flipper-IRDB
git -C references/Flipper-IRDB fetch --depth 1 origin 2319685f2cbf0cd3f809609622cade14d24fb819
python tools/build_ir_db.py
```

## Lisans

GPL-3.0-or-later, bkz. [LICENSE](LICENSE). IRremoteESP8266 LGPL-2.1 lisanslıdır; ondan uyarlanacak kod MIT gibi bir lisansla dağıtılamaz, LGPL-2.1'in 3. maddesi ise GPL'e geçişe izin verir.

Üçüncü taraf kaynaklar: [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)
