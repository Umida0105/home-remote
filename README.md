# Home Remote

Telefonun dahili kızılötesi (IR) vericisini kullanan, çevrimdışı ve açık kaynaklı ev kumandası. Flutter ile geliştiriliyor.

**Durum:** Proje iskeleti hazır, uygulama özellikleri henüz yazılmadı.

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
flutter run
```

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
