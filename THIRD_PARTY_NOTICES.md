# Üçüncü Taraf Bildirimleri

Uygulamada kullanılan veya uyarlanan üçüncü taraf kaynaklar ve bunlardan türetilen dosyalar aşağıda listelenir.

## IRremoteESP8266

- Kaynak: https://github.com/crankyoldgit/IRremoteESP8266
- İncelenen commit: `1e2f0f3ef0a93cbf2a8ddb2e95130f8f4c584b3f`
- Lisans: LGPL-2.1 (`LICENSE.txt`)
- Telif: Ken Shirriff, Mark Szabo, David Conran ve diğer katkıcılar
- Kullanım amacı: klima protokolleri

Aşağıdaki dosyalar C++ kaynaklarından Dart'a uyarlanmıştır. Özgün telif bildirimleri her dosyanın başındadır.

| Dosya | Uyarlandığı kaynaklar (`src/`) |
|---|---|
| `lib/core/ac/gree_ac.dart` | `ir_Gree.cpp`, `ir_Gree.h`, `ir_Kelvinator.cpp` (sağlama toplamı) |
| `lib/core/ac/midea_ac.dart` | `ir_Midea.cpp`, `ir_Midea.h`, `ir_Coolix.cpp`, `ir_Coolix.h` |
| `lib/core/ac/lg_ac.dart` | `ir_LG.cpp`, `ir_LG.h` |
| `lib/core/ac/samsung_ac.dart` | `ir_Samsung.cpp`, `ir_Samsung.h` |
| `lib/core/ac/daikin_ac.dart` | `ir_Daikin.cpp`, `ir_Daikin.h` |
| `lib/core/ac/mitsubishi_ac.dart` | `ir_Mitsubishi.cpp`, `ir_Mitsubishi.h` |
| `lib/core/ac/vestel_ac.dart` | `ir_Vestel.cpp`, `ir_Vestel.h` |

`lib/data/ac_brand_protocols.dart` içindeki marka eşlemesi aynı kaynakların "Supports" listelerine dayanır. `test/fixtures/ac_reference.json`, özgün kütüphanenin `tools/generate_ac_reference.cpp` ile alınan çıktısıdır.

Değişiklik: yalnızca gönderim için gereken bölümler alınmış ve Dart'ta yeniden yazılmıştır (2026). Uyarlanan kod, LGPL-2.1'in 3. maddesine dayanarak bu projenin GPL lisansı altında dağıtılır.

## Flipper-IRDB

- Kaynak: https://github.com/Lucaslhm/Flipper-IRDB
- İncelenen commit: `677dcea60a8bcfb4071062bbb6bf518768505628`
- Lisans: CC0-1.0 (`LICENSE`)
- Kullanım amacı: TV ve diğer ev cihazlarının IR kodları
- Üretilen dosya: `assets/data/ir_db.json` (`tools/build_ir_db.py` ile)

Repo README'sine göre `2319685f2cbf0cd3f809609622cade14d24fb819` öncesindeki commit'ler CC0 kapsamında değildir. `_Converted_` klasörü probonopd/irdb ve irplus gibi başka kaynaklardan dönüştürülmüştür. Bu iki grup, hakları ayrıca doğrulanmadan uygulamaya eklenmez. Derleme scripti ikisini de, kaynağı belirsiz tek tek dosyaları da dışarıda bırakır.
